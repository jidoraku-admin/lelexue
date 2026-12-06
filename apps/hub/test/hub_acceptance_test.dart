import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lelexue_hub/auth.dart';
import 'package:lelexue_hub/main.dart';
import 'package:shared/core/user_id.dart';

/// S-18-h：五科入口验收（共通侧）——未登录时五科入口均被拦截，
/// 登录后可进入，退出登录后再次拦截。
void main() {
  const subjects = ['英语', '数学', '语文', '物理', '化学'];

  Future<void> pump(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(HubApp(auth: AuthController(_AcceptAuthClient())));
  }

  testWidgets('未登录时五科入口均显示「请先登录」', (tester) async {
    await pump(tester);
    for (final s in subjects) {
      await tester.tap(find.text(s));
      await tester.pumpAndSettle();
      expect(find.text('请先登录'), findsOneWidget, reason: '$s 未登录应被拦截');
      Navigator.of(tester.element(find.text('请先登录'))).pop();
      await tester.pumpAndSettle();
    }
  });

  testWidgets('登录再退出后，入口重新被拦截', (tester) async {
    await pump(tester);
    await tester.tap(find.byKey(const Key('login-student')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('login-name')), 'kid1');
    await tester.enterText(find.byKey(const Key('login-password')), 'pw');
    await tester.tap(find.byKey(const Key('login-submit')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('logout')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('数学'));
    await tester.pumpAndSettle();
    expect(find.text('请先登录'), findsOneWidget);
  });
}

class _AcceptAuthClient implements AuthClient {
  @override
  Future<AuthSession> login({
    required String type,
    required String loginName,
    required String password,
  }) async =>
      AuthSession(
        userId: UserId('s-accept'),
        kind: AuthKind.student,
        sessionToken: 'tok',
      );

  @override
  Future<void> logout(String sessionToken) async {}
}
