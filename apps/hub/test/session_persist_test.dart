import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_hub/auth.dart';
import 'package:lelexue_hub/login_widgets.dart';
import 'package:lelexue_hub/session_store.dart';
import 'package:shared/core/user_id.dart';

class _C implements AuthClient {
  int refreshes = 0;
  bool refreshFails = false;
  String failCode = 'invalid_session';
  String? loggedOut;
  AuthSession _s(String t) => AuthSession(
        userId: UserId('u1'),
        kind: AuthKind.student,
        sessionToken: t,
        expiresAt: '2999-01-01T00:00:00Z',
      );
  @override
  Future<AuthSession> login({
    required String type,
    required String loginName,
    required String password,
  }) async =>
      _s('t1');
  @override
  Future<AuthSession> refresh(String t) async {
    refreshes++;
    if (refreshFails) throw AuthException(failCode);
    return _s('t2');
  }

  @override
  Future<void> logout(String t) async => loggedOut = t;
}

void main() {
  test('登录后保存，刷新后恢复并换新令牌', () async {
    final store = MemorySessionStore();
    final c = _C();
    await AuthController(c, store: store)
        .login(type: 'student', loginName: 'a', password: 'b');
    expect((await store.load())!.sessionToken, 't1');
    final a2 = AuthController(c, store: store);
    await a2.restore();
    expect(a2.isLoggedIn, isTrue);
    expect(a2.session!.sessionToken, 't2');
    expect((await store.load())!.sessionToken, 't2');
  });

  test('刷新失败回到未登录并清除', () async {
    final store = MemorySessionStore()
      ..value = const StoredSession(sessionToken: 'x');
    final a = AuthController(_C()..refreshFails = true, store: store);
    await a.restore();
    expect(a.isLoggedIn, isFalse);
    expect(await store.load(), isNull);
  });

  test('刷新遇网络错误或服务暂时不可用：保留令牌，下次启动再试', () async {
    final store = MemorySessionStore()
      ..value = const StoredSession(
          sessionToken: 'good', expiresAt: '2999-01-01T00:00:00Z', userId: 'u1');
    final c = _C()
      ..refreshFails = true
      ..failCode = 'network';
    final a = AuthController(c, store: store);
    await a.restore();
    expect(a.isLoggedIn, isFalse);
    expect((await store.load())!.sessionToken, 'good');
    // 服务恢复后下一次启动即可恢复登录
    c.refreshFails = false;
    final a2 = AuthController(c, store: store);
    await a2.restore();
    expect(a2.isLoggedIn, isTrue);
  });

  test('已过期不请求刷新，直接清除', () async {
    final store = MemorySessionStore()
      ..value = const StoredSession(
          sessionToken: 'x', expiresAt: '2000-01-01T00:00:00Z');
    final c = _C();
    final a = AuthController(c, store: store);
    await a.restore();
    expect(c.refreshes, 0);
    expect(a.isLoggedIn, isFalse);
    expect(await store.load(), isNull);
  });

  test('退出登录清除令牌', () async {
    final store = MemorySessionStore();
    final c = _C();
    final a = AuthController(c, store: store);
    await a.login(type: 'student', loginName: 'a', password: 'b');
    await a.logout();
    expect(await store.load(), isNull);
    expect(c.loggedOut, 't1');
  });

  testWidgets('压栈的登录页登录成功后回到来源页', (tester) async {
    final a = AuthController(_C());
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (ctx) => Scaffold(
          body: TextButton(
            key: const Key('open'),
            onPressed: () => Navigator.of(ctx).push(MaterialPageRoute<void>(
              builder: (_) => SubjectLoginPage(
                  auth: a, subjectName: '乐乐学', closeOnSuccess: true),
            )),
            child: const Text('go'),
          ),
        ),
      ),
    ));
    await tester.tap(find.byKey(const Key('open')));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.descendant(
            of: find.byKey(const Key('login-name')),
            matching: find.byType(TextField)),
        'a');
    await tester.enterText(
        find.descendant(
            of: find.byKey(const Key('login-password')),
            matching: find.byType(TextField)),
        'b');
    await tester.tap(find.byKey(const Key('login-submit')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('open')), findsOneWidget);
    expect(find.byType(SubjectLoginPage), findsNothing);
  });
}
