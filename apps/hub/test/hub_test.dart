import 'dart:convert';

import 'package:lelexue_english/data/user_scope.dart' show markEnglishUserScopedForTest;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lelexue_hub/auth.dart';
import 'package:lelexue_chinese/entry.dart' as chinese;
import 'package:lelexue_english/ui/english_session.dart';
import 'package:lelexue_math/entry.dart' as math;
import 'package:lelexue_hub/main.dart';
import 'package:shared/core/user_id.dart';
import 'package:lelexue_hub/registry.dart';
import 'package:shared/core/stage.dart';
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

  test('五个学科均已登记带学段的入口（S-19-c：stagedEntry 非 null）', () {
    for (final m in subjectRegistry) {
      expect(m.hasEntry, isTrue, reason: '${m.displayName} 未登记入口');
      expect(m.stagedEntry, isNotNull, reason: '${m.displayName} 未接收 stage');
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

  group('SubjectModule.build 学段参数（S-19-a）', () {
    final uid = UserId('u1');
    test('只有旧入口时忽略 stage', () {
      var called = false;
      final m = SubjectModule(
        code: SubjectCode.math,
        displayName: '数学',
        entry: ({required userId, required subject, required onExit}) {
          called = true;
          return const SizedBox();
        },
      );
      expect(m.build(userId: uid, onExit: () {}, stage: Stage.junior), isNotNull);
      expect(called, isTrue);
    });

    test('有 stagedEntry 时优先并传入 stage', () {
      Stage? got = Stage.senior;
      final m = SubjectModule(
        code: SubjectCode.english,
        displayName: '英语',
        entry: ({required userId, required subject, required onExit}) =>
            throw StateError('不应调用旧入口'),
        stagedEntry: ({
          required userId,
          required subject,
          required onExit,
          stage,
          sessionToken,
          renewToken,
        }) {
          got = stage;
          return const SizedBox();
        },
      );
      m.build(userId: uid, onExit: () {}, stage: Stage.primary);
      expect(got, Stage.primary);
      m.build(userId: uid, onExit: () {});
      expect(got, isNull);
    });

    test('S-19-b：英语、数学、语文、物理真实入口带任一 stage 或 null 均可构建', () {
      for (final code in [
        SubjectCode.english,
        SubjectCode.math,
        SubjectCode.chinese,
        SubjectCode.physics,
      ]) {
        final m = findSubject(code.wireName)!;
        for (final s in <Stage?>[null, ...Stage.values]) {
          expect(
            m.build(userId: uid, onExit: () {}, stage: s),
            isNotNull,
            reason: '${m.displayName} stage=$s 构建失败',
          );
        }
      }
    });

    test('无入口返回 null', () {
      const m = SubjectModule(code: SubjectCode.physics, displayName: '物理');
      expect(m.hasEntry, isFalse);
      expect(m.build(userId: uid, onExit: () {}), isNull);
    });
  });

  group('S-18-c：英语入口接收 UserId', () {
    testWidgets('学生登录后进入英语入口页，会话身份为登录会话的 UserId', (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1200));
      final auth = AuthController(_FakeAuthClient());
      await auth.login(type: 'student', loginName: 'kid1', password: 'pw');
      markEnglishUserScopedForTest('s-1'); // 入口按学生换本机英语数据，测试里直接视为已切换
      await tester.pumpWidget(
        MaterialApp(
          home: SubjectEntryPage(module: findSubject('english')!, auth: auth),
        ),
      );
      await tester.pumpAndSettle();
      final session =
          tester.widget<EnglishSession>(find.byType(EnglishSession));
      expect(session.identity.userId, 's-1');
    });
  });

  group('S-18-d：数学入口接收 UserId', () {
    test('注册表构建的数学入口携带 hub 传入的 UserId', () {
      final page = findSubject('math')!.build(
        userId: UserId('s-math-1'),
        onExit: () {},
      );
      // MA-49-a：数学入口外包一层目录加载门，userId 在门内的 MathEntry 上。
      expect(page, isA<math.MathCatalogGate>());
      final child = (page! as math.MathCatalogGate).child;
      expect(child, isA<math.MathEntry>());
      expect((child as math.MathEntry).userId, UserId('s-math-1'));
    });

    testWidgets('学生登录后进入数学入口页，入口收到登录会话的 UserId', (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1200));
      final auth = AuthController(_FakeAuthClient());
      await auth.login(type: 'student', loginName: 'kid1', password: 'pw');
      await tester.pumpWidget(
        MaterialApp(
          home: SubjectEntryPage(module: findSubject('math')!, auth: auth),
        ),
      );
      await tester.pumpAndSettle();
      final entry = tester.widget<math.MathEntry>(find.byType(math.MathEntry));
      expect(entry.userId, UserId('s-1'));
    });
  });

  group('S-18-f：化学入口接收 UserId', () {
    // 化学入口组件为私有类，只能按运行时类型名与动态字段访问。
    test('注册表构建的化学入口携带 hub 传入的 UserId', () {
      final page = findSubject('chemistry')!.build(
        userId: UserId('s-chem-1'),
        onExit: () {},
      );
      expect(page, isNotNull);
      expect(page.runtimeType.toString(), '_ChemistryEntry');
      expect((page! as dynamic).userId, UserId('s-chem-1'));
    });

    testWidgets('学生登录后进入化学入口页，入口收到登录会话的 UserId', (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1200));
      final auth = AuthController(_FakeAuthClient());
      await auth.login(type: 'student', loginName: 'kid1', password: 'pw');
      await tester.pumpWidget(
        MaterialApp(
          home: SubjectEntryPage(module: findSubject('chemistry')!, auth: auth),
        ),
      );
      await tester.pumpAndSettle();
      final finder = find.byWidgetPredicate(
        (w) => w.runtimeType.toString() == '_ChemistryEntry',
      );
      expect(finder, findsOneWidget);
      expect((tester.widget(finder) as dynamic).userId, UserId('s-1'));
    });
  });

  group('S-18-e：物理入口接收 UserId', () {
    // 物理入口组件为私有类，只能按运行时类型名与动态字段访问。
    // 物理入口外层包了 withPhysicsAssets（DefaultAssetBundle），故挂到树上再按类型名查找。
    testWidgets('注册表构建的物理入口携带 hub 传入的 UserId', (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1200));
      final page = findSubject('physics')!.build(
        userId: UserId('s-phy-1'),
        onExit: () {},
      );
      expect(page, isNotNull);
      await tester.pumpWidget(MaterialApp(home: page!));
      final finder = find.byWidgetPredicate(
        (w) => w.runtimeType.toString() == '_PhysicsEntry',
      );
      expect(finder, findsOneWidget);
      expect((tester.widget(finder) as dynamic).userId, UserId('s-phy-1'));
    });

    testWidgets('学生登录后进入物理入口页，入口收到登录会话的 UserId', (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1200));
      final auth = AuthController(_FakeAuthClient());
      await auth.login(type: 'student', loginName: 'kid1', password: 'pw');
      await tester.pumpWidget(
        MaterialApp(
          home: SubjectEntryPage(
            module: findSubject('physics')!,
            auth: auth,
            // 物理入口自带持续动画且 asset 读取依赖真实 IO；这里只验证 UserId 传递，
            // 版本导航另见 edition_pages_test.dart。
            catalogLoader: (_) async => null,
          ),
        ),
      );
      await tester.pump();
      await tester.pump();
      final finder = find.byWidgetPredicate(
        (w) => w.runtimeType.toString() == '_PhysicsEntry',
      );
      expect(finder, findsOneWidget);
      expect((tester.widget(finder) as dynamic).userId, UserId('s-1'));
    });
  });

  group('S-19-c：登录会话 stage 传入学科入口', () {
    Future<AuthSession> loginWith(Map<String, Object?> extra) {
      final client = HttpAuthClient(
        baseUrl: '/api/identity',
        client: MockClient((req) async => http.Response(
              jsonEncode({
                'userId': 's-1',
                'kind': 'STUDENT',
                'sessionToken': 't',
                'expiresAt': '2026-12-06T00:00:00Z',
                ...extra,
              }),
              200,
              headers: {'content-type': 'application/json'},
            )),
      );
      return client.login(type: 'student', loginName: 'kid1', password: 'pw');
    }

    test('login 响应的 stage 解析为 Stage；缺失、null、未知值为 null', () async {
      expect((await loginWith({'stage': 'junior'})).stage, Stage.junior);
      expect((await loginWith({})).stage, isNull);
      expect((await loginWith({'stage': null})).stage, isNull);
      expect((await loginWith({'stage': 'college'})).stage, isNull);
    });

    testWidgets('入口页把会话 stage 交给 stagedEntry', (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1200));
      final auth = AuthController(_FakeAuthClient()..stage = Stage.senior);
      await auth.login(type: 'student', loginName: 'kid1', password: 'pw');
      Stage? got;
      final module = SubjectModule(
        code: SubjectCode.english,
        displayName: '英语',
        stagedEntry: ({
          required userId,
          required subject,
          required onExit,
          stage,
          sessionToken,
          renewToken,
        }) {
          got = stage;
          return const Scaffold(body: Text('staged'));
        },
      );
      await tester.pumpWidget(
        MaterialApp(home: SubjectEntryPage(module: module, auth: auth)),
      );
      await tester.pumpAndSettle();
      expect(got, Stage.senior);
      expect(find.text('staged'), findsOneWidget);
    });

    testWidgets('S-49-b：入口收到取令牌函数，登录后取当前令牌，登出后为 null', (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1200));
      final auth = AuthController(_FakeAuthClient());
      await auth.login(type: 'student', loginName: 'kid1', password: 'pw');
      String? Function()? got;
      final module = SubjectModule(
        code: SubjectCode.english,
        displayName: '英语',
        stagedEntry: ({
          required userId,
          required subject,
          required onExit,
          stage,
          sessionToken,
          renewToken,
        }) {
          got = sessionToken;
          return const Scaffold(body: Text('staged'));
        },
      );
      await tester.pumpWidget(
        MaterialApp(home: SubjectEntryPage(module: module, auth: auth)),
      );
      await tester.pumpAndSettle();
      expect(got, isNotNull);
      expect(got!(), 'tok-student');
      await auth.logout();
      expect(got!(), isNull, reason: '登出后不再带旧令牌');
    });

    test('S-49-b：五科真实入口都能接收令牌函数并构建', () {
      for (final m in subjectRegistry) {
        final page = m.build(
          userId: UserId('s-1'),
          onExit: () {},
          sessionToken: () => 'tok',
        );
        expect(page, isNotNull, reason: '${m.displayName} 入口构建失败');
      }
    });
  });

  group('S-18-b：语文入口接收 UserId（hub 侧）', () {
    test('注册表构建的语文入口为 ChineseEntry', () {
      final page = findSubject('chinese')!.build(
        userId: UserId('s-cn-1'),
        onExit: () {},
      );
      expect(page, isA<chinese.ChineseEntry>());
    });

    testWidgets('学生登录后进入语文入口页，hub 以登录会话的 UserId 构建入口', (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1200));
      final auth = AuthController(_FakeAuthClient());
      await auth.login(type: 'student', loginName: 'kid1', password: 'pw');
      expect(auth.userId, UserId('s-1'));
      await tester.pumpWidget(
        MaterialApp(
          home: SubjectEntryPage(module: findSubject('chinese')!, auth: auth),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(chinese.ChineseEntry), findsOneWidget);
      // ChineseEntry 尚未保存 userId（语文 CH-17 待补），补上后在此断言字段值。
    });
  });

  testWidgets('未登录显示"登录"与"家长入口"', (tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 1200));
    await tester.pumpWidget(HubApp(auth: AuthController(_FakeAuthClient())));
    expect(find.byKey(const Key('login-student')), findsOneWidget);
    // 家长入口移入「我」（视觉 v2 §5.1-5）：首页不直接出现，点「我」后出现。
    expect(find.byKey(const Key('login-parent')), findsNothing);
    await tester.tap(find.byKey(const Key('me-entry')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('login-parent')), findsOneWidget);
  });

  testWidgets('家长入口登录成功后状态条显示家长已登录，退出后恢复', (tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 1200));
    final client = _FakeAuthClient();
    await tester.pumpWidget(HubApp(auth: AuthController(client)));
    await tester.tap(find.byKey(const Key('me-entry')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('login-parent')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('login-name')), ' Mama01 ');
    await tester.enterText(find.byKey(const Key('login-password')), 'pw-12345');
    await tester.tap(find.byKey(const Key('login-submit')));
    await tester.pumpAndSettle();
    expect(client.lastType, 'parent');
    expect(client.lastLoginName, 'Mama01');
    await tester.tap(find.byKey(const Key('me-menu')));
    await tester.pumpAndSettle();
    expect(find.text('家长已登录'), findsOneWidget);
    await tester.tap(find.byKey(const Key('logout')));
    await tester.pumpAndSettle();
    expect(client.loggedOutToken, 'tok-parent');
    expect(find.byKey(const Key('login-student')), findsOneWidget);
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
    expect(find.byKey(const Key('login-student')), findsOneWidget);
  });
}

class _FakeAuthClient implements AuthClient {
  @override
  Future<AuthSession> refresh(String sessionToken) async =>
      throw const AuthException('invalid_session');

  String? failWith;
  Stage? stage;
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
      stage: parent ? null : stage,
    );
  }

  @override
  Future<void> logout(String sessionToken) async {
    loggedOutToken = sessionToken;
  }
}
