import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lelexue_hub/auth.dart';
import 'package:lelexue_hub/login_widgets.dart';
import 'package:lelexue_hub/main.dart';
import 'package:lelexue_math/entry.dart' as math;
import 'package:shared/core/user_id.dart';

/// S-18-h：五科入口验收（共通侧）——未登录时五科入口均被拦截，
/// 登录后可进入，退出登录后再次拦截。未登录进入学科直接显示登录页，登录后回到原学科。
void main() {
  const subjects = ['英语', '数学', '语文', '物理', '化学'];

  Future<void> pump(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(HubApp(auth: AuthController(_AcceptAuthClient())));
  }

  testWidgets('未登录时五科入口均直接显示登录页（不停在「请先登录」）', (tester) async {
    await pump(tester);
    for (final s in subjects) {
      await tester.tap(find.text(s));
      await tester.pumpAndSettle();
      expect(find.byType(SubjectLoginPage), findsOneWidget,
          reason: '$s 未登录应直接显示登录页');
      expect(find.text('登录后进入$s'), findsOneWidget);
      expect(find.byKey(const Key('login-name')), findsOneWidget);
      expect(find.text('请先登录'), findsNothing);
      Navigator.of(tester.element(find.byType(SubjectLoginPage))).pop();
      await tester.pumpAndSettle();
    }
  });

  testWidgets('在学科登录页登录后回到原学科，首页状态条同步为已登录', (tester) async {
    await pump(tester);
    await tester.tap(find.text('数学'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('login-name')), 'kid1');
    await tester.enterText(find.byKey(const Key('login-password')), 'pw');
    await tester.tap(find.byKey(const Key('login-submit')));
    await tester.pumpAndSettle();
    expect(find.byType(SubjectLoginPage), findsNothing);
    expect(find.byType(math.MathEntry), findsOneWidget,
        reason: '登录后应原地进入数学');
    Navigator.of(tester.element(find.byType(math.MathEntry))).pop();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('me-menu')), findsOneWidget);
  });

  testWidgets('学科登录页登录失败显示错误并留在登录页', (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(HubApp(
        auth: AuthController(_AcceptAuthClient()..failWith = 'invalid_credentials')));
    await tester.tap(find.text('语文'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('login-name')), 'kid1');
    await tester.enterText(find.byKey(const Key('login-password')), 'x');
    await tester.tap(find.byKey(const Key('login-submit')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('login-error')), findsOneWidget);
    expect(find.byType(SubjectLoginPage), findsOneWidget);
  });

  testWidgets('学科登录页可切换到家长登录', (tester) async {
    await pump(tester);
    await tester.tap(find.text('英语'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('subject-login-switch')));
    await tester.pumpAndSettle();
    expect(find.text('家长登录'), findsOneWidget);
  });

  testWidgets('登录再退出后，入口重新被拦截', (tester) async {
    await pump(tester);
    await tester.tap(find.byKey(const Key('login-student')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('login-name')), 'kid1');
    await tester.enterText(find.byKey(const Key('login-password')), 'pw');
    await tester.tap(find.byKey(const Key('login-submit')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('me-menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('logout')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('数学'));
    await tester.pumpAndSettle();
    expect(find.byType(SubjectLoginPage), findsOneWidget);
  });
}

class _AcceptAuthClient implements AuthClient {
  @override
  Future<AuthSession> refresh(String sessionToken) async =>
      throw const AuthException('invalid_session');

  String? failWith;

  @override
  Future<AuthSession> login({
    required String type,
    required String loginName,
    required String password,
  }) async {
    final f = failWith;
    if (f != null) throw AuthException(f);
    return AuthSession(
      userId: UserId('s-accept'),
      kind: AuthKind.student,
      sessionToken: 'tok',
    );
  }

  @override
  Future<void> logout(String sessionToken) async {}
}
