// 物理学习进度与掌握事件带令牌存到服务端（PH-IN-13，S-49-a 契约 hub-contract.md 第 9 节）。
// 本地存储始终为准；无令牌、未配置地址时一律不发请求。令牌只经函数取用，不缓存、不写日志与载荷。
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared/core/core.dart';

/// 数据平台地址；构建时 `--dart-define=LELEXUE_DATA_PLATFORM_BASE_URL=https://…`，未配置为空串。
const String physicsDataPlatformBaseUrl = String.fromEnvironment(
  'LELEXUE_DATA_PLATFORM_BASE_URL',
);

const String physicsMasteryEventsPath = '/api/data-platform/mastery/events';
const String physicsProgressSyncPath = '/api/data-platform/progress/sync';

/// 物理章节进度的服务端 unit（契约 9.3：非英语学科加学科前缀，总长不超过 32）。
const String physicsProgressUnit = 'physics:progress';

/// 只接受 http/https 且带主机的绝对地址；否则返回 null。
Uri? parsePhysicsBaseUrl(String raw) {
  final s = raw.trim();
  if (s.isEmpty) return null;
  final u = Uri.tryParse(s);
  if (u == null || !u.hasAuthority || u.host.isEmpty) return null;
  if (u.scheme != 'http' && u.scheme != 'https') return null;
  return u;
}

/// 物理服务端同步：掌握事件发送与进度上传。
class PhysicsServerSync {
  PhysicsServerSync({
    required this.sessionToken,
    String baseUrl = physicsDataPlatformBaseUrl,
    http.Client? client,
    this.timeout = const Duration(seconds: 10),
    void Function(String message)? log,
  }) : _base = parsePhysicsBaseUrl(
         baseUrl,
       )?.toString().replaceAll(RegExp(r'/+$'), ''),
       _client = client ?? http.Client(),
       _log = log ?? ((_) {});

  /// 取当前会话令牌；未登录返回 null。
  final String? Function()? sessionToken;
  final String? _base;
  final http.Client _client;
  final Duration timeout;
  final void Function(String) _log;

  // 401 后在令牌变化前不再重试；400/403 契约错误只记一次日志。
  String? _rejectedToken;
  bool _contractLogged = false;

  /// 地址已配置且当前有令牌。
  bool get canSend => _base != null && _token() != null;

  String? _token() {
    final t = sessionToken?.call();
    return (t == null || t.isEmpty) ? null : t;
  }

  Future<void> _post(String path, Object body) async {
    final token = _token();
    final base = _base;
    if (base == null || token == null) {
      throw StateError('server sync not available');
    }
    if (token == _rejectedToken) throw StateError('token rejected');
    final res = await _client
        .post(
          Uri.parse('$base$path'),
          headers: {
            'content-type': 'application/json',
            'authorization': 'Bearer $token',
          },
          body: jsonEncode(body),
        )
        .timeout(timeout);
    final code = res.statusCode;
    if (code >= 200 && code < 300) return;
    if (code == 401) _rejectedToken = token;
    if ((code == 400 || code == 403) && !_contractLogged) {
      _contractLogged = true;
      _log('physics sync $path rejected $code');
    }
    throw StateError('sync failed $code');
  }

  /// 掌握事件发送函数（供 PhysicsMasteryPublisher）；失败抛错，由队列保留重试。
  Future<void> sendMastery(Map<String, Object?> payload) =>
      _post(physicsMasteryEventsPath, payload);

  /// 上传进度快照；[progressJson] 为本地进度 JSON。无令牌或未配置时返回 false 且不发请求；
  /// 成功返回 true；失败返回 false（本地保留，下次再试）。
  Future<bool> uploadProgress(UserId userId, String progressJson) async {
    if (!canSend) return false;
    try {
      await _post(physicsProgressSyncPath, {
        'userId': userId.value,
        'unit': physicsProgressUnit,
        'progress': jsonDecode(progressJson),
      });
      return true;
    } catch (_) {
      return false;
    }
  }
}
