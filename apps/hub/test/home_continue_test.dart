// 首页：有学习记录时主按钮「继续学 科目 · 单元」直达最近学的一课；成长卡显示最近学的与今天该复习；
// 科目卡「已学 N / M 课」按课算（课表里的课），不是知识点。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_hub/auth.dart';
import 'package:lelexue_hub/daily_task_card.dart';
import 'package:lelexue_hub/edition_pages.dart';
import 'package:lelexue_hub/growth_page.dart';
import 'package:lelexue_hub/main.dart';
import 'package:lelexue_hub/registry.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/subject_code.dart';
import 'package:shared/core/user_id.dart';
import 'package:shared/growth/growth_summary.dart';
import 'package:shared/growth/lesson_index.dart';
import 'package:shared/progress/progress_store.dart';
import 'package:shared/progress/resume_target.dart';
import 'package:shared/widgets/lx_ui.dart';
import 'package:shared/widgets/scene_layout.dart';

class _Auth implements AuthClient {
  @override
  Future<AuthSession> refresh(String t) async =>
      throw const AuthException('invalid_session');
  @override
  Future<AuthSession> login({
    required String type,
    required String loginName,
    required String password,
  }) async => AuthSession(
    userId: UserId('u1'),
    kind: AuthKind.student,
    sessionToken: 't',
  );
  @override
  Future<void> logout(String t) async {}
}

class _Src implements MasterySummarySource {
  _Src(this.records);
  final Map<SubjectCode, List<MasteryRecord>> records;
  @override
  Future<Map<SubjectCode, List<MasteryRecord>>> fetch(String u) async =>
      records;
}

class _Due implements ReviewDueSource {
  _Due(this.m);
  final Map<SubjectCode, int> m;
  @override
  Future<Map<SubjectCode, int>> dueCounts(String userId) async => m;
}

const _mathKps = {
  'm1': '只有加减或只有乘除',
  'm2': '既有乘除又有加减',
  'm3': '含小括号的混合运算',
};

GrowthCatalog _catalog({Map<SubjectCode, Future<Set<String>> Function(String)>? learned}) =>
    GrowthCatalog(
      names: {
        SubjectCode.math: _mathKps,
        SubjectCode.english: {'e1': '问候', 'e2': '颜色'},
      },
      // 知识点总数故意与课数不同：卡片必须用课数。
      totalOnline: {SubjectCode.math: 70, SubjectCode.english: 32},
      unitTitles: {
        SubjectCode.math: {1: '第1单元 观察物体', 2: '第2单元 混合运算'},
        SubjectCode.english: {1: 'Unit 1 Making friends'},
      },
      lessons: const LessonIndex({
        SubjectCode.math: [
          LessonRef(unitNo: 1, lessonNo: 1, name: '观察物体（一）', kpIds: ['m0']),
          LessonRef(unitNo: 2, lessonNo: 1, name: '只有加减或只有乘除', kpIds: ['m1']),
          LessonRef(unitNo: 2, lessonNo: 2, name: '既有乘除又有加减', kpIds: ['m2']),
          LessonRef(unitNo: 2, lessonNo: 3, name: '含小括号的混合运算', kpIds: ['m3']),
        ],
        SubjectCode.english: [
          LessonRef(unitNo: 1, lessonNo: 1, name: 'Lesson A', kpIds: ['e1']),
          LessonRef(unitNo: 1, lessonNo: 2, name: 'Lesson B', kpIds: ['e2']),
          LessonRef(unitNo: 1, lessonNo: 3, name: 'Lesson C'),
        ],
      }),
      learnedLessons: learned ?? const {},
    );

Map<SubjectCode, List<MasteryRecord>> _records() => {
  SubjectCode.math: [
    MasteryRecord(knowledgePointId: 'm1', level: 1, achievedAt: DateTime.utc(2026, 12, 20)),
    MasteryRecord(knowledgePointId: 'm2', level: 2, achievedAt: DateTime.utc(2026, 12, 22)),
  ],
  SubjectCode.english: [
    MasteryRecord(knowledgePointId: 'e1', level: 1, achievedAt: DateTime.utc(2026, 12, 21)),
  ],
};

Future<void> _pump(
  WidgetTester t,
  Size size, {
  Map<SubjectCode, List<MasteryRecord>>? records,
  GrowthCatalog? catalog,
  ReviewDueSource? due,
  Future<String?> Function(SubjectModule)? labels,
}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final auth = AuthController(_Auth());
  await auth.login(type: 'x', loginName: 'x', password: 'x');
  await t.pumpWidget(
    MaterialApp(
      home: HubHomePage(
        auth: auth,
        growthSource: _Src(records ?? _records()),
        growthCatalog: catalog ?? _catalog(),
        reviewDue: due,
        volumeLabelLoader: labels ?? (m) async => null,
        taskController: DailyTaskController(
          modules: subjectRegistry,
          storage: InMemoryProgressStorage(),
          offerTimeout: Duration.zero,
        ),
      ),
      onGenerateRoute: (s) => MaterialPageRoute(
        settings: s,
        builder: (_) => Scaffold(body: Text('route:${s.name}')),
      ),
    ),
  );
  await t.pumpAndSettle();
}

