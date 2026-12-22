/// 音频地址前缀配置（决定 0086，S-67-a）。
/// 未配置前缀时仍读包内资源（apps/*/assets/audio、voice）；配置后优先走前缀地址，
/// 失败回退包内资源。换存储位置（OSS、CDN）只改配置，五科不写死地址。
/// 视频的对应配置点是 StoryFilmConfig.baseUrl。
library audio_media_config;

class AudioMediaConfig {
  const AudioMediaConfig._();

  /// 构建参数入口：flutter build web --dart-define=AUDIO_BASE_URL=https://cdn.example.com/audio/
  static const String buildTimeBaseUrl =
      String.fromEnvironment('AUDIO_BASE_URL');

  /// 启动时可赋值覆盖；空串表示不启用，全部读包内资源。
  static String baseUrl = buildTimeBaseUrl;

  /// 是否已配置前缀。
  static bool get hasBaseUrl => baseUrl.trim().isNotEmpty;

  static bool _isAbsolute(String p) =>
      p.startsWith('http://') || p.startsWith('https://');

  /// 把音频相对路径（如 audio/unit1/apple.mp3，或带 assets/ 前缀的资源路径）
  /// 解析为远程地址。绝对地址原样返回；未配置前缀返回 null。
  static Uri? resolveRemote(String path) {
    if (_isAbsolute(path)) return Uri.tryParse(path);
    if (!hasBaseUrl) return null;
    final b = baseUrl.trim();
    final base = b.endsWith('/') ? b : '$b/';
    var rel = path.startsWith('/') ? path.substring(1) : path;
    if (rel.startsWith('assets/')) rel = rel.substring('assets/'.length);
    return Uri.tryParse('$base$rel');
  }

  /// 按顺序给出候选来源：配置了前缀时先远程、后包内；否则只有包内。
  static List<AudioSourceCandidate> candidates(String path) {
    final remote = resolveRemote(path);
    return [
      if (remote != null) AudioSourceCandidate.remote(remote),
      if (!_isAbsolute(path)) AudioSourceCandidate.bundled(path),
    ];
  }

  /// 依次尝试候选来源，第一个成功的返回；全部失败时抛出最后一个错误。
  static Future<T> loadWithFallback<T>(
    String path,
    Future<T> Function(AudioSourceCandidate source) load,
  ) async {
    Object? lastError;
    StackTrace? lastStack;
    for (final c in candidates(path)) {
      try {
        return await load(c);
      } catch (e, s) {
        lastError = e;
        lastStack = s;
      }
    }
    if (lastError != null) {
      Error.throwWithStackTrace(lastError, lastStack!);
    }
    throw StateError('没有可用的音频来源：$path');
  }
}

/// 一个音频候选来源：远程地址或包内资源路径。
class AudioSourceCandidate {
  const AudioSourceCandidate.remote(Uri this.uri) : assetPath = null;
  const AudioSourceCandidate.bundled(String this.assetPath) : uri = null;

  final Uri? uri;
  final String? assetPath;

  bool get isRemote => uri != null;
}
