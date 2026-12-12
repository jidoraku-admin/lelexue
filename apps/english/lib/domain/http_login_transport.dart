import 'dart:convert';

import 'package:http/http.dart' as http;

import 'parent_login.dart';

/// 真实登录传输层（WBS 17.1，英语-87，#889）。
///
/// 依据：identity.md §9.7 `POST /login`，路径前缀 `/api/identity`。
/// 请求体 `{loginName, password}`；响应 200 `{userId, kind}`，
/// 失败 `{"error": "<code>"}`。口令只在请求体里出现，不写日志、不落盘。
/// 网络异常与超时直接抛出，由 [ParentLoginController] 映射为 network。
LoginTransport httpLoginTransport({
  required Uri baseUrl,
  String type = 'parent',
  http.Client? client,
  Duration timeout = const Duration(seconds: 10),
}) {
  final c = client ?? http.Client();
  return (String loginName, String password) async {
    final base = baseUrl.toString().replaceAll(RegExp(r'/+$'), '');
    final res = await c
        .post(
          Uri.parse('$base/api/identity/login'),
          headers: const {'content-type': 'application/json'},
          body: jsonEncode({
            'type': type,
            'loginName': loginName,
            'password': password,
          }),
        )
        .timeout(timeout);
    return _parse(res);
  };
}

LoginResponse _parse(http.Response res) {
  String? userId, kind, error, sessionToken, expiresAt;
  var mustChange = false;
  try {
    final body = jsonDecode(utf8.decode(res.bodyBytes));
    if (body is Map) {
      String? str(String k) => body[k] is String ? body[k] as String : null;
      userId = str('userId');
      kind = str('kind');
      error = str('error');
      sessionToken = str('sessionToken');
      expiresAt = str('expiresAt');
      mustChange = body['mustChangePassword'] == true;
    }
  } catch (_) {
    // 响应体不是 JSON：只按状态码处理。
  }
  return LoginResponse(
    status: res.statusCode,
    userId: userId,
    kind: kind,
    error: error,
    sessionToken: sessionToken,
    expiresAt: expiresAt,
    mustChangePassword: mustChange,
  );
}

/// 真实刷新传输层：`POST /api/identity/sessions/refresh`，体 `{sessionToken}`。
RefreshTransport httpRefreshTransport({
  required Uri baseUrl,
  http.Client? client,
  Duration timeout = const Duration(seconds: 10),
}) {
  final c = client ?? http.Client();
  return (String sessionToken) async {
    final base = baseUrl.toString().replaceAll(RegExp(r'/+$'), '');
    final res = await c
        .post(
          Uri.parse('$base/api/identity/sessions/refresh'),
          headers: const {'content-type': 'application/json'},
          body: jsonEncode({'sessionToken': sessionToken}),
        )
        .timeout(timeout);
    return _parse(res);
  };
}

/// 真实登出传输层：`POST /api/identity/sessions/logout`，体 `{sessionToken}`。
/// 服务端幂等；令牌只在请求体里出现，不写日志。
LogoutTransport httpLogoutTransport({
  required Uri baseUrl,
  http.Client? client,
  Duration timeout = const Duration(seconds: 10),
}) {
  final c = client ?? http.Client();
  return (String sessionToken) async {
    final base = baseUrl.toString().replaceAll(RegExp(r'/+$'), '');
    await c
        .post(
          Uri.parse('$base/api/identity/sessions/logout'),
          headers: const {'content-type': 'application/json'},
          body: jsonEncode({'sessionToken': sessionToken}),
        )
        .timeout(timeout);
  };
}
