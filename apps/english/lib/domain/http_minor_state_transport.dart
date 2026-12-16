import 'dart:convert';

import 'package:http/http.dart' as http;

import 'minor_mode.dart';

/// 真实读取传输层（WBS 17.7，英语-112，#907）：
/// `GET /api/identity/accounts/{userId}/minor-state`。
/// 非 200 抛异常，由 [loadMinorState] 按未成年人处理。
MinorStateTransport httpMinorStateTransport({
  required Uri baseUrl,
  http.Client? client,
  Duration timeout = const Duration(seconds: 10),
  String? Function()? sessionToken,
}) {
  final c = client ?? http.Client();
  return (userId) async {
    final base = baseUrl.toString().replaceAll(RegExp(r'/+$'), '');
    final uri = Uri.parse(
      '$base/api/identity/accounts/${Uri.encodeComponent(userId)}/minor-state',
    );
    final token = sessionToken?.call();
    if (token == null || token.isEmpty) throw StateError('no session token');
    final res = await c
        .get(uri, headers: {'X-Lelexue-Session-Token': token})
        .timeout(timeout);
    if (res.statusCode != 200) {
      throw StateError('minor-state failed: ${res.statusCode}');
    }
    return jsonDecode(utf8.decode(res.bodyBytes));
  };
}
