import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_hub/auth.dart';
import 'package:lelexue_hub/edition_nav.dart';
import 'package:lelexue_hub/main.dart';
import 'package:lelexue_hub/registry.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/subject_code.dart';
import 'package:shared/core/user_id.dart';
import 'package:shared/widgets/mascot.dart';

// 测试用的最小假数据（注释说明：不是课本内容）：两个版本，A 版有两个年级，B 版只有一册。
const _multi = {
  'defaultEdition': 'aaa',
  'defaultVolume': 'g3a',
  'editions': [
    {
      'code': 'aaa',
      'name': '甲版',
      'grades': [
        {
          'grade': 3,
          'name': '三年级',
          'volumes': [
            {'code': 'g3a', 'name': '上册', 'status': 'published'},
            {'code': 'g3b', 'name': '下册', 'status': 'published'},
          ],
        },
        {
          'grade': 4,
          'name': '四年级',
          'volumes': [
            {'code': 'g4a', 'name': '上册', 'status': 'published'},
          ],
        },
      ],
    },
    {
      'code': 'bbb',
      'name': '乙版',
      'grades': [
        {
          'grade': 3,
          'name': '三年级',
          'volumes': [
            {'code': 'g3a', 'name': '上册', 'status': 'published'},
          ],
        },
      ],
    },
  ],
};

const _single = {
  'defaultEdition': 'aaa',
  'defaultVolume': 'g3a',
  'editions': [
    {
      'code': 'aaa',
      'name': '甲版',
      'grades': [
        {
          'grade': 3,
          'name': '三年级',
          'volumes': [
            {'code': 'g3a', 'name': '上册', 'status': 'published'},
          ],
        },
      ],
    },
  ],
};

class _Fake implements AuthClient {
  @override
  Future<AuthSession> refresh(String sessionToken) async =>
      throw const AuthException('invalid_session');

  @override
  Future<AuthSession> login({
    required String type,
    required String loginName,
    required String password,
  }) async => AuthSession(
    userId: UserId('s-1'),
    kind: AuthKind.student,
    sessionToken: 'tok',
  );

