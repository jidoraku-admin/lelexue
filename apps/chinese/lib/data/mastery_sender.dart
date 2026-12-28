import 'dart:convert';

import 'package:http/http.dart' as http;

import '../domain/mastery_publisher.dart';

/// 数据平台地址（同英语）：构建时用
/// `--dart-define=LELEXUE_DATA_PLATFORM_BASE_URL=服务地址` 注入；未配置为空串，不发请求。
const String dataPlatformBaseUrlFromEnv = String.fromEnvironment(
  'LELEXUE_DATA_PLATFORM_BASE_URL',
);

/// 掌握事件上传路径（服务端接口约定待共通对话确认，同英语 #3035）。
const String masteryEventsPath = '/api/data-platform/mastery/events';

/// 只接受 http/https 且带主机的绝对地址，否则返回 null。
Uri? parseDataPlatformBaseUrl(String raw) {
  final s = raw.trim();
  if (s.isEmpty) return null;
  final u = Uri.tryParse(s);
  if (u == null || !u.hasAuthority || u.host.isEmpty) return null;
  if (u.scheme != 'http' && u.scheme != 'https') return null;
  return u;
}

/// 创建掌握事件发送函数；地址未配置或非法时返回 null（只入队不发送）。
/// 非 2xx、网络异常、超时都抛错，由发布器保留队列待重试。
ChineseMasterySender? createMasterySender({
  String baseUrl = dataPlatformBaseUrlFromEnv,
  http.Client? client,
  String? Function()? sessionToken,
  Future<String?> Function(String? failed)? renewToken,
}) {
  final u = parseDataPlatformBaseUrl(baseUrl);
  if (u == null) return null;
  final base = u.toString().replaceAll(RegExp(r'/+$'), '');
  final c = client ?? http.Client();
  return (payload) async {
    // 无令牌不发请求（S-49-a 9.1）：抛错让发布器保留队列。
    final token = sessionToken?.call();
    if (token == null || token.isEmpty) {
      throw StateError('mastery publish skipped: no session token');
    }
    Future<http.Response> send(String t) => c
        .post(
          Uri.parse('$base$masteryEventsPath'),
          headers: {
            'content-type': 'application/json',
            'Authorization': 'Bearer $t',
          },
          body: jsonEncode(payload),
        )
        .timeout(const Duration(seconds: 10));
    var res = await send(token);
    // CH-210：401 后换令牌重发一次，仍失败才抛错（发布器保留队列）。
    if (res.statusCode == 401 && renewToken != null) {
      final fresh = await renewToken(token);
      if (fresh != null && fresh.isNotEmpty && fresh != token) {
        res = await send(fresh);
      }
    }
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw StateError('mastery publish failed ${res.statusCode}');
    }
  };
}
