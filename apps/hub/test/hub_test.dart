import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lelexue_hub/auth.dart';
import 'package:lelexue_hub/main.dart';
import 'package:shared/core/user_id.dart';
import 'package:lelexue_hub/registry.dart';
import 'package:shared/core/subject_code.dart';

void main() {
  test('注册表顺序固定为英语、数学、语文、物理、化学', () {
    expect(
      subjectRegistry.map((m) => m.code).toList(),
      [
        SubjectCode.english,
        SubjectCode.math,
        SubjectCode.chinese,
        SubjectCode.physics,
        SubjectCode.chemistry,
      ],
    );
  });

  test('五个学科均已登记入口（entry 非 null）', () {
    for (final m in subjectRegistry) {
      expect(m.entry, isNotNull, reason: '${m.displayName} 未登记入口');
    }
  });

  test('findSubject 按 wireName 查找，未知返回 null', () {
    expect(findSubject('english')?.displayName, '英语');
    expect(findSubject('biology'), isNull);
  });

  testWidgets('入口页显示五张学科卡片', (tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 1200));
    await tester.pumpWidget(HubApp(auth: AuthController(_FakeAuthClient())));
    for (final name in ['英语', '数学', '语文', '物理', '化学']) {
      expect(find.text(name), findsOneWidget);
    }
  });

  testWidgets('未登录显示"登录"与"家长入口"', (tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 1200));
    await tester.pumpWidget(HubApp(auth: AuthController(_FakeAuthClient())));
    expect(find.text('未登录'), findsOneWidget);
    expect(find.byKey(const Key('login-student')), findsOneWidget);
    expect(find.byKey(const Key('login-parent')), findsOneWidget);
  });

  testWidgets('家长入口登录成功后状态条显示家长已登录，退出后恢复', (tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 1200));
    final client = _FakeAuthClient();
    await tester.pumpWidget(HubApp(auth: AuthController(client)));
    await tester.tap(find.byKey(const Key('login-parent')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('login-name')), ' Mama01 ');
    await tester.enterText(find.byKey(const Key('login-password')), 'pw-12345');
    await tester.tap(find.byKey(const Key('login-submit')));
    await tester.pumpAndSettle();
    expect(client.lastType, 'parent');
    expect(client.lastLoginName, 'Mama01');
    expect(find.text('家长已登录'), findsOneWidget);
    await tester.tap(find.byKey(const Key('logout')));
    await tester.pumpAndSettle();
    expect(client.loggedOutToken, 'tok-parent');
    expect(find.text('未登录'), findsOneWidget);
  });

  testWidgets('登录失败显示错误且保持未登录', (tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 1200));
    final client = _FakeAuthClient()..failWith = 'locked';
    await tester.pumpWidget(HubApp(auth: AuthController(client)));
    await tester.tap(find.byKey(const Key('login-student')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('login-name')), 'kid1');
    await tester.enterText(find.byKey(const Key('login-password')), 'x');
    await tester.tap(find.byKey(const Key('login-submit')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('login-error')), findsOneWidget);
    expect(find.textContaining('15 分钟'), findsOneWidget);
    expect(find.text('未登录'), findsOneWidget);
  });
}

class _FakeAuthClient implements AuthClient {
  String? failWith;
  String? lastType;
  String? lastLoginName;
  String? loggedOutToken;

  @override
  Future<AuthSession> login({
    required String type,
    required String loginName,
    required String password,
  }) async {
    if (failWith != null) throw AuthException(failWith!);
    lastType = type;
    lastLoginName = loginName;
    final parent = type == 'parent';
    return AuthSession(
      userId: UserId(parent ? 'p-1' : 's-1'),
      kind: parent ? AuthKind.parent : AuthKind.student,
      sessionToken: parent ? 'tok-parent' : 'tok-student',
    );
  }

  @override
  Future<void> logout(String sessionToken) async {
    loggedOutToken = sessionToken;
  }
}
