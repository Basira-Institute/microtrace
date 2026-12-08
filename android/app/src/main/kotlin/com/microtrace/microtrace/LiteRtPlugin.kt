package com.microtrace.microtrace

import android.content.Context
import android.os.Handler
import android.os.Looper
import io.flutter.FlutterInjector
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import org.tensorflow.lite.Interpreter
import org.tensorflow.lite.gpu.CompatibilityList
import org.tensorflow.lite.gpu.GpuDelegate
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.security.MessageDigest
import java.util.concurrent.Executors

/**
 * Native Android LiteRT bridge executing on a dedicated worker thread.
 *
 * Verifies SHA-256 checksums before loading the FlatBuffer model and
 * selects GPU -> NNAPI -> CPU delegates automatically.
 */
class LiteRtPlugin(
    private val context: Context,
    messenger: BinaryMessenger,
) : MethodChannel.MethodCallHandler {

    private val channel = MethodChannel(messenger, CHANNEL_NAME)
    private val executor = Executors.newSingleThreadExecutor()
    private val mainHandler = Handler(Looper.getMainLooper())

    private var cachedAssetPath: String? = null
    private var cachedSha256: String? = null
    private var cachedDelegateName: String = "CPU"
    private var interpreter: Interpreter? = null
    private var gpuDelegate: GpuDelegate? = null

    init {
        channel.setMethodCallHandler(this)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "runInference" -> handleRunInference(call, result)
            "dispose" -> {
                executor.execute {
                    releaseInterpreter()
                    mainHandler.post { result.success(null) }
                }
            }
            else -> result.notImplemented()
        }
    }

    private fun handleRunInference(call: MethodCall, result: MethodChannel.Result) {
        val assetPath = call.argument<String>("assetPath")
        val expectedSha256 = call.argument<String>("expectedSha256")
        val inputFloats = call.argument<FloatArray>("inputFloats")
        val useGpu = call.argument<Boolean>("useGpuDelegate") ?: true

        if (assetPath.isNullOrBlank() || inputFloats == null) {
            result.error("INVALID_ARGS", "Missing assetPath or inputFloats", null)
            return
        }

        executor.execute {
            try {
                ensureInterpreterLoaded(assetPath, expectedSha256, useGpu)
                val activeInterpreter = interpreter
                    ?: throw IllegalStateException("LiteRT interpreter not initialized")

                val t0 = System.nanoTime()
                val inputBuffer = ByteBuffer.allocateDirect(inputFloats.size * 4)
                    .order(ByteOrder.nativeOrder())
                inputBuffer.asFloatBuffer().put(inputFloats)
                inputBuffer.rewind()

                val output = Array(1) { FloatArray(NUM_CLASSES) }
                activeInterpreter.run(inputBuffer, output)
                val elapsedMs = ((System.nanoTime() - t0) / 1_000_000L).toInt().coerceAtLeast(1)

                val payload = hashMapOf<String, Any>(
                    "logits" to output[0].map { it.toDouble() },
                    "inferenceMs" to elapsedMs,
                    "delegate" to cachedDelegateName,
                    "sha256" to (cachedSha256 ?: ""),
                )
                mainHandler.post { result.success(payload) }
            } catch (e: SecurityException) {
                mainHandler.post { result.error("CHECKSUM_MISMATCH", e.message, null) }
            } catch (e: Throwable) {
                mainHandler.post { result.error("LITERT_ERROR", e.message ?: "Inference failed", null) }
            }
        }
    }

    private fun ensureInterpreterLoaded(
        assetPath: String,
        expectedSha256: String?,
        useGpu: Boolean,
    ) {
        if (interpreter != null && cachedAssetPath == assetPath) {
            if (!expectedSha256.isNullOrBlank() && cachedSha256 != expectedSha256.lowercase()) {
                throw SecurityException("Model SHA-256 mismatch for $assetPath")
            }
            return
        }

        releaseInterpreter()

        val assetKey = FlutterInjector.instance().flutterLoader().getLookupKeyForAsset(assetPath)
        val modelBytes = context.assets.open(assetKey).use { it.readBytes() }
        val actualSha256 = sha256Hex(modelBytes)

        if (!expectedSha256.isNullOrBlank() && actualSha256 != expectedSha256.lowercase()) {
            throw SecurityException(
                "Model checksum mismatch: expected $expectedSha256, got $actualSha256"
            )
        }

        val directBuffer = ByteBuffer.allocateDirect(modelBytes.size)
            .order(ByteOrder.nativeOrder())
            .apply {
                put(modelBytes)
                rewind()
            }

        // Try GPU -> NNAPI -> CPU fallback
        if (useGpu) {
            try {
                val compat = CompatibilityList()
                if (compat.isDelegateSupportedOnThisDevice) {
                    val delegate = GpuDelegate(compat.bestOptionsForThisDevice)
                    val opts = Interpreter.Options().apply {
                        addDelegate(delegate)
                        setNumThreads(4)
                    }
                    interpreter = Interpreter(directBuffer, opts)
                    gpuDelegate = delegate
                    cachedDelegateName = "GPU"
                    cachedAssetPath = assetPath
                    cachedSha256 = actualSha256
                    return
                }
            } catch (_: Throwable) {
                releaseInterpreter()
                directBuffer.rewind()
            }

            try {
                val opts = Interpreter.Options().apply {
                    setUseNNAPI(true)
                    setNumThreads(4)
                }
                interpreter = Interpreter(directBuffer, opts)
                cachedDelegateName = "NNAPI"
                cachedAssetPath = assetPath
                cachedSha256 = actualSha256
                return
            } catch (_: Throwable) {
                releaseInterpreter()
                directBuffer.rewind()
            }
        }

        val cpuOpts = Interpreter.Options().apply { setNumThreads(4) }
        interpreter = Interpreter(directBuffer, cpuOpts)
        cachedDelegateName = "CPU"
        cachedAssetPath = assetPath
        cachedSha256 = actualSha256
    }

    private fun releaseInterpreter() {
        try {
            interpreter?.close()
        } catch (_: Throwable) {
        } finally {
            interpreter = null
        }
        try {
            gpuDelegate?.close()
        } catch (_: Throwable) {
        } finally {
            gpuDelegate = null
        }
        cachedAssetPath = null
    }

    private fun sha256Hex(bytes: ByteArray): String {
        val digest = MessageDigest.getInstance("SHA-256").digest(bytes)
        return digest.joinToString("") { "%02x".format(it) }
    }

    companion object {
        const val CHANNEL_NAME = "com.microtrace.microtrace/litert"
        private const val NUM_CLASSES = 5
    }
}
