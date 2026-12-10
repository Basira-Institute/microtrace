/// Execution backend for the MICROTRACE AI Copilot.
enum AiBackendMode {
  /// Runs a `.gguf` model directly inside the app via `llamadart` (`llama.cpp`).
  onDevice,

  /// Connects to an optional external OpenAI-compatible HTTP server (e.g. Clearport).
  externalServer,
}

/// Settings for the MICROTRACE AI Copilot.
///
/// Defaults to [AiBackendMode.onDevice] so no Termux or external server is
/// required once a `.gguf` model is selected or downloaded in Settings.
class AssistantSettings {
  final AiBackendMode backendMode;
  final String localModelPath;
  final String baseUrl;
  final String model;
  final String apiKey;
  final double temperature;

  const AssistantSettings({
    this.backendMode = AiBackendMode.onDevice,
    this.localModelPath = '',
    this.baseUrl = defaultBaseUrl,
    this.model = '',
    this.apiKey = '',
    this.temperature = 0.5,
  });

  static const String defaultBaseUrl = 'http://127.0.0.1:8080/v1';

  static String normalizeBaseUrl(String raw) {
    var value = raw.trim();
    if (value.isEmpty) return defaultBaseUrl;
    if (!value.contains('://')) value = 'http://$value';
    while (value.endsWith('/')) {
      value = value.substring(0, value.length - 1);
    }
    const suffixes = ['/chat/completions', '/completions', '/models'];
    for (final suffix in suffixes) {
      if (value.endsWith(suffix)) {
        value = value.substring(0, value.length - suffix.length);
        break;
      }
    }
    while (value.endsWith('/')) {
      value = value.substring(0, value.length - 1);
    }

    final uri = Uri.tryParse(value);
    if (uri != null) {
      var host = uri.host;
      if (host.toLowerCase() == 'localhost') {
        host = '127.0.0.1';
      }
      var path = uri.path;
      if (path.isEmpty || path == '/') {
        path = '/v1';
      }
      final portPart = uri.hasPort ? ':${uri.port}' : '';
      return '${uri.scheme}://$host$portPart$path';
    }

    return value;
  }

  AssistantSettings copyWith({
    AiBackendMode? backendMode,
    String? localModelPath,
    String? baseUrl,
    String? model,
    String? apiKey,
    double? temperature,
  }) {
    return AssistantSettings(
      backendMode: backendMode ?? this.backendMode,
      localModelPath: localModelPath ?? this.localModelPath,
      baseUrl: baseUrl ?? this.baseUrl,
      model: model ?? this.model,
      apiKey: apiKey ?? this.apiKey,
      temperature: temperature ?? this.temperature,
    );
  }

  Map<String, dynamic> toJson() => {
    'backendMode': backendMode.name,
    'localModelPath': localModelPath,
    'baseUrl': baseUrl,
    'model': model,
    'apiKey': apiKey,
    'temperature': temperature,
  };

  static AssistantSettings fromJson(Map<String, dynamic> json) {
    final modeName = json['backendMode'] as String?;
    final mode = modeName == AiBackendMode.externalServer.name
        ? AiBackendMode.externalServer
        : AiBackendMode.onDevice;
    return AssistantSettings(
      backendMode: mode,
      localModelPath: (json['localModelPath'] as String?) ?? '',
      baseUrl: (json['baseUrl'] as String?) ?? defaultBaseUrl,
      model: (json['model'] as String?) ?? '',
      apiKey: (json['apiKey'] as String?) ?? '',
      temperature: (json['temperature'] as num?)?.toDouble() ?? 0.5,
    );
  }
}
