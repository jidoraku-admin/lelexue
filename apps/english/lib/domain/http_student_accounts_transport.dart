import 'dart:convert';

import 'package:http/http.dart' as http;

import 'student_accounts.dart';

/// 真实学生账号传输层（WBS 17.2，英语-67，#893）。
///
/// 依据：identity.md §8.5。口令只在请求体里出现，不写日志、不落盘。
/// 网络异常与超时直接抛出，由 [StudentAdminService] 映射为 network。

/// `POST /api/identity/parents/{parentId}/students`，体 `{studentId,loginName,password?}`。
CreateStudentTransport httpCreateStudentTransport({
  required Uri baseUrl,
  http.Client? client,
  Duration timeout = const Duration(seconds: 10),
}) {
  final c = client ?? http.Client();
  return (parentId, studentId, loginName, password) async {
    final p = Uri.encodeComponent(parentId);
    final body = <String, Object>{
      'studentId': studentId,
      'loginName': loginName,
    };
    if (password != null) body['password'] = password;
    final res = await c
        .post(
          _uri(baseUrl, '/parents/$p/students'),
          headers: const {'content-type': 'application/json'},
          body: jsonEncode(body),
        )
        .timeout(timeout);
    return _parse(res);
  };
}

/// `POST /api/identity/parents/{parentId}/students/{studentId}/password`，体 `{password}`。
ResetPasswordTransport httpResetPasswordTransport({
  required Uri baseUrl,
  http.Client? client,
  Duration timeout = const Duration(seconds: 10),
}) {
  final c = client ?? http.Client();
  return (parentId, studentId, password) async {
    final p = Uri.encodeComponent(parentId);
    final s = Uri.encodeComponent(studentId);
    final res = await c
        .post(
          _uri(baseUrl, '/parents/$p/students/$s/password'),
          headers: const {'content-type': 'application/json'},
          body: jsonEncode({'password': password}),
        )
        .timeout(timeout);
    return _parse(res);
  };
}

Uri _uri(Uri baseUrl, String path) {
  final base = baseUrl.toString().replaceAll(RegExp(r'/+$'), '');
  return Uri.parse('$base/api/identity$path');
}

AdminResponse _parse(http.Response res) {
  String? userId, error;
  try {
    final body = jsonDecode(utf8.decode(res.bodyBytes));
    if (body is Map) {
      String? str(String k) => body[k] is String ? body[k] as String : null;
      userId = str('userId') ?? str('studentId');
      error = str('error');
    }
  } catch (_) {
    // 响应体不是 JSON：只按状态码处理。
  }
  return AdminResponse(status: res.statusCode, userId: userId, error: error);
}
