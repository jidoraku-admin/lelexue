// S-82-b：考试入口页、作答页（选中只变色不判对错）、结果页（分数、没掌握的知识点与补学）360×640 golden。
// 更新基准：flutter test --update-goldens test/exam/exam_pages_golden_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/exam.dart';
import 'package:shared/widgets/ui_kit.dart';

const _spec = ExamSpec(
  editionId: 't', volume: 'a', midtermUnitIds: ['u01'],
  units: [
    ExamUnit(unitId: 'u01', title: '一', points: [
      ExamKnowledgePoint(kpId: 'k1', name: '毫米与厘米', lessonId: 'l1'),
      ExamKnowledgePoint(kpId: 'k2', name: '分米', lessonId: 'l2'),
    ]),
    ExamUnit(unitId: 'u02', title: '二', points: [ExamKnowledgePoint(kpId: 'k3', name: '千米', lessonId: 'l3')]),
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

void main() {
  testWidgets('golden 入口页 360×640', (t) async {
    t.view.physicalSize = const Size(360, 640);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(_app(ExamIntroPage(
      scope: ExamScope.unit('u01'), title: '第一单元', spec: _spec,
      readiness: const ExamReadiness(ready: false, remainingLessons: 2), onStart: () {},
    )));
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/exam_intro_360.png'));
  });

  testWidgets('golden 作答页 360×640（已选一项，不显示对错）', (t) async {
    t.view.physicalSize = const Size(360, 640);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    final c = ExamController(paper: _paper, defaults: _spec.defaults)..choose('k1.0', '100 厘米');
    await t.pumpWidget(_app(ExamPaperPage(controller: c, title: '第一单元', onSubmitted: (_) {})));
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/exam_paper_360.png'));
  });

  testWidgets('golden 结果页 360×640（一个知识点没掌握，有补学入口）', (t) async {
    t.view.physicalSize = const Size(360, 640);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    final r = scoreExam(_paper, {'k1.0': ['10 厘米'], 'k1.1': ['10 厘米'], 'k2.0': ['10 厘米'], 'k2.1': ['1 厘米']}, _spec.defaults);
    await t.pumpWidget(_app(ExamResultPage(
      title: '第一单元', spec: _spec, paper: _paper, result: r,
      onStudyLesson: (_) {}, onRetake: () {}, onRetakeWeak: (_) {}, onExit: () {},
    )));
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/exam_result_360.png'));
  });

  for (final wh in [const Size(1905, 840)]) {
    testWidgets('golden 入口页 ${wh.width.toInt()}×${wh.height.toInt()}', (t) async {
      t.view.physicalSize = wh;
      t.view.devicePixelRatio = 1.0;
      addTearDown(t.view.reset);
      await t.pumpWidget(_app(ExamIntroPage(
        scope: const ExamScope.midterm(), title: '期中考试', spec: _spec, subjectCode: 'math',
        readiness: const ExamReadiness(ready: true, remainingLessons: 0), onStart: () {},
      )));
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/exam_intro_wide.png'));
    });

    testWidgets('golden 作答页 ${wh.width.toInt()}×${wh.height.toInt()}（答题卡）', (t) async {
      t.view.physicalSize = wh;
      t.view.devicePixelRatio = 1.0;
      addTearDown(t.view.reset);
      final c = ExamController(paper: _paper, defaults: _spec.defaults)..choose('k1.0', '100 厘米');
      await t.pumpWidget(_app(ExamPaperPage(controller: c, title: '第一单元', onSubmitted: (_) {})));
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/exam_paper_wide.png'));
    });

    testWidgets('golden 结果页 ${wh.width.toInt()}×${wh.height.toInt()}（两栏）', (t) async {
      t.view.physicalSize = wh;
      t.view.devicePixelRatio = 1.0;
      addTearDown(t.view.reset);
      final r = scoreExam(_paper, {'k1.0': ['10 厘米'], 'k1.1': ['10 厘米'], 'k2.0': ['10 厘米'], 'k2.1': ['1 厘米']}, _spec.defaults);
      await t.pumpWidget(_app(ExamResultPage(
        title: '第一单元', spec: _spec, paper: _paper, result: r,
        onStudyLesson: (_) {}, onRetake: () {}, onRetakeWeak: (_) {}, onExit: () {},
      )));
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/exam_result_wide.png'));
    });
  }
}
