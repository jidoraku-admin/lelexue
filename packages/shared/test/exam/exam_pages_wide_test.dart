// S-82-g：考试页宽屏两栏、答题卡、结果页分栏、错题优先、返回箭头。
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/exam.dart';
import 'package:shared/widgets/ui_kit.dart';

const _spec = ExamSpec(
  editionId: 't', volume: 'a', midtermUnitIds: ['u01', 'u02'],
  units: [
    ExamUnit(unitId: 'u01', title: '第一单元 观察物体', points: [
      ExamKnowledgePoint(kpId: 'k1', name: '毫米与厘米', lessonId: 'l1'),
      ExamKnowledgePoint(kpId: 'k2', name: '分米', lessonId: 'l2'),
    ]),
    ExamUnit(unitId: 'u02', title: '第二单元 混合运算', points: [ExamKnowledgePoint(kpId: 'k3', name: '千米', lessonId: 'l3')]),
  ],
);
final _qs = [
  for (final k in ['k1', 'k2'])
    for (var i = 0; i < 2; i++)
      ExamQuestion(
        id: '$k.$i', kpId: k, unitId: 'u01', kind: 'choice', prompt: '1 分米等于多少厘米？（$k 题$i）',
        options: const ['10 厘米', '100 厘米', '1 厘米'], answers: const ['10 厘米'], explanation: '1 分米 = 10 厘米',
      ),
];
final _paper = ExamPaper(
  scope: ExamScope.unit('u01'), seed: 1, questions: _qs, points: const [25, 25, 25, 25], shortfalls: const {}, poolShare: 0,
);
Widget _app(Widget home) => MaterialApp(debugShowCheckedModeBanner: false, theme: UiTokens.theme(), home: home);

void _size(WidgetTester t, double w, double h) {
  t.view.physicalSize = Size(w, h);
  t.view.devicePixelRatio = 1.0;
  addTearDown(t.view.reset);
}

void main() {
  testWidgets('宽屏作答页：答题卡常驻在右边，点题号能跳；手机上是按钮', (t) async {
    _size(t, 1905, 840);
    final c = ExamController(paper: _paper, defaults: _spec.defaults)..choose('k1.0', '10 厘米');
    await t.pumpWidget(_app(ExamPaperPage(controller: c, title: '考', onSubmitted: (_) {})));
    expect(find.byKey(const Key('exam-sheet')), findsOneWidget);
    expect(find.byKey(const Key('exam-sheet-open')), findsNothing);
    expect(find.byKey(const Key('exam-sheet-3')), findsOneWidget);
    await t.tap(find.byKey(const Key('exam-sheet-3')));
    await t.pump();
    expect(c.index, 3);
    expect(find.text('第 4/4 题'), findsOneWidget);
    // 版心：1600 以上最宽 1580。
    expect(t.getSize(find.byKey(const Key('exam-frame'))).width, 1580);
    _size(t, 360, 640);
    await t.pumpAndSettle();
    expect(find.byKey(const Key('exam-sheet')), findsNothing);
    await t.tap(find.byKey(const Key('exam-sheet-open')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('exam-sheet')), findsOneWidget);
    await t.tap(find.byKey(const Key('exam-sheet-0')));
    await t.pumpAndSettle();
    expect(c.index, 0);
    expect(t.takeException(), isNull);
  });

  testWidgets('结果页：返回箭头、先补哪几个、答对的收起、错题默认只列错题可切全部、不写「掌握了」', (t) async {
    _size(t, 1905, 840);
    final r = scoreExam(_paper, {'k1.0': ['10 厘米'], 'k1.1': ['10 厘米'], 'k2.0': ['10 厘米'], 'k2.1': ['1 厘米']}, _spec.defaults);
    var exited = false;
    await t.pumpWidget(_app(ExamResultPage(
      title: '第一单元', spec: _spec, paper: _paper, result: r,
      onStudyLesson: (_) {}, onRetake: () {}, onRetakeWeak: (_) {}, onExit: () => exited = true,
    )));
    expect(find.byKey(const Key('exam-first-fix')), findsOneWidget);
    expect(find.textContaining('分米'), findsWidgets);
    expect(find.byKey(const Key('exam-encourage')), findsOneWidget);
    expect(find.textContaining('掌握了'), findsNothing);
    // 只有一道错题：只列第 4 题。
    expect(find.byKey(const Key('exam-item-3')), findsOneWidget);
    expect(find.byKey(const Key('exam-item-0')), findsNothing);
    await t.ensureVisible(find.text('全部'));
    await t.tap(find.text('全部'));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('exam-item-0')), findsOneWidget);
    // 宽屏两栏：分数在左，知识点在右。
    expect(t.getTopLeft(find.byKey(const Key('exam-score'))).dx, lessThan(t.getTopLeft(find.byKey(const Key('exam-kp-k2'))).dx));
    await t.tap(find.byKey(const Key('exam-result-back')));
    expect(exited, isTrue);
    expect(t.takeException(), isNull);
  });

  testWidgets('入口页：考试范围、上次成绩（没考过也有一句）', (t) async {
    _size(t, 1905, 840);
    await t.pumpWidget(_app(ExamIntroPage(
      scope: const ExamScope.midterm(), title: '期中', spec: _spec, subjectCode: 'math',
      readiness: const ExamReadiness(ready: true, remainingLessons: 0), onStart: () {},
    )));
    expect(find.textContaining('第一单元 观察物体 到 第二单元 混合运算'), findsOneWidget);
    expect(find.text('还没考过，这是第一次。'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
