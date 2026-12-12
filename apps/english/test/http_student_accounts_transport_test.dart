import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lelexue_english/domain/http_student_accounts_transport.dart';
import 'package:lelexue_english/domain/identity_service_config.dart';
import 'package:lelexue_english/domain/student_identity.dart';

void main() {
  final base = Uri.parse('https://id.example.com/');

  test('创建：路径与体，口令缺省时不带 password', () async {
    late http.Request seen;
    final t = httpCreateStudentTransport(
      baseUrl: base,
      client: MockClient((r) async {
        seen = r;
        return http.Response('{"userId":"u9"}', 201);
      }),
    );
    final r = await t('p1', 's1', 'abcd', null);
    expect(seen.url.path, '/api/identity/parents/p1/students');
    final b = jsonDecode(seen.body) as Map;
    expect(b['studentId'], 's1');
    expect(b['loginName'], 'abcd');
    expect(b.containsKey('password'), false);
    expect(r.status, 201);
    expect(r.userId, 'u9');
  });

  test('重置：路径、体与错误码解析', () async {
    late http.Request seen;
    final t = httpResetPasswordTransport(
      baseUrl: base,
      client: MockClient((r) async {
        seen = r;
        return http.Response('{"error":"forbidden"}', 403);
      }),
    );
    final r = await t('p 1', 's1', 'secret1');
    expect(seen.url.path, '/api/identity/parents/p%201/students/s1/password');
    expect((jsonDecode(seen.body) as Map)['password'], 'secret1');
    expect(r.status, 403);
    expect(r.error, 'forbidden');
  });

  test('非 JSON 响应只按状态码处理', () async {
    final t = httpResetPasswordTransport(
      baseUrl: base,
      client: MockClient((r) async => http.Response('oops', 502)),
    );
    final r = await t('p', 's', 'secret1');
    expect(r.status, 502);
    expect(r.error, isNull);
  });

  test('学生登录控制器：type=student，受开关控制', () async {
    late http.Request seen;
    final c = createStudentLoginController(
      baseUrl: 'https://id.example.com',
      enabled: true,
      client: MockClient((r) async {
        seen = r;
        return http.Response('{"userId":"u2","kind":"STUDENT"}', 200);
      }),
    )!;
    final o = await c.login('Abcd', 'secret1');
    expect(o.ok, true);
    expect((jsonDecode(seen.body) as Map)['type'], 'student');
    expect(c.userId, 'u2');
    expect(createStudentLoginController(baseUrl: ''), isNull);
  });

  test('管理服务工厂：未配置返回 null', () {
    expect(
      createStudentAdminService(parent: HubStudentIdentity('p'), baseUrl: ''),
      isNull,
    );
  });
}
