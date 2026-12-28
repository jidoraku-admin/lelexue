// 数学学习进度与掌握事件上传服务端（MA-45-a，契约见 docs/architecture/shared/hub-contract.md §9）。
// 令牌只通过函数按次读取，不缓存、不落盘、不写日志；无令牌或未配置地址不发请求。
import 'dart:convert';

import 'package:http/http.dart' as http;

/// 数据平台地址：构建时用 `--dart-define=LELEXUE_DATA_PLATFORM_BASE_URL=服务地址` 注入；为空不发请求。
const String dataPlatformBaseUrlFromEnv = String.fromEnvironment(
  'LELEXUE_DATA_PLATFORM_BASE_URL',
);

const String masteryEventsPath = '/api/data-platform/mastery/events';
const String progressSyncPath = '/api/data-platform/progress/sync';

/// 数学进度快照的 unit 码：加 `math:` 前缀（§9.3），不超过 32 字符。
const String mathProgressUnit = 'math:all';

/// 只接受 http/https 且带主机的绝对地址，否则返回 null。
Uri? parseDataPlatformBaseUrl(String raw) {
  final s = raw.trim();
  if (s.isEmpty) return null;
  final u = Uri.tryParse(s);
  if (u == null || !u.hasAuthority || u.host.isEmpty) return null;
  if (u.scheme != 'http' && u.scheme != 'https') return null;
  return u;
}

/// 带令牌的数据平台客户端。失败一律抛错（调用方保留待重试），但：
/// - 无令牌 / 未配置地址：不发请求，抛 [StateError]；
/// - 401：记下被拒令牌，令牌值不变前不再发请求；
/// - 400、403：契约错误，只记一次本地日志（不含令牌与学生信息）。
class DataPlatformClient {
  DataPlatformClient({
    required this.baseUrl,
    required this.sessionToken,
    this.renewToken,
    http.Client? client,
    void Function(String message)? log,
  }) : _client = client ?? http.Client(),
       _log = log ?? ((_) {});

  final String baseUrl;
  final String? Function() sessionToken;

  /// 401 后取别的标签页换发的新令牌（S-81-k，hub 注入 AuthController.renewToken）。
  /// 返回与失败令牌不同的非空令牌才重发，每次请求最多重发一次（MA-193）。
  final Future<String?> Function(String? failed)? renewToken;
  final http.Client _client;
  final void Function(String) _log;
  String? _rejectedToken;
  bool _loggedContractError = false;

  /// 是否当前可以发请求（有地址且有令牌，且令牌未被 401 拒绝）。
  bool get canSend {
    if (parseDataPlatformBaseUrl(baseUrl) == null) return false;
    final t = sessionToken();
    return t != null && t.isNotEmpty && t != _rejectedToken;
  }

  Future<void> post(String path, Map<String, Object?> body) async {
    final u = parseDataPlatformBaseUrl(baseUrl);
    final token = sessionToken();
    if (u == null ||
        token == null ||
        token.isEmpty ||
        token == _rejectedToken) {
      throw StateError('data platform not available');
    }
    final base = u.toString().replaceAll(RegExp(r'/+$'), '');
    Future<http.Response> send(String t) => _client
        .post(
          Uri.parse(base + path),
          headers: {
            'content-type': 'application/json',
            'Authorization': 'Bearer $t',
          },
          body: jsonEncode(body),
        )
        .timeout(const Duration(seconds: 10));
    var res = await send(token);
    var usedToken = token;
    if (res.statusCode == 401 && renewToken != null) {
      final fresh = await renewToken!(token);
      if (fresh != null && fresh.isNotEmpty && fresh != token) {
        usedToken = fresh;
        res = await send(fresh);
      }
    }
    final code = res.statusCode;
    if (code >= 200 && code < 300) return;
    if (code == 401) _rejectedToken = usedToken;
    if ((code == 400 || code == 403) && !_loggedContractError) {
      _loggedContractError = true;
      _log('math sync contract error $code on $path');
    }
    throw StateError('data platform request failed $code');
  }

  /// 掌握事件发送函数（交给 MasteryPublisher）。
  Future<void> sendMastery(Map<String, Object?> payload) =>
      post(masteryEventsPath, payload);

  Future<void> uploadProgress({
    required String userId,
    required String unit,
    required Map<String, Object?> progress,
  }) => post(progressSyncPath, {
    'userId': userId,
    'unit': unit,
    'progress': progress,
  });
}

/// 进度上传：本地存储为准，变化后上传最新快照；失败保留「待同步」，下次再调 [flush] 重试。
class ProgressUploader {
  ProgressUploader({required this.userId, required this.client});

  final String userId;
  final DataPlatformClient client;
  Map<String, Object?>? _pending;
  bool _running = false;

  bool get hasPending => _pending != null;

  /// 记录最新快照（覆盖旧的待同步）并尝试上传。
  Future<bool> submit(Map<String, Object?> progress) {
    _pending = progress;
    return flush();
  }

  /// 无令牌时不发请求，保留待同步；成功返回 true。
  Future<bool> flush() async {
    final snap = _pending;
    if (snap == null || _running || !client.canSend) return false;
    _running = true;
    try {
      await client.uploadProgress(
        userId: userId,
        unit: mathProgressUnit,
        progress: snap,
      );
      if (identical(_pending, snap)) _pending = null;
      return true;
    } catch (_) {
      return false;
    } finally {
      _running = false;
    }
  }
}
