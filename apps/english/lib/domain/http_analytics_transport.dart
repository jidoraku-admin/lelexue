import 'dart:convert';

import 'package:http/http.dart' as http;

import 'analytics_upload.dart';

/// 数据平台地址（WBS 20.4，EN-T-101，#949）。
/// 构建时用 `--dart-define=LELEXUE_DATA_PLATFORM_BASE_URL=https://…` 注入；
/// 未配置时为空串，视为「未配置」，不发任何请求。
const String dataPlatformBaseUrlFromEnv = String.fromEnvironment(
  'LELEXUE_DATA_PLATFORM_BASE_URL',
);

/// 埋点接收入口路径（接收端 AnalyticsReceiver.httpHandler，只收 POST）。
const String analyticsIngestPath = '/api/data-platform/analytics/events';

/// 解析服务地址：只接受 http/https 且带主机的绝对地址，否则返回 null。
Uri? parseDataPlatformBaseUrl(String raw) {
  final s = raw.trim();
  if (s.isEmpty) return null;
  final u = Uri.tryParse(s);
  if (u == null || !u.hasAuthority || u.host.isEmpty) return null;
  if (u.scheme != 'http' && u.scheme != 'https') return null;
  return u;
}

/// 真实埋点传输层：把一条事件 POST 到数据平台。
///
/// 状态码映射（与 AnalyticsReceiver 约定一致）：
/// 200 且 outcome=duplicate → duplicate；其他 200 → accepted；
/// 400 → rejected（永久拒绝）；其余（503、405、5xx、网络异常、超时、
/// 路由未就绪的 404 等）→ retry，事件留在本地队列。
class HttpAnalyticsTransport implements AnalyticsTransport {
  HttpAnalyticsTransport({
    required Uri baseUrl,
    http.Client? client,
    this.timeout = const Duration(seconds: 10),
  }) : _base = baseUrl.toString().replaceAll(RegExp(r'/+$'), ''),
       _client = client ?? http.Client();

  final String _base;
  final http.Client _client;
  final Duration timeout;

  @override
  Future<UploadOutcome> send(Map<String, Object?> payload) async {
    try {
      final res = await _client
          .post(
            Uri.parse('$_base$analyticsIngestPath'),
            headers: const {'content-type': 'application/json'},
            body: jsonEncode(payload),
          )
          .timeout(timeout);
      if (res.statusCode == 400) return UploadOutcome.rejected;
      if (res.statusCode == 200) {
        try {
          final body = jsonDecode(utf8.decode(res.bodyBytes));
          if (body is Map && body['outcome'] == 'duplicate') {
            return UploadOutcome.duplicate;
          }
        } catch (_) {
          // 响应体不是 JSON：200 视为成功。
        }
        return UploadOutcome.accepted;
      }
      return UploadOutcome.retry;
    } catch (_) {
      return UploadOutcome.retry;
    }
  }
}

/// 用服务地址创建传输层；地址未配置或非法时返回 null。
HttpAnalyticsTransport? createAnalyticsTransport({
  String baseUrl = dataPlatformBaseUrlFromEnv,
  http.Client? client,
}) {
  final u = parseDataPlatformBaseUrl(baseUrl);
  if (u == null) return null;
  return HttpAnalyticsTransport(baseUrl: u, client: client);
}
