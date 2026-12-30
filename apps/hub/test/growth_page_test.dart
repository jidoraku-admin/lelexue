import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lelexue_hub/auth.dart';
import 'package:lelexue_hub/growth_page.dart';
import 'package:shared/core/subject_code.dart';
import 'package:shared/core/user_id.dart';
import 'package:shared/feedback/feedback.dart';
import 'package:shared/growth/growth_summary.dart';
import 'package:shared/growth/learned_overview.dart';

class _Auth implements AuthClient {
  @override
  Future<AuthSession> refresh(String sessionToken) async =>
      throw const AuthException('invalid_session');

  _Auth(this.kind);
  final AuthKind kind;
  @override
  Future<AuthSession> login(
          {required String type,
          required String loginName,
          required String password}) async =>
      AuthSession(userId: UserId('u1'), kind: kind, sessionToken: 'tok');
  @override
  Future<void> logout(String sessionToken) async {}
}

class _Source implements MasterySummarySource {
  _Source(this.result);
  final Object result;
  @override
  Future<Map<SubjectCode, List<MasteryRecord>>> fetch(String userId) async {
    if (result is Exception) throw result as Exception;
    return result as Map<SubjectCode, List<MasteryRecord>>;
  }
}

final _now = DateTime.utc(2026, 12, 16);
final _catalog = GrowthCatalog(
  names: {
    SubjectCode.english: {'e1': '问候', 'e2': '颜色'},
  },
  totalOnline: {SubjectCode.english: 4},
);
final _records = {
  SubjectCode.english: [
    MasteryRecord(
        knowledgePointId: 'e1', level: 2, achievedAt: DateTime.utc(2026, 12, 15)),
    MasteryRecord(
        knowledgePointId: 'e2', level: 1, achievedAt: DateTime.utc(2026, 11, 1)),
    MasteryRecord(
        knowledgePointId: 'hidden', level: 1, achievedAt: DateTime.utc(2026, 12, 15)),
  ],
};

Future<AuthController> _login(AuthKind kind) async {
  final a = AuthController(_Auth(kind));
  await a.login(type: 'x', loginName: 'x', password: 'x');
  return a;
}

class _Due implements ReviewDueSource {
  _Due(this.counts, {this.fail = false});
  final Map<SubjectCode, int> counts;
  final bool fail;
  @override
  Future<Map<SubjectCode, int>> dueCounts(String userId) async {
    if (fail) throw StateError('boom');
    return counts;
  }
}

class _Students implements LinkedStudentsSource {
  _Students(this.items);
  final List<LinkedStudent> items;
  @override
  Future<List<LinkedStudent>> list(String parentUserId) async => items;
}

const _kid = LinkedStudent(userId: 'kid-1', nickname: '小明');
final _oneKid = _Students([_kid]);

class _RecSource implements MasterySummarySource {
  final asked = <String>[];
  @override
  Future<Map<SubjectCode, List<MasteryRecord>>> fetch(String userId) async {
    asked.add(userId);
    return {};
  }
}

Widget _app(AuthController auth, MasterySummarySource src,
        {bool parentEnabled = false,
        ReviewDueSource? due,
        LinkedStudentsSource? students}) =>
    MaterialApp(
      home: GrowthPage(
        auth: auth,
        source: src,
        catalog: _catalog,
        reviewDue: due,
        students: students,
        parentEnabled: parentEnabled,
        now: _now,
      ),
    );

class _Learned implements LearnedOverviewProvider {
  _Learned(this.data, {this.fail = false});
  final SubjectLearned data;
  final bool fail;
  @override
  SubjectCode get subject => data.subject;
  String? lastStudent;
  @override
  Future<SubjectLearned> load({String? studentId}) async {
    lastStudent = studentId;
    if (fail) throw StateError('boom');
    return data;
  }
}

