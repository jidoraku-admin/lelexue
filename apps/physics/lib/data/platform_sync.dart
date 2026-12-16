import 'dart:convert';

import 'package:http/http.dart' as http;

/// 数据平台地址：构建时用 `--dart-define=LELEXUE_DATA_PLATFORM_BASE_URL=服务地址` 注入；
/// 未配置为空串，不发请求（hub-contract 9.5）。
const String dataPlatformBaseUrlFromEnv = String.fromEnvironment(
  'LELEXUE_DATA_PLATFORM_BASE_URL',
);

const String masteryEventsPath = '/api/data-platform/mastery/events';
const String progressSyncPath = '/api/data-platform/progress/sync';

/// 物理进度单元码：带学科前缀（hub-contract 9.3），不超过 32 个字符。
const String physicsProgressUnit = 'physics:progress';

/// 只接受 http/https 且带主机的绝对地址，否则返回 null。
Uri? parseDataPlatformBaseUrl(String raw) {
  final s = raw.trim();
  if (s.isEmpty) return null;
  final u = Uri.tryParse(s);
  if (u == null || !u.hasAuthority || u.host.isEmpty) return null;
  if (u.scheme != 'http' && u.scheme != 'https') return null;
  return u;
}

/// 服务端返回非 2xx。
class PlatformHttpError implements Exception {
  PlatformHttpError(this.statusCode);
  final int statusCode;
  @override
  String toString() => 'platform request failed $statusCode';
}

/// 无令牌：不发请求，数据留在本地。
class NoSessionToken implements Exception {
  const NoSessionToken();
  @override
  String toString() => 'no session token';
}

Future<void> _post(
  http.Client c,
  Uri url,
  String token,
  Map<String, Object?> body,
) async {
  final res = await c
      .post(
        url,
        headers: {
          'content-type': 'application/json',
          'authorization': 'Bearer $token',
        },
        body: jsonEncode(body),
      )
      .timeout(const Duration(seconds: 10));
  if (res.statusCode < 200 || res.statusCode >= 300) {
    throw PlatformHttpError(res.statusCode);
  }
}

String _base(Uri u) => u.toString().replaceAll(RegExp(r'/+$'), '');

/// 掌握事件发送函数；地址未配置或非法时返回 null。
/// 每次发送时才取令牌（不缓存）；无令牌抛 [NoSessionToken]，发布器保留队列。
Future<void> Function(Map<String, Object?> payload)? createMasterySender({
  required String? Function()? sessionToken,
  String baseUrl = dataPlatformBaseUrlFromEnv,
  http.Client? client,
}) {
  final u = parseDataPlatformBaseUrl(baseUrl);
  if (u == null) return null;
  final url = Uri.parse('${_base(u)}$masteryEventsPath');
  final c = client ?? http.Client();
  return (payload) async {
    final token = sessionToken?.call();
    if (token == null || token.isEmpty) throw const NoSessionToken();
    await _post(c, url, token, payload);
  };
}

/// 进度上传函数：把 [progressJson]（JSON 对象字符串）按 [unit] 覆盖上传。
typedef PhysicsProgressUploader = Future<void> Function(
  String unit,
  String progressJson,
);

PhysicsProgressUploader? createProgressUploader({
  required String userId,
  required String? Function()? sessionToken,
  String baseUrl = dataPlatformBaseUrlFromEnv,
  http.Client? client,
}) {
  final u = parseDataPlatformBaseUrl(baseUrl);
  if (u == null) return null;
  final url = Uri.parse('${_base(u)}$progressSyncPath');
  final c = client ?? http.Client();
  return (unit, progressJson) async {
    final token = sessionToken?.call();
    if (token == null || token.isEmpty) throw const NoSessionToken();
    await _post(c, url, token, {
      'userId': userId,
      'unit': unit,
      'progress': jsonDecode(progressJson),
    });
  };
}

/// 进度上传调度：进度变化后上传，本地存储仍为准。
///
/// - 无令牌：不发请求，保留待同步标记；
/// - 网络错误、超时、5xx：保留标记，下次变化或回到前台再试；
/// - 401：令牌失效，令牌值变化前不再重试；
/// - 400、403：契约错误，丢弃该快照，不无限重试（下次进度变化再发新快照）。
class PhysicsProgressSyncer {
  PhysicsProgressSyncer({
    required this.uploader,
    required this.sessionToken,
    this.unit = physicsProgressUnit,
  });

  final PhysicsProgressUploader? uploader;
  final String? Function()? sessionToken;
  final String unit;

  String? _pending;
  String? _blockedToken;
  bool _running = false;

  bool get hasPending => _pending != null;

  /// 记录最新进度快照并尝试上传。
  Future<void> submit(String progressJson) {
    _pending = progressJson;
    return flush();
  }

  /// 补传待同步的快照（启动或回到前台时调用）。
  Future<void> flush() async {
    final up = uploader;
    if (up == null || _running) return;
    final token = sessionToken?.call();
    if (token == null || token.isEmpty) return;
    if (_blockedToken != null && _blockedToken == token) return;
    _blockedToken = null;
    _running = true;
    try {
      while (_pending != null) {
        final snapshot = _pending!;
        try {
          await up(unit, snapshot);
        } on PlatformHttpError catch (e) {
          if (e.statusCode == 401) {
            _blockedToken = token;
          } else if (e.statusCode == 400 || e.statusCode == 403) {
            if (identical(_pending, snapshot)) _pending = null;
          }
          return;
        } catch (_) {
          return;
        }
        if (identical(_pending, snapshot)) _pending = null;
      }
    } finally {
      _running = false;
    }
  }
}