  @override
  Future<void> logout(String sessionToken) async {}

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

void main() {
  late List<String> entered;
  late SubjectModule module;

  setUp(() {
    entered = [];
    module = SubjectModule(
      code: SubjectCode.math,
      displayName: '数学',
      editionsAsset: 'unused',
      stagedEntry:
          ({
            required userId,
            required subject,
            required onExit,
            stage,
            sessionToken,
            renewToken,
          }) {
            entered.add('旧入口');
            return const Scaffold(body: Text('旧入口'));
          },
      volumeEntry:
          ({
            required userId,
            required subject,
            required onExit,
            stage,
            sessionToken,
            renewToken,
            edition,
            volume,
          }) {
            entered.add('$edition/$volume');
            return Scaffold(body: Text('学习 $edition/$volume'));
          },
    );
  });

  Future<AuthController> loggedIn() async {
    final auth = AuthController(_Fake());
    await auth.login(type: 'student', loginName: 'k', password: 'p');
    return auth;
  }

  Future<void> open(
    WidgetTester tester, {
    required Object? json,
    EditionMemory? memory,
    String? taskEdition,
    String? taskVolume,
  }) async {
    final auth = await loggedIn();
    await tester.pumpWidget(
      MaterialApp(
        home: SubjectEntryPage(
          module: module,
          auth: auth,
          memory: memory,
          catalogLoader: (_) async => EditionCatalog.parse(json),
          taskEdition: taskEdition,
          taskVolume: taskVolume,
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
  }

  testWidgets('只有一册：不显示选择页与页头，直达该册', (tester) async {
    await open(tester, json: _single);
    expect(find.text('学习 aaa/g3a'), findsOneWidget);
    expect(find.byKey(const Key('edition-change')), findsNothing);
  });

  testWidgets('目录加载失败：断网页，点「再试一次」后恢复', (tester) async {
    final auth = await loggedIn();
    var calls = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: SubjectEntryPage(
          module: module,
          auth: auth,
          catalogLoader: (_) async {
            calls++;
            if (calls == 1) throw Exception('offline');
            return EditionCatalog.parse(_single);
          },
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(find.text('再试一次'), findsOneWidget);
    expect(find.byType(Mascot), findsOneWidget);
    await tester.tap(find.text('再试一次'));
    await tester.pump();
    await tester.pump();
    expect(find.text('学习 aaa/g3a'), findsOneWidget);
  });

  testWidgets('未迁移（没有目录）：沿用旧入口，不传版本与册', (tester) async {
    final auth = await loggedIn();
    await tester.pumpWidget(
      MaterialApp(
        home: SubjectEntryPage(
          module: module,
          auth: auth,
          catalogLoader: (_) async => null,
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(find.text('旧入口'), findsOneWidget);
  });

  testWidgets('多册、无记忆：直达默认册，页头显示当前册与改选', (tester) async {
    await open(tester, json: _multi);
    expect(find.text('学习 aaa/g3a'), findsOneWidget);
    expect(find.text('甲版 三年级 上册'), findsOneWidget);
    expect(find.byKey(const Key('edition-change')), findsOneWidget);
  });

  testWidgets('改选：逐层选择，选定后进入新册并记住', (tester) async {
    final memory = InMemoryEditionMemory();
    await open(tester, json: _multi, memory: memory);
    await tester.tap(find.byKey(const Key('edition-change')));
    await tester.pump();
    // 两个版本，需要选版本
    expect(find.text('数学：选版本'), findsOneWidget);
    await tester.tap(find.byKey(const Key('nav-edition-aaa')));
    await tester.pump();
    expect(find.text('数学：选年级'), findsOneWidget);
    await tester.tap(find.byKey(const Key('nav-grade-4')));
    await tester.pump();
    await tester.pump();
    // 四年级只有一册：选册层自动跳过，直接进入新册
    expect(find.text('学习 aaa/g4a'), findsOneWidget);
    expect(memory.read('s-1', 'math'),
        const VolumeChoice(edition: 'aaa', grade: 4, volume: 'g4a'));
  });

  testWidgets('单选项层级自动跳过：乙版只有一个年级一册，选版本后直接进入', (tester) async {
    await open(tester, json: _multi);
    await tester.tap(find.byKey(const Key('edition-change')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('nav-edition-bbb')));
    await tester.pump();
    await tester.pump();
    expect(find.text('学习 bbb/g3a'), findsOneWidget);
  });

  testWidgets('改选页可返回，回到原来的册', (tester) async {
    await open(tester, json: _multi);
    await tester.tap(find.byKey(const Key('edition-change')));
    await tester.pump();
    await tester.tap(find.byType(BackButton));
    await tester.pump();
    expect(find.text('学习 aaa/g3a'), findsOneWidget);
  });

  testWidgets('记住选择：下次进入直达记忆的册', (tester) async {
    final memory = InMemoryEditionMemory()
      ..write('s-1', 'math',
          const VolumeChoice(edition: 'aaa', grade: 4, volume: 'g4a'));
    await open(tester, json: _multi, memory: memory);
    expect(find.text('学习 aaa/g4a'), findsOneWidget);
  });

  testWidgets('今日小任务直达任务指定的册，不改记忆', (tester) async {
    final memory = InMemoryEditionMemory();
    await open(tester,
        json: _multi, memory: memory, taskEdition: 'bbb', taskVolume: 'g3a');
    expect(find.text('学习 bbb/g3a'), findsOneWidget);
    expect(memory.read('s-1', 'math'), isNull);
  });

  testWidgets('今日小任务指向未发布的册：回落默认册', (tester) async {
    await open(tester,
        json: _multi, taskEdition: 'zzz', taskVolume: 'g9z');
    expect(find.text('学习 aaa/g3a'), findsOneWidget);
  });
}