void main() {
  setUp(ResumeRequest.clear);

  testWidgets('有记录：主按钮「继续学 数学 · 第2单元 混合运算」，点了带着位置进数学', (t) async {
    await _pump(t, const Size(1300, 900));
    final btn = find.byKey(const Key('home-continue'));
    expect(btn, findsOneWidget);
    expect(
      find.descendant(
        of: btn,
        matching: find.text('继续学 数学 · 第2单元 混合运算'),
      ),
      findsOneWidget,
    );
    expect(find.byKey(const Key('home-pick-subject')), findsNothing);
    expect(find.text('选一科开始'), findsNothing);
    await t.tap(btn);
    await t.pumpAndSettle();
    expect(find.text('route:/subjects/math'), findsOneWidget);
  });

  testWidgets('点继续记下的位置：最近学到的那一课（数学第 2 单元第 2 课）', (t) async {
    await _pump(t, const Size(1300, 900));
    await t.tap(find.byKey(const Key('home-continue')));
    // push 完成前位置还在（科目入口还没取走）。
    await t.pump();
    final peek = ResumeRequest.peek;
    expect(peek?.subject, 'math');
    expect(peek?.unitNo, 2);
    expect(peek?.lessonNo, 2);
  });

  testWidgets('没有记录才显示「选一科开始」', (t) async {
    await _pump(t, const Size(1300, 900), records: {});
    expect(find.byKey(const Key('home-continue')), findsNothing);
    expect(find.text('选一科开始'), findsOneWidget);
  });

  testWidgets('科目卡已学 N / M 课：按课表算，不拿知识点数冒充课', (t) async {
    await _pump(t, const Size(1300, 900));
    // 数学：m1、m2 学会 → 第 2 单元前两课；总课数 4（不是知识点总数 70）。
    expect(find.text('已完成 2 / 4 课'), findsOneWidget);
    // 英语：e1 学会 → 第 1 课；总课数 3（不是 32）。
    expect(find.text('已完成 1 / 3 课'), findsOneWidget);
    expect(find.textContaining('/ 70'), findsNothing);
    expect(find.textContaining('/ 32'), findsNothing);
  });

  testWidgets('学科本机报的已学课与知识点推出的取并集', (t) async {
    await _pump(
      t,
      const Size(1300, 900),
      records: {},
      catalog: _catalog(
        learned: {SubjectCode.math: (u) async => {'1-1', '2-3'}},
      ),
    );
    expect(find.text('已完成 2 / 4 课'), findsOneWidget);
    // 没有时间戳时，本机已学里序号最靠后的一课当作最近学的。
    expect(find.text('继续学 数学 · 第2单元 混合运算'), findsOneWidget);
  });

  testWidgets('成长卡：最近学的两三条（科目·课名，点可进入）与今天该复习 N 个', (t) async {
    await _pump(
      t,
      const Size(1300, 900),
      due: _Due({SubjectCode.math: 2, SubjectCode.english: 1}),
    );
    final card = find.byKey(const Key('hub-growth-card'));
    expect(
      find.descendant(of: card, matching: find.text('数学 · 既有乘除又有加减')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: card, matching: find.text('英语 · Lesson A')),
      findsOneWidget,
    );
    expect(find.text('今天该复习 3 个'), findsOneWidget);
    await t.tap(find.byKey(const Key('growth-recent-1')));
    await t.pumpAndSettle();
    expect(find.text('route:/subjects/english'), findsOneWidget);
    // 没有画徽章、积分、排行。
    expect(find.textContaining('徽章'), findsNothing);
    expect(find.textContaining('排行'), findsNothing);
  });

  testWidgets('没有复习数据时不显示「今天该复习」', (t) async {
    await _pump(t, const Size(1300, 900));
    expect(find.byKey(const Key('growth-review-due')), findsNothing);
    await _pump(t, const Size(1300, 900), due: _Due({}));
    expect(find.byKey(const Key('growth-review-due')), findsNothing);
  });

  testWidgets('成长卡有记录态：内容从顶部排起，不垂直居中留大块空白', (t) async {
    await _pump(t, const Size(1300, 900));
    final card = t.getRect(find.byType(GrowthCard));
    final title = t.getRect(find.text('我的成长'));
    expect(title.top - card.top, lessThan(40));
  });

  testWidgets('册次统一写成「人教版 三年级 上册」', (t) async {
    expect(normalizeVolumeLabel('人教版三年级上'), '人教版 三年级 上册');
    expect(normalizeVolumeLabel('人教版 三年级 上册'), '人教版 三年级 上册');
    expect(normalizeVolumeLabel('人教版 八年级上册'), '人教版 八年级 上册');
    expect(normalizeVolumeLabel('统编版 三年级 上册'), '统编版 三年级 上册');
    expect(normalizeVolumeLabel('人教版九年级上册'), '人教版 九年级 上册');
    expect(normalizeVolumeLabel('随便什么'), '随便什么');
    await _pump(
      t,
      const Size(1300, 900),
      catalog: GrowthCatalog(
        volumeLabels: {SubjectCode.english: '人教版三年级上'},
      ),
      labels: (m) async => switch (m.code) {
        SubjectCode.math => '人教版 三年级 上册',
        SubjectCode.physics => '人教版 八年级上册',
        _ => null,
      },
    );
    expect(find.text('人教版 三年级 上册'), findsWidgets);
    expect(find.text('人教版 八年级 上册'), findsOneWidget);
    expect(find.text('人教版三年级上'), findsNothing);
  });

  testWidgets('宽屏横幅：背景图左右翻转（太阳到右、校舍到左），窄屏不翻', (t) async {
    await _pump(t, const Size(1905, 840));
    bool flipped() => t
        .widgetList<Transform>(
          find.descendant(
            of: find.byType(SceneBanner),
            matching: find.byType(Transform),
          ),
        )
        .any((x) => x.transform.storage[0] < 0);
    expect(flipped(), isTrue);
    await _pump(t, const Size(360, 640));
    expect(flipped(), isFalse);
  });
}
