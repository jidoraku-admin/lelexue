import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared/widgets/lx_ui.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lelexue_hub/auth.dart';
import 'package:lelexue_hub/login_widgets.dart';
import 'package:material_ui/material_ui.dart';

class _PendingClient implements AuthClient {
  @override
  Future<AuthSession> refresh(String sessionToken) async =>
      throw const AuthException('invalid_session');

  _PendingClient(this.completer);
  final Completer<AuthSession> completer;
  @override
  Future<AuthSession> login({
    required String type,
    required String loginName,
    required String password,
  }) => completer.future;
  @override
  Future<void> logout(String sessionToken) async {}
}

void main() {
  test('S-57-a：请求无回应时超时并抛 network', () async {
    final client = HttpAuthClient(
      baseUrl: '/api/identity',
      timeout: const Duration(milliseconds: 50),
      client: MockClient((_) => Completer<http.Response>().future),
    );
    await expectLater(
      client.login(type: 'student', loginName: 'a', password: 'b'),
      throwsA(isA<AuthException>().having((e) => e.code, 'code', 'network')),
    );
  });

  test('S-57-a：200 但响应体异常时按 network 处理', () async {
    final client = HttpAuthClient(
      baseUrl: '/api/identity',
      client: MockClient((_) async => http.Response('oops', 200)),
    );
    await expectLater(
      client.login(type: 'student', loginName: 'a', password: 'b'),
      throwsA(isA<AuthException>().having((e) => e.code, 'code', 'network')),
    );
  });

  testWidgets('S-57-a：等待显示登录中，非 AuthException 异常也恢复按钮并提示', (tester) async {
    final c = Completer<AuthSession>();
    final auth = AuthController(_PendingClient(c));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LoginForm(auth: auth, type: 'student'),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('login-submit')));
    await tester.pump();
    expect(find.text('登录中'), findsOneWidget);
    c.completeError(StateError('boom'));
    await tester.pumpAndSettle();
    expect(find.text('登录中'), findsNothing);
    expect(find.byKey(const Key('login-error')), findsOneWidget);
    expect(find.text('网络不通，请稍后再试'), findsOneWidget);
    final btn = tester.widget<LxButton>(
      find.byKey(const Key('login-submit')),
    );
    expect(btn.onPressed, isNotNull);
  });
}
