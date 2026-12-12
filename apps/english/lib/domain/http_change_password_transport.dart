import 'dart:convert';

import 'package:http/http.dart' as http;

import 'parent_login.dart';

/// 真实改口令传输层：`POST /api/identity/accounts/{userId}/password`，
/// 体 `{oldPassword,newPassword,keepSessionToken}`。口令只在请求体里出现。
ChangePasswordTransport httpChangePasswordTransport({
  required Uri baseUrl,
  http.Client? client,
  Duration timeout = const Duration(seconds: 10),
}) {
  final c = client ?? http.Client();
  return (userId, oldPassword, newPassword, keepSessionToken) async {
    final base = baseUrl.toString().replaceAll(RegExp(r'/+$'), '');
    final uid = Uri.encodeComponent(userId);
    final res = await c
        .post(
          Uri.parse('$base/api/identity/accounts/$uid/password'),
          headers: const {'content-type': 'application/json'},
          body: jsonEncode({
            'oldPassword': oldPassword,
            'newPassword': newPassword,
            'keepSessionToken': keepSessionToken,
          }),
        )
        .timeout(timeout);
    String? error;
    try {
      final body = jsonDecode(utf8.decode(res.bodyBytes));
      if (body is Map && body['error'] is String) {
        error = body['error'] as String;
      }
    } catch (_) {
      // 响应体不是 JSON：只按状态码处理。
    }
    return ChangePasswordResponse(res.statusCode, error);
  };
}
