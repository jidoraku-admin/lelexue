import 'dart:convert';

import 'package:http/http.dart' as http;

import 'guardian_consent.dart';

const String _purposePrefix = 'guardian-consent:';

/// 同意用途串：服务端只存 purpose，文本版本编进 purpose，版本更新即需重新同意。
String consentPurposeFor(String version) => '$_purposePrefix$version';

/// 真实提交传输层（WBS 17.9，英语-114，#911）：
/// `POST /api/identity/parents/{parentId}/students/{studentId}/consent`，
/// 体 `{purpose,granted:true,password}`；服务端要求家长口令二次确认。
/// [password] 由界面在提交时取，不落盘、不缓存。
SubmitConsentTransport httpSubmitConsentTransport({
  required Uri baseUrl,
  required Future<String> Function() password,
  http.Client? client,
  Duration timeout = const Duration(seconds: 10),
}) {
  final c = client ?? http.Client();
  return (parentId, studentId, version) async {
    final res = await c
        .post(
          _consentUri(baseUrl, parentId, studentId),
          headers: const {'content-type': 'application/json'},
          body: jsonEncode({
            'purpose': consentPurposeFor(version),
            'granted': true,
            'password': await password(),
          }),
        )
        .timeout(timeout);
    return res.statusCode;
  };
}

/// 真实读取传输层：`GET …/consent`，记录按时间倒序；取最近一条
/// `guardian-consent:*` 记录，granted 为 true 返回版本，撤回或无记录返回 null。
LoadConsentTransport httpLoadConsentTransport({
  required Uri baseUrl,
  http.Client? client,
  Duration timeout = const Duration(seconds: 10),
}) {
  final c = client ?? http.Client();
  return (parentId, studentId) async {
    final res = await c
        .get(_consentUri(baseUrl, parentId, studentId))
        .timeout(timeout);
    if (res.statusCode != 200) {
      throw StateError('consent load failed: ${res.statusCode}');
    }
    final body = jsonDecode(utf8.decode(res.bodyBytes));
    final records = body is Map ? body['records'] : null;
    if (records is! List) return null;
    for (final r in records) {
      if (r is Map && r['purpose'] is String) {
        final p = r['purpose'] as String;
        if (!p.startsWith(_purposePrefix)) continue;
        return r['granted'] == true ? p.substring(_purposePrefix.length) : null;
      }
    }
    return null;
  };
}

Uri _consentUri(Uri baseUrl, String parentId, String studentId) {
  final base = baseUrl.toString().replaceAll(RegExp(r'/+$'), '');
  final p = Uri.encodeComponent(parentId);
  final s = Uri.encodeComponent(studentId);
  return Uri.parse('$base/api/identity/parents/$p/students/$s/consent');
}
