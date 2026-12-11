import 'dart:convert';

import 'package:http/http.dart' as http;

import 'analytics_upload.dart';

/// 真实埋点传输层（WBS 20.4，EN-T-101，#949）。
///
/// 依据：数据平台 AnalyticsReceiver（D-22）的状态码约定：
/// 200 首次入库或重复（响应 `{"outcome":"accepted|duplicate"}`）、
/// 400 永久拒绝（不重试）、503 暂时失败（保留队列重试）。
/// 接收入口路径在数据平台尚未固定，默认 `/api/analytics/events`，可通过 [path] 覆盖。
/// 网络异常与超时按 retry 处理；不记录载荷内容。
class HttpAnalyticsTransport implements AnalyticsTransport {
  HttpAnalyticsTransport({
    required this.baseUrl,
    this.path = '/api/analytics/events',
    http.Client? client,
    this.timeout = const Duration(seconds: 10),
  }) : _client = client ?? http.Client();

  final Uri baseUrl;
  final String path;
  final Duration timeout;
  final http.Client _client;

  @override
  Future<UploadOutcome> send(Map<String, Object?> payload) async {
    final base = baseUrl.toString().replaceAll(RegExp(r'/+$'), '');
    final http.Response res;
    try {
      res = await _client
          .post(
            Uri.parse('$base$path'),
            headers: const {'content-type': 'application/json'},
            body: jsonEncode(payload),
          )
          .timeout(timeout);
    } catch (_) {
      return UploadOutcome.retry;
    }
    final code = res.statusCode;
    if (code == 200) {
      try {
        final body = jsonDecode(utf8.decode(res.bodyBytes));
        if (body is Map && body['outcome'] == 'duplicate') {
          return UploadOutcome.duplicate;
        }
      } catch (_) {
        // 响应体不是 JSON：200 视为首次入库。
      }
      return UploadOutcome.accepted;
    }
    if (code == 400) return UploadOutcome.rejected;
    return UploadOutcome.retry;
  }
}
