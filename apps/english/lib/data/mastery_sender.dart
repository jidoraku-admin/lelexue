import 'dart:convert';

import 'package:http/http.dart' as http;

import '../domain/http_analytics_transport.dart';
import 'mastery_publisher.dart';

/// 掌握事件上传路径（服务端接口约定待共通对话确认，同 #3035；未配置地址时不发请求）。
const String masteryEventsPath = '/api/data-platform/mastery/events';

/// 用服务地址创建掌握事件发送函数；地址未配置或非法时返回 null。
/// 非 2xx、网络异常、超时都抛错，由 [MasteryPublisher] 保留队列待重试。
MasteryPublisherSender? createMasterySender({
  String baseUrl = dataPlatformBaseUrlFromEnv,
  http.Client? client,
  String? Function()? sessionToken,
}) {
  final u = parseDataPlatformBaseUrl(baseUrl);
  if (u == null) return null;
  final base = u.toString().replaceAll(RegExp(r'/+$'), '');
  final c = client ?? http.Client();
  return (payload) async {
    // 契约 9.1：无令牌不发请求（抛错，队列保留待重试）。
    final token = sessionToken?.call();
    if (token == null || token.isEmpty) throw StateError('no session token');
    final res = await c
        .post(
          Uri.parse('$base$masteryEventsPath'),
          headers: {
            'content-type': 'application/json',
            'Authorization': 'Bearer $token',
          },
          body: jsonEncode(payload),
        )
        .timeout(const Duration(seconds: 10));
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw StateError('mastery publish failed ${res.statusCode}');
    }
  };
}
