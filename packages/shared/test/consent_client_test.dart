import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared/identity/consent_client.dart';

Future<String?> _submit(ConsentClient c, {bool granted = true}) => c.submit(
      parentId: 'p1',
      studentId: 's1',
      purpose: 'learning_data',
      granted: granted,
      password: 'secret',
      textVersion: 'v0',
    );

void main() {
  test('提交带文书版本号，路径正确，成功返回 null', () async {
    Uri? uri;
    Map<String, dynamic>? sent;
    final c = ConsentClient(
      baseUrl: Uri.parse('https://x.test/'),
      httpPost: (u, h, b) async {
        uri = u;
        sent = jsonDecode(b) as Map<String, dynamic>;
        return (status: 201, body: '{}');
      },
    );
    expect(await _submit(c, granted: false), isNull);
    expect(uri!.path, '/api/identity/parents/p1/students/s1/consent');
    expect(sent!['textVersion'], 'v0');
    expect(sent!['granted'], false);
  });

  test('错误状态与网络异常给出不含口令的文字', () async {
    for (final s in [400, 401, 403, 500]) {
      final c = ConsentClient(
        baseUrl: Uri.parse('https://x.test'),
        httpPost: (u, h, b) async => (status: s, body: ''),
      );
      final r = await _submit(c);
      expect(r, isNotNull);
      expect(r!.contains('secret'), isFalse);
    }
    final c = ConsentClient(
      baseUrl: Uri.parse('https://x.test'),
      httpPost: (u, h, b) async => throw Exception('boom'),
    );
    expect(await _submit(c), '网络不通，请稍后再试');
  });
}
