// 数学进度与掌握事件上传服务端（MA-45-a，依据 hub-contract.md §9）。
// 令牌只通过函数取用，不缓存、不落盘、不进载荷；无令牌或未配置地址时不发请求。
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../mastery/mastery_publisher.dart';

/// 数据平台地址，构建时用 --dart-define=LELEXUE_DATA_PLATFORM_BASE_URL 注入。
const String dataPlatformBaseUrlFromEnv =
    String.fromEnvironment('LELEXUE_DATA_PLATFORM_BASE_URL');

const String masteryEventsPath = '/api/data-platform/mastery/events';
const String progressSyncPath = '/api/data-platform/progress/sync';

/// 数学进度快照的 unit 码（契约 §9.3：非英语学科加学科前缀，且不超过 32 字符）。
const String mathProgressUnit = 'math:all';

String? _base(String baseUrl) {
  final u = Uri.tryParse(baseUrl.trim());
  if (u == null || !u.hasScheme || u.host.isEmpty) return null;
  return baseUrl.trim().replaceAll(RegExp(r'/+$'), '');
}

Future<void> _post(
  http.Client c,
  String url,
  String token,
  Object body,
) async {
  final res = await c
      .post(
        Uri.parse(url),
        headers: {
          'content-type': 'application/json',
          'authorization': 'Bearer $token',
        },
        body: jsonEncode(body),
      )
      .timeout(const Duration(seconds: 10));
  if (res.statusCode < 200 || res.statusCode >= 300) {
    throw StateError('upload failed ${res.statusCode}');
  }
}

/// 掌握事件发送器；地址或令牌函数未提供时返回 null。
/// 令牌函数返回 null 时抛错（不发请求），由发布队列保留重试。
MasteryPublisherSender? createMasterySender({
  required String? Function()? sessionToken,
  String baseUrl = dataPlatformBaseUrlFromEnv,
  http.Client? client,
}) {
  final base = _base(baseUrl);
  if (base == null || sessionToken == null) return null;
  final c = client ?? http.Client();
  return (payload) async {
    final t = sessionToken();
    if (t == null || t.isEmpty) throw StateError('no session token');
    await _post(c, '$base$masteryEventsPath', t, payload);
  };
}

/// 进度上传器：[upload] 保存待同步快照并尝试上传；失败保留，下次 [upload] 或 [retry] 再试。
/// 401 后不重试，直到令牌变化。
class ProgressUploader {
  ProgressUploader({
    required this.userId,
    required this.sessionToken,
    String baseUrl = dataPlatformBaseUrlFromEnv,
    this.client,
  }) : _base0 = _base(baseUrl);

  final String userId;
  final String? Function()? sessionToken;
  final String? _base0;
  final http.Client? client;
  http.Client? _c;
  String? _pending;
  String? _blockedToken;

  bool get hasPending => _pending != null;

  Future<bool> upload(String progressJson) {
    _pending = progressJson;
    return retry();
  }

  Future<bool> retry() async {
    final json = _pending;
    final base = _base0;
    final tokenFn = sessionToken;
    if (json == null || base == null || tokenFn == null) return false;
    final t = tokenFn();
    if (t == null || t.isEmpty || t == _blockedToken) return false;
    try {
      _c ??= client ?? http.Client();
      await _post(_c!, '$base$progressSyncPath', t, {
        'userId': userId,
        'unit': mathProgressUnit,
        'progress': jsonDecode(json),
      });
      if (_pending == json) _pending = null;
      return true;
    } catch (e) {
      if (e is StateError && e.message.endsWith('401')) _blockedToken = t;
      return false;
    }
  }
}
