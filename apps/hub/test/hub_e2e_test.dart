import 'package:lelexue_english/data/user_scope.dart' show markEnglishUserScopedForTest;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lelexue_chinese/entry.dart' as chinese;
import 'package:lelexue_english/ui/english_session.dart';
import 'package:lelexue_hub/auth.dart';
import 'package:lelexue_hub/main.dart';
import 'package:lelexue_math/entry.dart' as math;
import 'package:shared/core/user_id.dart';

/// S-18-g：五科入口端到端——从 hub 首页登录，点学科卡片进入各科入口，
/// 校验入口收到登录会话的 UserId，再回到首页。
void main() {
  Finder privateEntry(String name) => find.byWidgetPredicate(
        (w) => w.runtimeType.toString() == name,
      );

  Future<void> loginStudent(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('login-student')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('login-name')), 'kid1');
    await tester.enterText(find.byKey(const Key('login-password')), 'pw');
    await tester.tap(find.byKey(const Key('login-submit')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('me-menu')), findsOneWidget);
  }

  Future<void> openAndBack(
    WidgetTester tester,
    String label,
    Finder entry,
    void Function() check,
  ) async {
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
    expect(entry, findsOneWidget, reason: '$label 入口应已构建');
    check();
    Navigator.of(tester.element(entry)).pop();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('me-menu')), findsOneWidget);
  }

  testWidgets('登录后依次进入五科入口，均收到同一 UserId 并能返回首页', (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(HubApp(auth: AuthController(_E2eAuthClient())));
    await loginStudent(tester);
    final uid = UserId('s-e2e');
    markEnglishUserScopedForTest('s-e2e'); // 入口按学生换本机英语数据，测试里直接视为已切换

    await openAndBack(tester, '英语', find.byType(EnglishSession), () {
      final s = tester.widget<EnglishSession>(find.byType(EnglishSession));
      expect(s.identity.userId, 's-e2e');
    });
    await openAndBack(tester, '数学', find.byType(math.MathEntry), () {
      final e = tester.widget<math.MathEntry>(find.byType(math.MathEntry));
      expect(e.userId, uid);
    });
    await openAndBack(tester, '语文', find.byType(chinese.ChineseEntry), () {
      final e = tester
          .widget<chinese.ChineseEntry>(find.byType(chinese.ChineseEntry));
      expect(e.userId, uid);
    });
    await openAndBack(tester, '物理', privateEntry('_PhysicsEntry'), () {
      expect((tester.widget(privateEntry('_PhysicsEntry')) as dynamic).userId,
          uid);
    });
    await openAndBack(tester, '化学', privateEntry('_ChemistryEntry'), () {
      expect((tester.widget(privateEntry('_ChemistryEntry')) as dynamic).userId,
          uid);
    });
  });

  testWidgets('退出登录后状态条恢复未登录', (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(HubApp(auth: AuthController(_E2eAuthClient())));
    await loginStudent(tester);
    await tester.tap(find.byKey(const Key('me-menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('logout')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('login-student')), findsOneWidget);
  });
}

class _E2eAuthClient implements AuthClient {
  @override
  Future<AuthSession> refresh(String sessionToken) async =>
      throw const AuthException('invalid_session');

  @override
  Future<AuthSession> login({
    required String type,
    required String loginName,
    required String password,
  }) async =>
      AuthSession(
        userId: UserId('s-e2e'),
        kind: AuthKind.student,
        sessionToken: 'tok',
      );

  @override
  Future<void> logout(String sessionToken) async {}
}
