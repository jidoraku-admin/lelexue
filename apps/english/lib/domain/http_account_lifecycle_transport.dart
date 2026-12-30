import 'dart:convert';

import 'package:http/http.dart' as http;

import '../data/user_scope.dart';
import 'account_lifecycle.dart';
import 'student_accounts.dart';

/// 真实冻结/注销传输层（WBS 17.5，EN-T-215）。
/// `POST /api/identity/parents/{parentId}/students/{studentId}/{freeze|unfreeze|delete}`。
LifecycleTransport httpLifecycleTransport({
  required Uri baseUrl,
  http.Client? client,
  Duration timeout = const Duration(seconds: 10),
}) {
  final c = client ?? http.Client();
  return (parentId, studentId, action) async {
    final p = Uri.encodeComponent(parentId);
    final s = Uri.encodeComponent(studentId);
    final base = baseUrl.toString().replaceAll(RegExp(r'/+$'), '');
    final res = await c
        .post(
          Uri.parse('$base/api/identity/parents/$p/students/$s/${action.name}'),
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
    return AdminResponse(status: res.statusCode, error: error);
  };
}

/// 清除本机全部英语学习数据（进度、错题反馈、埋点、每日计划、收集等，键前缀 `english.`）。
/// 本机的英语数据按学生分开保存（见 data/user_scope.dart），只清这名学生的。
Future<void> wipeLocalEnglishData(String studentId) =>
    wipeEnglishUserData(studentId);
