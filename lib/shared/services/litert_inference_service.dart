import 'dart:isolate';
import 'dart:math' as math;

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:uuid/uuid.dart';

import '../../core/utils/platform_file.dart';
import '../models/analysis_run.dart';
import '../models/microscopy_image.dart';
import '../models/module_info.dart';
import 'mock_inference_service.dart';

/// DeFungi (UCI #773) class metadata matching the 5-class training label order
/// `['H1', 'H2', 'H3', 'H5', 'H6']`.
class DeFungiClassSpec {
  final String code;
  final String displayName;
  final String scientificLabel;
  final String morphologyNote;

  const DeFungiClassSpec({
    required this.code,
    required this.displayName,
    required this.scientificLabel,
    required this.morphologyNote,
  });
}

const List<DeFungiClassSpec> kDeFungiClasses = [
  DeFungiClassSpec(
    code: 'H1',
    displayName: 'DeFungi Class H1',
    scientificLabel: 'Morphological Group H1 (UCI DeFungi #773)',
    morphologyNote: 'Predominant hyphal/superficial fungal morphology matching DeFungi cohort H1.',
  ),
  DeFungiClassSpec(
    code: 'H2',
    displayName: 'DeFungi Class H2',
    scientificLabel: 'Morphological Group H2 (UCI DeFungi #773)',
    morphologyNote:
        'Segmented hyphal patch morphology matching DeFungi cohort H2.',
  ),
  DeFungiClassSpec(
    code: 'H3',
    displayName: 'DeFungi Class H3',
    scientificLabel: 'Morphological Group H3 (UCI DeFungi #773)',
    morphologyNote: 'Branching hyphal morphology matching DeFungi cohort H3.',
  ),
  DeFungiClassSpec(
    code: 'H5',
    displayName: 'DeFungi Class H5',
    scientificLabel: 'Morphological Group H5 (UCI DeFungi #773)',
    morphologyNote:
        'Yeast/pseudohyphal morphological cluster matching DeFungi cohort H5.',
  ),
  DeFungiClassSpec(
    code: 'H6',
    displayName: 'DeFungi Class H6',
    scientificLabel: 'Morphological Group H6 (UCI DeFungi #773)',
    morphologyNote:
        'Distinct spore/hyphal morphology matching DeFungi cohort H6.',
  ),
];

/// On-device Google LiteRT inference service.
///
/// Preprocesses microscopy ROI patches in a background Dart [Isolate], verifies
/// the bundled model's SHA-256 checksum, and dispatches inference to the native
/// Android LiteRT runtime (`com.microtrace.microtrace/litert`). On platforms
/// without the native LiteRT channel (Linux/Web/unit tests), falls back cleanly
/// to [MockLiteRTInferenceService].
class LiteRtInferenceService implements MicroscopyInferenceService {
  static const String modelAssetPath =
      'assets/models/defungi_mobilenetv3_fp16.tflite';
  static const String expectedModelSha256 =
      '33399ce36fcbf76146fabeec81846d7371ad1cba1c0d03a670924f75c311479c';
  static const String modelVersion = '0.2.0-fp16';
  static const int inputSize = 224;

  static const MethodChannel _channel = MethodChannel(
    'com.microtrace.microtrace/litert',
  );

  final _uuid = const Uuid();
  final MicroscopyInferenceService _fallback;
  bool _checksumVerified = false;

  LiteRtInferenceService({MicroscopyInferenceService? fallback})
    : _fallback = fallback ?? MockLiteRTInferenceService();

  @override
  Future<AnalysisRun> runInference({
    required MicroscopyImage image,
    required ModuleInfo module,
    required void Function(double progress, String stepDescription) onProgress,
  }) async {
    final startTime = DateTime.now();

    onProgress(0.15, 'Verifying LiteRT model SHA-256 checksum...');
    await _verifyBundledModelChecksum();

    onProgress(0.35, 'Loading microscopy field bytes...');
    final rawBytes = await _loadImageBytes(image.assetPath);
    if (rawBytes == null) {
      return _fallback.runInference(
        image: image,
        module: module,
        onProgress: onProgress,
      );
    }

    onProgress(
      0.55,
      'Preprocessing 224×224 RGB [0..1] tensor in background isolate...',
    );
    final inputFloats = await _preprocessInIsolate(rawBytes);

    onProgress(0.80, 'Executing LiteRT on-device model...');
    try {
      final response = await _channel.invokeMapMethod<String, dynamic>(
        'runInference',
        <String, dynamic>{
          'assetPath': modelAssetPath,
          'expectedSha256': expectedModelSha256,
          'inputFloats': inputFloats,
          'useGpuDelegate': true,
        },
      );

      if (response == null) {
        throw StateError('Empty response from LiteRT native channel');
      }

      final rawLogits = (response['logits'] as List<dynamic>)
          .map((e) => (e as num).toDouble())
          .toList();
      final delegate = response['delegate'] as String? ?? 'CPU';
      final nativeMs = (response['inferenceMs'] as num?)?.toInt();

      onProgress(1.0, 'Decoding DeFungi morphological probabilities...');
      final predictions = decodePredictions(rawLogits);
      final elapsedMs =
          nativeMs ?? DateTime.now().difference(startTime).inMilliseconds;

      return AnalysisRun(
        id: 'run_${_uuid.v4().substring(0, 8)}',
        imageId: image.id,
        modelId: 'mycology_patch_classifier',
        modelVersion: modelVersion,
        taskType: 'image_classification',
        startedAt: startTime,
        completedAt: DateTime.now(),
        processingMs: elapsedMs,
        topPrediction: predictions.first,
        allPredictions: predictions,
        annotations: const [],
        reviewStatus: ReviewStatus.pending,
        reviewerNotes: 'LiteRT $delegate delegate (Float16)',
        isSimulated: false,
      );
    } on MissingPluginException {
      // Desktop / Web / widget tests without Android native LiteRT bridge.
      return _fallback.runInference(
        image: image,
        module: module,
        onProgress: onProgress,
      );
    }
  }

