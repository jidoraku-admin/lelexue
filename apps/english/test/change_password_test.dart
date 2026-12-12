import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lelexue_english/domain/http_change_password_transport.dart';
import 'package:lelexue_english/domain/parent_login.dart';

Future<ParentLoginController> signedIn(
  ChangePasswordResponse reply, {
  List<List<String>>? calls,
}) async {
  final c = ParentLoginController(
    (n, p) async => const LoginResponse(
      status: 200,
      userId: 'u1',
      kind: 'PARENT',
      sessionToken: 'tok',
      mustChangePassword: true,
    ),
    changePasswordTransport: (u, o, n, k) async {
      calls?.add([u, o, n, k]);
      return reply;
    },
  );
  await c.login('parent01', 'password1');
  return c;
}

void main() {
  test('改口令成功清除 mustChangePassword 并保留当前会话', () async {
    final calls = <List<String>>[];
    final c = await signedIn(const ChangePasswordResponse(200), calls: calls);
    expect(c.mustChangePassword, isTrue);
    expect(
      await c.changePassword('parent01', 'password1', 'newpass123'),
      isNull,
    );
    expect(c.mustChangePassword, isFalse);
    expect(calls.single, ['u1', 'password1', 'newpass123', 'tok']);
  });

  test('新口令不合规不发请求；旧口令错与锁定映射错误码', () async {
    final calls = <List<String>>[];
    var c = await signedIn(
      const ChangePasswordResponse(401, 'invalid_credentials'),
      calls: calls,
    );
    expect(
      await c.changePassword('parent01', 'password1', 'short'),
      ChangePasswordError.invalidNewPassword,
    );
    expect(calls, isEmpty);
    expect(
      await c.changePassword('parent01', 'bad', 'newpass123'),
      ChangePasswordError.invalidCredentials,
    );
    expect(c.mustChangePassword, isTrue);
    c = await signedIn(const ChangePasswordResponse(423, 'locked'));
    expect(
      await c.changePassword('parent01', 'x', 'newpass123'),
      ChangePasswordError.locked,
    );
  });

  test('未登录与网络失败', () async {
    final c = ParentLoginController((n, p) async => throw Exception());
    expect(
      await c.changePassword('parent01', 'a', 'newpass123'),
      ChangePasswordError.notSignedIn,
    );
    final d = ParentLoginController(
      (n, p) async => const LoginResponse(
        status: 200,
        userId: 'u1',
        kind: 'PARENT',
        sessionToken: 't',
      ),
      changePasswordTransport: (u, o, n, k) async => throw Exception(),
    );
    await d.login('parent01', 'password1');
    expect(
      await d.changePassword('parent01', 'password1', 'newpass123'),
      ChangePasswordError.network,
    );
  });

  test(
    'HTTP：POST /accounts/{userId}/password 体含新旧口令与 keepSessionToken',
    () async {
      late http.Request seen;
      final t = httpChangePasswordTransport(
        baseUrl: Uri.parse('https://api.example.test/'),
        client: MockClient((r) async {
          seen = r;
          return http.Response('{"error":"locked"}', 423);
        }),
      );
      final r = await t('u1', 'old12345', 'new12345', 'tok');
      expect(
        seen.url.toString(),
        'https://api.example.test/api/identity/accounts/u1/password',
      );
      expect(jsonDecode(seen.body), {
        'oldPassword': 'old12345',
        'newPassword': 'new12345',
        'keepSessionToken': 'tok',
      });
      expect(r.status, 423);
      expect(r.error, 'locked');
    },
  );
}
