import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lelexue_english/domain/guardian_consent.dart';
import 'package:lelexue_english/domain/http_guardian_consent_transport.dart';

LoadConsentTransport loadFor(String json, [int code = 200]) =>
    httpLoadConsentTransport(
      baseUrl: Uri.parse('https://id.example.com/'),
      client: MockClient((r) async => http.Response(json, code)),
    );

void main() {
  test('提交：路径、体与口令二次确认', () async {
    late http.Request seen;
    final t = httpSubmitConsentTransport(
      baseUrl: Uri.parse('https://id.example.com/'),
      password: () async => 'pw',
      client: MockClient((r) async {
        seen = r;
        return http.Response('{}', 201);
      }),
    );
    expect(await t('p 1', 's1', 'v1'), 201);
    expect(seen.method, 'POST');
    expect(seen.url.path, '/api/identity/parents/p%201/students/s1/consent');
    final b = jsonDecode(seen.body) as Map;
    expect(b['purpose'], 'guardian-consent:v1');
    expect(b['granted'], true);
    expect(b['password'], 'pw');
  });

  test('读取：取最近一条同意记录的版本', () async {
    final t = loadFor(
      '{"records":[{"purpose":"other","granted":true},'
      '{"purpose":"guardian-consent:v2","granted":true},'
      '{"purpose":"guardian-consent:v1","granted":true}]}',
    );
    expect(await t('p', 's'), 'v2');
  });

  test('读取：最近一条为撤回则无效', () async {
    final t = loadFor(
      '{"records":[{"purpose":"guardian-consent:v1","granted":false},'
      '{"purpose":"guardian-consent:v1","granted":true}]}',
    );
    expect(await t('p', 's'), isNull);
  });

  test('读取：无记录为 null，非 200 抛错', () async {
    expect(await loadFor('{"records":[]}')('p', 's'), isNull);
    expect(() => loadFor('{}', 403)('p', 's'), throwsStateError);
  });
}