  Future<void> _verifyBundledModelChecksum() async {
    if (_checksumVerified) return;
    final data = await rootBundle.load(modelAssetPath);
    final bytes = data.buffer.asUint8List(
      data.offsetInBytes,
      data.lengthInBytes,
    );
    final actual = sha256.convert(bytes).toString();
    if (actual != expectedModelSha256) {
      throw StateError(
        'LiteRT model checksum mismatch: expected $expectedModelSha256, got $actual',
      );
    }
    _checksumVerified = true;
  }

  Future<Uint8List?> _loadImageBytes(String assetPath) async {
    if (assetPath.startsWith('assets/')) {
      try {
        final data = await rootBundle.load(assetPath);
        return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
      } catch (_) {
        return null;
      }
    }
    return PlatformFileOps.readFileBytes(assetPath);
  }

  /// Preprocesses raw encoded image bytes into an NHWC [1, 224, 224, 3]
  /// float32 buffer in [0.0, 1.0] inside a background [Isolate].
  static Future<Float32List> _preprocessInIsolate(Uint8List rawBytes) {
    if (kIsWeb) {
      return Future.value(preprocessImageBytes(rawBytes));
    }
    return Isolate.run(() => preprocessImageBytes(rawBytes));
  }

  /// Pure preprocessing function (also directly unit-testable).
  static Float32List preprocessImageBytes(Uint8List rawBytes) {
    final decoded = img.decodeImage(rawBytes);
    if (decoded == null) {
      throw ArgumentError('Unable to decode microscopy image bytes');
    }

    // Center square crop to match circular eyepiece aperture, then 224x224.
    final minSide = math.min(decoded.width, decoded.height);
    final offsetX = (decoded.width - minSide) ~/ 2;
    final offsetY = (decoded.height - minSide) ~/ 2;
    final cropped = img.copyCrop(
      decoded,
      x: offsetX,
      y: offsetY,
      width: minSide,
      height: minSide,
    );
    final resized = img.copyResize(
      cropped,
      width: inputSize,
      height: inputSize,
      interpolation: img.Interpolation.linear,
    );

    final out = Float32List(inputSize * inputSize * 3);
    var idx = 0;
    for (var y = 0; y < inputSize; y++) {
      for (var x = 0; x < inputSize; x++) {
        final pixel = resized.getPixel(x, y);
        out[idx++] = pixel.r / 255.0;
        out[idx++] = pixel.g / 255.0;
        out[idx++] = pixel.b / 255.0;
      }
    }
    return out;
  }

  /// Applies numerically stable softmax to 5 raw logits and sorts descending.
  static List<PredictionResult> decodePredictions(List<double> logits) {
    if (logits.length != kDeFungiClasses.length) {
      throw ArgumentError(
        'Expected ${kDeFungiClasses.length} logits, got ${logits.length}',
      );
    }

    final maxLogit = logits.reduce(math.max);
    final exps = logits.map((v) => math.exp(v - maxLogit)).toList();
    final sumExp = exps.fold<double>(0.0, (a, b) => a + b);

    final results = <PredictionResult>[];
    for (var i = 0; i < kDeFungiClasses.length; i++) {
      final spec = kDeFungiClasses[i];
      results.add(
        PredictionResult(
          classId: spec.code,
          className: spec.displayName,
          scientificName: spec.scientificLabel,
          confidence: sumExp > 0 ? exps[i] / sumExp : 0.0,
          morphologicalFeatures: spec.morphologyNote,
        ),
      );
    }
    results.sort((a, b) => b.confidence.compareTo(a.confidence));
    return results;
  }
}