void main() {
  testWidgets('孩子成长页显示学会了/再玩一次更牢，点到底直达课；某科读取失败只缺席（S-75-a）',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final auth = await _login(AuthKind.student);
    final opened = <String>[];
    await tester.pumpWidget(MaterialApp(
      onGenerateRoute: (s) {
        opened.add(s.name!);
        return MaterialPageRoute(
            builder: (_) => const Scaffold(body: Text('到课了')));
      },
      home: GrowthPage(
        auth: auth,
        source: _Source(_records),
        catalog: _catalog,
        now: _now,
        learnedProviders: [
          _Learned(SubjectLearned(
            subject: SubjectCode.math,
            learnedCount: 5,
            replay: [
              ReplayItem(id: 'm1', title: '分数加法', lessonRoute: '/math/lesson/m1')
            ],
          )),
          _Learned(
              SubjectLearned(subject: SubjectCode.physics, learnedCount: 1),
              fail: true),
        ],
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('学会了 5 个'), findsOneWidget);
    expect(find.text('再玩一次更牢 1 个'), findsOneWidget);
    expect(find.byKey(const Key('learned-physics')), findsNothing);
    await tester.tap(find.byKey(const Key('replay-m1')));
    await tester.pumpAndSettle();
    expect(opened.last, '/math/lesson/m1');
    expect(find.text('到课了'), findsOneWidget);
  });

  for (final w in [390.0, 1280.0]) {
    testWidgets('成长页学会了/再玩一次更牢 golden ${w.toInt()}（S-75-a）',
        (tester) async {
      await tester.binding.setSurfaceSize(Size(w, w < 600 ? 844 : 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final auth = await _login(AuthKind.student);
      await tester.pumpWidget(MaterialApp(
        home: GrowthPage(
          auth: auth,
          source: _Source(_records),
          catalog: _catalog,
          now: _now,
          learnedProviders: [
            _Learned(SubjectLearned(
              subject: SubjectCode.math,
              learnedCount: 5,
              replay: [
                ReplayItem(
                    id: 'm1', title: '分数加法', lessonRoute: '/math/lesson/m1')
              ],
            )),
          ],
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.text('学会了 5 个'), findsOneWidget);
      await expectLater(find.byType(MaterialApp),
          matchesGoldenFile('goldens/growth_learned_${w.toInt()}.png'));
    });
  }

  testWidgets('没有接入任何科时不显示学会了一块', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final auth = await _login(AuthKind.student);
    await tester.pumpWidget(_app(auth, _Source(_records)));
    await tester.pumpAndSettle();
    expect(find.textContaining('再玩一次更牢'), findsNothing);
  });

  testWidgets('答题音效设置入口：安装默认实例才显示，可静音（S-73-b）', (tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 1600));
    final auth = await _login(AuthKind.student);
    FeedbackSound.instance = null;
    await tester.pumpWidget(_app(auth, _Source(_records)));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('feedback-settings-open')), findsNothing);

    final settings = FeedbackSettings();
    FeedbackSound.instance = FeedbackSound(settings: settings);
    addTearDown(() => FeedbackSound.instance = null);
    await tester.pumpWidget(_app(auth, _Source(_records)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('feedback-settings-open')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('feedback-mute')));
    await tester.pumpAndSettle();
    expect(settings.muted, isTrue);
  });

  testWidgets('家长视图读名下学生，多名时可切换，不读家长自己', (tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 1600));
    final auth = await _login(AuthKind.parent);
    final src = _RecSource();
    await tester.pumpWidget(_app(auth, src,
        parentEnabled: true,
        students: _Students([
          _kid,
          const LinkedStudent(userId: 'kid-2', nickname: '小红'),
        ])));
    await tester.pumpAndSettle();
    expect(src.asked, ['kid-1']);
    await tester.tap(find.text('小红'));
    await tester.pumpAndSettle();
    expect(src.asked, ['kid-1', 'kid-2']);
  });

  testWidgets('家长视图：学会了读所选学生，切换后重读；卡片只读，点知识点不跳转（S-75-a）',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 1600));
    final auth = await _login(AuthKind.parent);
    final opened = <String>[];
    final math = _Learned(SubjectLearned(
      subject: SubjectCode.math,
      learnedCount: 5,
      replay: [
        ReplayItem(id: 'm1', title: '分数加法', lessonRoute: '/math/lesson/m1')
      ],
    ));
    await tester.pumpWidget(MaterialApp(
      onGenerateRoute: (s) {
        opened.add(s.name!);
        return MaterialPageRoute(builder: (_) => const Scaffold());
      },
      home: GrowthPage(
        auth: auth,
        source: _RecSource(),
        catalog: _catalog,
        students: _Students([
          _kid,
          const LinkedStudent(userId: 'kid-2', nickname: '小红'),
        ]),
        parentEnabled: true,
        now: _now,
        learnedProviders: [math],
      ),
    ));
    await tester.pumpAndSettle();
    expect(math.lastStudent, 'kid-1');
    expect(find.text('学会了 5 个'), findsOneWidget);
    await tester.tap(find.byKey(const Key('replay-m1')), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(opened, isEmpty);
    expect(find.descendant(
        of: find.byKey(const Key('replay-m1')), matching: find.byType(TextButton)),
        findsNothing);

    await tester.tap(find.text('小红'));
    await tester.pumpAndSettle();
    expect(math.lastStudent, 'kid-2');
  });

  testWidgets('家长未接入名单：不回落到家长自己的数据', (tester) async {
    final auth = await _login(AuthKind.parent);
    final src = _RecSource();
    await tester.pumpWidget(_app(auth, src, parentEnabled: true));
    await tester.pumpAndSettle();
    expect(find.text('暂时看不到，稍后再试'), findsOneWidget);
    expect(src.asked, isEmpty);
  });

  testWidgets('孩子视图：累计、本周新学会、星数；无名称的不显示；无排名', (tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 2000));
    final auth = await _login(AuthKind.student);
    await tester.pumpWidget(_app(auth, _Source(_records)));
    await tester.pumpAndSettle();
    expect(find.text('你已经学会了 2 个知识点'), findsOneWidget);
    expect(find.text('这周新学会 1 个'), findsOneWidget);
    expect(find.text('问候 ★★'), findsOneWidget);
    expect(find.text('颜色 ★'), findsOneWidget);
    expect(find.text('已学会 2 个，照现在的节奏大约 14 天学完本册'), findsOneWidget);
    expect(find.textContaining('hidden'), findsNothing);
    expect(find.textContaining('排名'), findsNothing);
    expect(find.text('继续学'), findsNWidgets(5));
  });

  testWidgets('没有任何记录时不写「学会了 0 个」，也不提示没完成', (tester) async {
    final auth = await _login(AuthKind.student);
    await tester.pumpWidget(_app(auth, _Source(<SubjectCode, List<MasteryRecord>>{})));
    await tester.pumpAndSettle();
    // 一点记录也没有：横幅写「还没有记录」，不写「学会了 0 个」。
    expect(find.text('还没有记录，玩几课就会出现在这里'), findsOneWidget);
    expect(find.textContaining('这周'), findsNothing);
  });

  testWidgets('家长视图关闭时不请求也不显示数据', (tester) async {
    final auth = await _login(AuthKind.parent);
    await tester.pumpWidget(_app(auth, _Source(_records)));
    await tester.pumpAndSettle();
    expect(find.text('家长查看暂未开放'), findsOneWidget);
    expect(find.textContaining('问候'), findsNothing);
  });

  testWidgets('家长视图开启：五科各一行，进度与已学会数与孩子视图一致', (tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 1600));
    final auth = await _login(AuthKind.parent);
    await tester.pumpWidget(_app(auth, _Source(_records), parentEnabled: true, students: _oneKid));
    await tester.pumpAndSettle();
    for (final n in ['英语', '数学', '语文', '物理', '化学']) {
      expect(find.text(n), findsOneWidget);
    }
    expect(find.text('已学会 2 个 · 本周新学会 1 个'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
  });

  testWidgets('待复习：注入后家长视图显示「有 N 个要温习」，读取失败不影响整页', (tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 1600));
    final auth = await _login(AuthKind.parent);
    await tester.pumpWidget(_app(auth, _Source(_records),
        parentEnabled: true, students: _oneKid, due: _Due({SubjectCode.english: 3})));
    await tester.pumpAndSettle();
    expect(find.text('有 3 个要温习'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(_app(auth, _Source(_records),
        parentEnabled: true, students: _oneKid, due: _Due({}, fail: true)));
    await tester.pumpAndSettle();
    expect(find.textContaining('要温习'), findsNothing);
    expect(find.text('已学会 2 个 · 本周新学会 1 个'), findsOneWidget);
  });

  testWidgets('读取被拒（403）时显示友好提示和重试，不崩溃', (tester) async {
    final auth = await _login(AuthKind.student);
    await tester.pumpWidget(_app(auth, _Source(const GrowthAccessException(403))));
    await tester.pumpAndSettle();
    expect(find.text('暂时看不到，稍后再试'), findsOneWidget);
    expect(find.text('再试一次'), findsOneWidget);
  });

  test('HttpLinkedStudentsSource：带会话头，解析名单，403 抛 forbidden', () async {
    late http.Request seen;
    final ok = HttpLinkedStudentsSource(
      baseUrl: '/api/identity',
      tokenProvider: () => 'tok',
      client: MockClient((req) async {
        seen = req;
        return http.Response(
            '[{"userId":"s1","loginName":"小明"},{"userId":"s2","loginName":"小红"}]',
            200,
            headers: const {'content-type': 'application/json; charset=utf-8'});
      }),
    );
    final l = await ok.list('p1');
    expect(l.map((e) => e.userId), ['s1', 's2']);
    expect(l.first.nickname, '小明');
    expect(seen.url.path, '/api/identity/parents/p1/students');
    expect(seen.headers['X-Lelexue-Session-Token'], 'tok');

    final denied = HttpLinkedStudentsSource(
      baseUrl: '/api/identity',
      tokenProvider: () => 'tok',
      client: MockClient((_) async => http.Response('', 403)),
    );
    await expectLater(
        denied.list('other'),
        throwsA(isA<GrowthAccessException>()
            .having((e) => e.forbidden, 'forbidden', isTrue)));
  });

  test('HttpMasterySummarySource：带令牌与 userId，200 解析，403 抛 forbidden', () async {
    late http.Request seen;
    final ok = HttpMasterySummarySource(
      baseUrl: '/api/data-platform',
      tokenProvider: () => 'tok',
      client: MockClient((req) async {
        seen = req;
        return http.Response(
            '{"subjects":{"english":[{"knowledgePointId":"e1","level":1,'
            '"achievedAt":"2026-12-15T00:00:00Z"}]}}',
            200);
      }),
    );
    final m = await ok.fetch('u1');
    expect(m[SubjectCode.english]!.single.knowledgePointId, 'e1');
    expect(seen.url.path, '/api/data-platform/mastery/summary');
    expect(seen.url.queryParameters['userId'], 'u1');
    expect(seen.headers['Authorization'], 'Bearer tok');

    final denied = HttpMasterySummarySource(
      baseUrl: '/api/data-platform',
      tokenProvider: () => 'tok',
      client: MockClient((_) async => http.Response('', 403)),
    );
    await expectLater(
        denied.fetch('other'),
        throwsA(isA<GrowthAccessException>()
            .having((e) => e.forbidden, 'forbidden', isTrue)));
  });

  testWidgets('服务端记录取不到：孩子仍看到本机进度、总数取较大值，并提示可重试', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 1200));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final auth = await _login(AuthKind.student);
    await tester.pumpWidget(MaterialApp(
      home: GrowthPage(
        auth: auth,
        source: _Source(Exception('down')),
        catalog: _catalog,
        learnedProviders: [
          _Learned(SubjectLearned(subject: SubjectCode.math, learnedCount: 3)),
        ],
        now: _now,
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('growthServerDown')), findsOneWidget);
    expect(find.text('你已经学会了 3 个知识点'), findsOneWidget);
    expect(find.byKey(const Key('learned-math')), findsOneWidget);
    expect(find.byKey(const Key('growthRetry')), findsOneWidget);
  });

  testWidgets('没有任何记录：写明还没有记录，不留空', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 1200));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final auth = await _login(AuthKind.student);
    await tester.pumpWidget(MaterialApp(
      home: GrowthPage(
        auth: auth,
        source: _Source(<SubjectCode, List<MasteryRecord>>{}),
        learnedProviders: [
          _Learned(SubjectLearned(subject: SubjectCode.physics, learnedCount: 0)),
        ],
        now: _now,
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('还没有记录，玩几课就会出现在这里'), findsWidgets);
  });
}
