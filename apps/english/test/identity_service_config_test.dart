import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lelexue_english/domain/identity_service_config.dart';

void main() {
  test('地址解析：空、无主机、非 http 协议均为 null', () {
    expect(parseIdentityBaseUrl(''), isNull);
    expect(parseIdentityBaseUrl('  '), isNull);
    expect(parseIdentityBaseUrl('example.com'), isNull);
    expect(parseIdentityBaseUrl('ftp://example.com'), isNull);
    expect(
      parseIdentityBaseUrl('https://id.example.com/')?.host,
      'id.example.com',
    );
  });

  test('未配置时不创建控制器', () {
    expect(createParentLoginController(baseUrl: ''), isNull);
  });

  test('已配置时登录走 /api/identity/login', () async {
    Uri? seen;
    final client = MockClient((req) async {
      seen = req.url;
      return http.Response(
        jsonEncode({'userId': 'u1', 'kind': 'PARENT'}),
        200,
        headers: {'content-type': 'application/json'},
      );
    });
    final c = createParentLoginController(
      baseUrl: 'https://id.example.com',
      client: client,
    )!;
    await c.login('parent01', 'password123');
    expect(c.userId, 'u1');
    expect(seen.toString(), 'https://id.example.com/api/identity/login');
  });
}
