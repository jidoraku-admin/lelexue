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
}) {
  final u = parseDataPlatformBaseUrl(baseUrl);
  if (u == null) return null;
  final base = u.toString().replaceAll(RegExp(r'/+$'), '');
  final c = client ?? http.Client();
  return (payload) async {
    final res = await c
        .post(
          Uri.parse('$base$masteryEventsPath'),
          headers: const {'content-type': 'application/json'},
          body: jsonEncode(payload),
        )
        .timeout(const Duration(seconds: 10));
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw StateError('mastery publish failed ${res.statusCode}');
    }
  };
}
