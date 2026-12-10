import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:llamadart/llamadart.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../features/assistant/assistant_controller.dart';
import '../models/assistant_message.dart';
import 'local_ai_service.dart';

class CuratedOnDeviceModel {
  final String id;
  final String name;
  final String fileName;
  final String downloadUrl;
  final int expectedBytes;
  final String subtitle;

  const CuratedOnDeviceModel({
    required this.id,
    required this.name,
    required this.fileName,
    required this.downloadUrl,
    required this.expectedBytes,
    required this.subtitle,
  });

  String get sizeLabel {
    if (expectedBytes >= 1024 * 1024 * 1024) {
      return '${(expectedBytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
    }
    return '${(expectedBytes / (1024 * 1024)).round()} MB';
  }
}

const List<CuratedOnDeviceModel> kCuratedOnDeviceModels = [
  CuratedOnDeviceModel(
    id: 'smollm2-360m',
    name: 'SmolLM2 360M Instruct',
    fileName: 'SmolLM2-360M-Instruct-Q4_K_M.gguf',
    downloadUrl: 'https://huggingface.co/bartowski/SmolLM2-360M-Instruct-GGUF/resolve/main/SmolLM2-360M-Instruct-Q4_K_M.gguf',
    expectedBytes: 270590880,
    subtitle: 'Ultra-fast · Q4_K_M · 4 GB+ RAM',
  ),
  CuratedOnDeviceModel(
    id: 'qwen2.5-0.5b',
    name: 'Qwen2.5 0.5B Instruct',
    fileName: 'qwen2.5-0.5b-instruct-q4_k_m.gguf',
    downloadUrl: 'https://huggingface.co/Qwen/Qwen2.5-0.5B-Instruct-GGUF/resolve/main/qwen2.5-0.5b-instruct-q4_k_m.gguf',
    expectedBytes: 491400032,
    subtitle: 'Recommended · Balanced Q4_K_M',
  ),
  CuratedOnDeviceModel(
    id: 'qwen2.5-1.5b',
    name: 'Qwen2.5 1.5B Instruct',
    fileName: 'qwen2.5-1.5b-instruct-q4_k_m.gguf',
    downloadUrl: 'https://huggingface.co/Qwen/Qwen2.5-1.5B-Instruct-GGUF/resolve/main/qwen2.5-1.5b-instruct-q4_k_m.gguf',
    expectedBytes: 1117320736,
    subtitle: 'Detailed lab Q&A · 8 GB+ RAM',
  ),
];

class LocalGgufModel {
  final String name;
  final String path;
  final int sizeBytes;
  final String sourceLabel;
  final bool inAppVault;

  const LocalGgufModel({
    required this.name,
    required this.path,
    required this.sizeBytes,
    required this.sourceLabel,
    required this.inAppVault,
  });

  String get sizeLabel {
    if (sizeBytes >= 1024 * 1024 * 1024) {
      return '${(sizeBytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
    }
    return '${(sizeBytes / (1024 * 1024)).toStringAsFixed(0)} MB';
  }
}

class OnDeviceModelManagerState {
  final List<LocalGgufModel> installedModels;
  final bool isScanning;
  final String? downloadingModelId;
  final double downloadProgress;
  final int downloadedBytes;
  final int totalBytes;
  final String? error;

  const OnDeviceModelManagerState({
    this.installedModels = const [],
    this.isScanning = false,
    this.downloadingModelId,
    this.downloadProgress = 0.0,
    this.downloadedBytes = 0,
    this.totalBytes = 0,
    this.error,
  });

  bool get isDownloading => downloadingModelId != null;

