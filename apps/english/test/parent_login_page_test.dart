import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lelexue_english/domain/parent_login.dart';
import 'package:lelexue_english/ui/parent_login_page.dart';

Future<void> _enter(WidgetTester t, String n, String p) async {
  await t.enterText(find.byKey(const Key('parentLoginName')), n);
  await t.enterText(find.byKey(const Key('parentLoginPassword')), p);
  await t.tap(find.byKey(const Key('parentLoginSubmit')));
  await t.pumpAndSettle();
}

void main() {
  testWidgets('登录成功回调 userId', (t) async {
    LoginSuccess? got;
    final c = ParentLoginController(
      (n, p) async =>
          const LoginResponse(status: 200, userId: 'u1', kind: 'PARENT'),
    );
    await t.pumpWidget(
      MaterialApp(
        home: ParentLoginPage(controller: c, onSuccess: (s) => got = s),
      ),
    );
    await _enter(t, 'parent01', 'pass1234');
    expect(got?.userId, 'u1');
    expect(find.byKey(const Key('parentLoginError')), findsNothing);
  });

  testWidgets('账号不存在与口令错误提示相同', (t) async {
    final c = ParentLoginController(
      (n, p) async =>
          const LoginResponse(status: 401, error: 'invalid_credentials'),
    );
    await t.pumpWidget(MaterialApp(home: ParentLoginPage(controller: c)));
    await _enter(t, 'parent01', 'pass1234');
    expect(find.text('账号或口令不正确'), findsOneWidget);
    await _enter(t, 'x', 'y');
    expect(find.text('账号或口令不正确'), findsOneWidget);
  });

  testWidgets('要求改口令：先改口令再回调成功', (t) async {
    LoginSuccess? got;
    final c = ParentLoginController(
      (n, p) async => const LoginResponse(
        status: 200,
        userId: 'u1',
        kind: 'PARENT',
        sessionToken: 'tok',
        mustChangePassword: true,
      ),
      changePasswordTransport: (u, o, n, k) async =>
          const ChangePasswordResponse(200),
    );
    await t.pumpWidget(
      MaterialApp(
        home: ParentLoginPage(controller: c, onSuccess: (s) => got = s),
      ),
    );
    await _enter(t, 'parent01', 'pass1234');
    expect(got, isNull);
    await t.enterText(find.byKey(const Key('parentNewPassword')), 'short');
    await t.tap(find.byKey(const Key('parentChangeSubmit')));
    await t.pumpAndSettle();
    expect(find.text('新口令需 8–32 位，且不能与账号相同'), findsOneWidget);
    expect(got, isNull);
    await t.enterText(
      find.byKey(const Key('parentNewPassword')),
      'newpass5678',
    );
    await t.tap(find.byKey(const Key('parentChangeSubmit')));
    await t.pumpAndSettle();
    expect(got?.userId, 'u1');
  });

  testWidgets('网络异常提示', (t) async {
    final c = ParentLoginController((n, p) async => throw Exception('x'));
    await t.pumpWidget(MaterialApp(home: ParentLoginPage(controller: c)));
    await _enter(t, 'parent01', 'pass1234');
    expect(find.text(loginErrorText(LoginError.network)), findsOneWidget);
  });
}