  OnDeviceModelManagerState copyWith({
    List<LocalGgufModel>? installedModels,
    bool? isScanning,
    String? downloadingModelId,
    bool clearDownloading = false,
    double? downloadProgress,
    int? downloadedBytes,
    int? totalBytes,
    String? error,
    bool clearError = false,
  }) {
    return OnDeviceModelManagerState(
      installedModels: installedModels ?? this.installedModels,
      isScanning: isScanning ?? this.isScanning,
      downloadingModelId: clearDownloading
          ? null
          : (downloadingModelId ?? this.downloadingModelId),
      downloadProgress: downloadProgress ?? this.downloadProgress,
      downloadedBytes: downloadedBytes ?? this.downloadedBytes,
      totalBytes: totalBytes ?? this.totalBytes,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

final onDeviceModelManagerProvider =
    NotifierProvider<OnDeviceModelManager, OnDeviceModelManagerState>(
      OnDeviceModelManager.new,
    );

class OnDeviceModelManager extends Notifier<OnDeviceModelManagerState> {
  http.Client? _activeClient;
  bool _downloadCancelled = false;

  @override
  OnDeviceModelManagerState build() {
    Future.microtask(scanForModels);
    return const OnDeviceModelManagerState();
  }

  Future<Directory> _vaultDir() async {
    final supportDir = await getApplicationSupportDirectory();
    final dir = Directory(p.join(supportDir.path, 'models'));
    if (!dir.existsSync()) {
      dir.createSync(recursive: true);
    }
    return dir;
  }

  Future<void> scanForModels() async {
    if (kIsWeb) return;
    state = state.copyWith(isScanning: true, clearError: true);

    try {
      final found = <String, LocalGgufModel>{};
      final vault = await _vaultDir();
      await _scanDirectory(
        vault,
        found,
        sourceLabel: 'App Vault',
        inVault: true,
      );

      final currentPath = ref.read(assistantSettingsProvider).localModelPath;
      if (currentPath.isNotEmpty && File(currentPath).existsSync()) {
        final f = File(currentPath);
        found.putIfAbsent(
          currentPath,
          () => LocalGgufModel(
            name: p.basename(currentPath),
            path: currentPath,
            sizeBytes: f.lengthSync(),
            sourceLabel: currentPath.startsWith(vault.path)
                ? 'App Vault'
                : 'Selected',
            inAppVault: currentPath.startsWith(vault.path),
          ),
        );
      }

      if (Platform.isAndroid) {
        const externalDirs = [
          '/storage/emulated/0/Download',
          '/storage/emulated/0/Models',
          '/sdcard/Download',
          '/sdcard/Models',
        ];
        for (final dirPath in externalDirs) {
          final dir = Directory(dirPath);
          await _scanDirectory(
            dir,
            found,
            sourceLabel: 'Device Storage',
            inVault: false,
          );
        }
      }

      final models = found.values.toList()
        ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

      state = state.copyWith(installedModels: models, isScanning: false);

      // Auto-select the first detected local model if none is selected yet.
      final settings = ref.read(assistantSettingsProvider);
      if ((settings.localModelPath.isEmpty ||
              !File(settings.localModelPath).existsSync()) &&
          models.isNotEmpty) {
        await selectModel(models.first.path);
      }
    } catch (e) {
      state = state.copyWith(
        isScanning: false,
        error: 'Could not scan device models: $e',
      );
    }
  }

  Future<void> _scanDirectory(
    Directory dir,
    Map<String, LocalGgufModel> found, {
    required String sourceLabel,
    required bool inVault,
  }) async {
    try {
      if (!dir.existsSync()) return;
      for (final entity in dir.listSync(followLinks: false)) {
        if (entity is File && entity.path.toLowerCase().endsWith('.gguf')) {
          final size = entity.lengthSync();
          if (size > 1024 * 1024) {
            found.putIfAbsent(
              entity.path,
              () => LocalGgufModel(
                name: p.basename(entity.path),
                path: entity.path,
                sizeBytes: size,
                sourceLabel: sourceLabel,
                inAppVault: inVault,
              ),
            );
          }
        }
      }
    } catch (_) {
      // Directory unreadable on scoped storage; ignore silently.
    }
  }

  Future<void> selectModel(String path) async {
    final settings = ref.read(assistantSettingsProvider);
    await ref
        .read(assistantSettingsProvider.notifier)
        .update(settings.copyWith(localModelPath: path));
    ref.read(onDeviceLlmEngineProvider).unloadIfDifferent(path);
  }

  Future<bool> importFromFilePicker() async {
    if (kIsWeb) return false;
    state = state.copyWith(clearError: true);
    try {
      final files = await FilePicker.pickFiles(type: FileType.any);
      if (files.isEmpty) return false;
      final pickedPath = files.single.path;
      if (pickedPath == null || pickedPath.isEmpty) return false;
      if (!pickedPath.toLowerCase().endsWith('.gguf')) {
        state = state.copyWith(error: 'Please select a .gguf model file.');
        return false;
      }
      await selectModel(pickedPath);
      await scanForModels();
      return true;
    } catch (e) {
      state = state.copyWith(error: 'Failed to import model: $e');
      return false;
    }
  }

  Future<void> downloadModel(CuratedOnDeviceModel model) async {
    if (kIsWeb) {
      state = state.copyWith(
        error: 'On-device GGUF download requires Android/desktop.',
      );
      return;
    }
    if (state.isDownloading) return;

    _downloadCancelled = false;
    state = state.copyWith(
      downloadingModelId: model.id,
      downloadProgress: 0.0,
      downloadedBytes: 0,
      totalBytes: model.expectedBytes,
      clearError: true,
    );

    File? partFile;
    try {
      final vault = await _vaultDir();
      final finalPath = p.join(vault.path, model.fileName);
      partFile = File('$finalPath.part');
      if (partFile.existsSync()) {
        partFile.deleteSync();
      }

      final client = http.Client();
      _activeClient = client;
      final request = http.Request('GET', Uri.parse(model.downloadUrl));
      final response = await client.send(request);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw HttpException('HTTP ${response.statusCode}');
      }

      final total = response.contentLength ?? model.expectedBytes;
      final sink = partFile.openWrite();
      var received = 0;
      var lastUiUpdate = DateTime.now();

      await for (final chunk in response.stream) {
        if (_downloadCancelled) {
          await sink.close();
          if (partFile.existsSync()) partFile.deleteSync();
          state = state.copyWith(clearDownloading: true, downloadProgress: 0.0);
          return;
        }
        sink.add(chunk);
        received += chunk.length;
        final now = DateTime.now();
        if (now.difference(lastUiUpdate).inMilliseconds >= 120 ||
            received == total) {
          lastUiUpdate = now;
          state = state.copyWith(
            downloadedBytes: received,
            totalBytes: total > 0 ? total : model.expectedBytes,
            downloadProgress: total > 0
                ? (received / total).clamp(0.0, 1.0)
                : 0.0,
          );
        }
      }

      await sink.flush();
      await sink.close();

      final targetFile = File(finalPath);
      if (targetFile.existsSync()) {
        targetFile.deleteSync();
      }
      await partFile.rename(finalPath);

      state = state.copyWith(clearDownloading: true, downloadProgress: 1.0);
      await selectModel(finalPath);
      await scanForModels();
    } catch (e) {
      if (partFile != null && partFile.existsSync()) {
        try {
          partFile.deleteSync();
        } catch (_) {}
      }
      if (!_downloadCancelled) {
        state = state.copyWith(
          clearDownloading: true,
          error: 'Download failed: $e',
        );
      }
    } finally {
      _activeClient?.close();
      _activeClient = null;
    }
  }

  void cancelDownload() {
    _downloadCancelled = true;
    _activeClient?.close();
    _activeClient = null;
    state = state.copyWith(clearDownloading: true, downloadProgress: 0.0);
  }

  Future<void> deleteModel(LocalGgufModel model) async {
    try {
      final settings = ref.read(assistantSettingsProvider);
      if (settings.localModelPath == model.path) {
        await ref.read(onDeviceLlmEngineProvider).disposeEngine();
        await ref
            .read(assistantSettingsProvider.notifier)
            .update(settings.copyWith(localModelPath: ''));
      }
      if (model.inAppVault) {
        final f = File(model.path);
        if (f.existsSync()) f.deleteSync();
      }
      await scanForModels();
    } catch (e) {
      state = state.copyWith(error: 'Could not remove model: $e');
    }
  }
}

final onDeviceLlmEngineProvider = Provider<OnDeviceLlmEngine>((ref) {
  final engine = OnDeviceLlmEngine();
  ref.onDispose(engine.disposeEngine);
  return engine;
});

class OnDeviceLlmEngine {
  LlamaEngine? _engine;
  String? _loadedPath;
  bool _isLoading = false;

  void unloadIfDifferent(String path) {
    if (_loadedPath != null && _loadedPath != path) {
      disposeEngine();
    }
  }

  Future<void> disposeEngine() async {
    final old = _engine;
    _engine = null;
    _loadedPath = null;
    if (old != null) {
      await old.dispose();
    }
  }

  Future<AiStatus> checkStatus(String modelPath) async {
    if (kIsWeb) {
      return const AiStatus(
        health: AiHealth.offline,
        message: 'On-device GGUF runs on Android/desktop.',
        hint: 'Use Android APK for built-in GGUF inference, or switch to External Server in Settings.',
      );
    }

    final trimmed = modelPath.trim();
    if (trimmed.isEmpty) {
      return const AiStatus(
        health: AiHealth.offline,
        message: 'No on-device model installed yet.',
        hint: 'Open Settings -> AI Model to download or pick a .gguf model.',
      );
    }

    final file = File(trimmed);
    if (!file.existsSync()) {
      return const AiStatus(
        health: AiHealth.offline,
        message: 'Model file not found on device.',
        hint: 'Re-select or download a .gguf model in Settings.',
      );
    }

    final name = p.basename(trimmed);
    return AiStatus(health: AiHealth.online, model: name, models: [name]);
  }

  Future<LlamaEngine> _ensureLoaded(String modelPath) async {
    if (_engine != null && _loadedPath == modelPath) {
      return _engine!;
    }
    if (_isLoading) {
      throw const LocalAiException(
        'Model is still loading. Please wait a moment.',
      );
    }
    _isLoading = true;
    try {
      await disposeEngine();
      final engine = await LlamaEngine.load(
        LlamaModel(ModelSource.path(modelPath)),
      );
      _engine = engine;
      _loadedPath = modelPath;
      return engine;
    } finally {
      _isLoading = false;
    }
  }

  Future<void> streamChat({
    required String modelPath,
    required List<AssistantMessage> messages,
    required String systemPrompt,
    required double temperature,
    required void Function(String delta) onDelta,
    required AiCancelToken token,
  }) async {
    if (kIsWeb) {
      throw const LocalAiException(
        'Built-in GGUF inference runs natively on Android. Use the APK or External Server in Settings.',
      );
    }
    if (modelPath.trim().isEmpty || !File(modelPath).existsSync()) {
      throw const LocalAiException(
        'No on-device .gguf model selected. Open Settings to download or import one.',
      );
    }

    final engine = await _ensureLoaded(modelPath);
    if (token.cancelled) return;

    final chatMessages = <LlamaChatMessage>[
      LlamaChatMessage.fromText(role: LlamaChatRole.system, text: systemPrompt),
      for (final msg in messages)
        if (!msg.isError && msg.content.trim().isNotEmpty)
          LlamaChatMessage.fromText(
            role: msg.role == AssistantRole.user
                ? LlamaChatRole.user
                : LlamaChatRole.assistant,
            text: msg.content,
          ),
    ];

    await for (final chunk in engine.create(
      chatMessages,
      params: GenerationParams(temp: temperature, maxTokens: 512),
      enableThinking: false,
    )) {
      if (token.cancelled) break;
      final delta = chunk.choices.firstOrNull?.delta.content;
      if (delta != null && delta.isNotEmpty) {
        onDelta(delta);
      }
    }
  }
}
