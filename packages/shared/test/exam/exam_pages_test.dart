import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared/exam.dart';
import 'package:shared/testing/lx_font_expect.dart';
import 'package:shared/widgets/ui_kit.dart';

ExamSpec _spec() => const ExamSpec(
      editionId: 't', volume: 'a', midtermUnitIds: ['u01'],
      units: [
        ExamUnit(unitId: 'u01', title: '一', points: [
          ExamKnowledgePoint(kpId: 'k1', name: '毫米与厘米', lessonId: 'l1'),
          ExamKnowledgePoint(kpId: 'k2', name: '分米', lessonId: 'l2'),
        ]),
        ExamUnit(unitId: 'u02', title: '二', points: [ExamKnowledgePoint(kpId: 'k3', name: '千米', lessonId: 'l3')]),
      ],
      defaults: ExamDefaults(unitCount: 4),
    );

List<ExamQuestion> _bank() => [
      for (final k in ['k1', 'k2'])
        for (var i = 0; i < 6; i++)
          ExamQuestion(
            id: '$k.$i', kpId: k, unitId: 'u01', kind: 'choice', prompt: '$k 题$i：选 A',
            options: const ['A', 'B', 'C'], answers: const ['A'], explanation: '因为 A 对（$k 的讲解）',
          ),
    ];

Widget _app(Widget home) => MaterialApp(theme: UiTokens.theme(), home: home);

void main() {
  final spec = _spec();
  final paper = composeExam(spec: spec, scope: ExamScope.unit('u01'), bank: _bank(), seed: 1);

  Future<void> small(WidgetTester t) async {
    await t.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => t.binding.setSurfaceSize(null));
  }

  testWidgets('入口页：未就绪显示提示但仍可「先试试」；有草稿可继续', (t) async {
    await small(t);
    var started = false;
    await t.pumpWidget(_app(ExamIntroPage(
      scope: ExamScope.unit('u01'), title: '第一单元', spec: spec,
      readiness: const ExamReadiness(ready: false, remainingLessons: 2),
      lastAttempt: const ExamAttempt(seed: 1, takenAt: 'x', score: 72, questionIds: [], kp: {}),
      onStart: () => started = true,
    )));
    expect(find.byKey(const Key('exam-not-ready')), findsOneWidget);
    expect(find.textContaining('还有 2 课没学完'), findsOneWidget);
    expect(find.text('上次成绩：72 分'), findsOneWidget);
    expect(find.text('先试试'), findsOneWidget);
    await t.tap(find.byKey(const Key('exam-start')));
    expect(started, isTrue);
    expect(tester(t), isNull);
    expectAllTextUsesLxFont(t, allowed: {'MaterialIcons'}); // 返回箭头是图标字体

    var resumed = false;
    await t.pumpWidget(_app(ExamIntroPage(
      scope: ExamScope.unit('u01'), title: '第一单元', spec: spec,
      readiness: const ExamReadiness(ready: true, remainingLessons: 0),
      hasDraft: true, onResumeDraft: () => resumed = true, onStart: () {},
    )));
    expect(find.byKey(const Key('exam-not-ready')), findsNothing);
    await t.tap(find.byKey(const Key('exam-resume')));
    expect(resumed, isTrue);
  });

  testWidgets('作答→交卷→结果→补学→重考：全程点到；作答中无对错提示；360×640 不溢出', (t) async {
    await small(t);
    final drafts = <ExamDraft>[];
    final c = ExamController(paper: paper, defaults: spec.defaults, onDraft: drafts.add);
    ExamResult? got;
    await t.pumpWidget(_app(ExamPaperPage(controller: c, title: '第一单元', onSubmitted: (r) => got = r)));

    expect(find.text('第 1/4 题'), findsOneWidget);
    // 答第 1 题选对的 A，再换成 B：全程不出现「对」「错」「正确」。
    await t.tap(find.byKey(const Key('exam-option-0')));
    await t.pump();
    expect(find.textContaining('正确'), findsNothing);
    expect(find.textContaining('错'), findsNothing);
    await t.tap(find.byKey(const Key('exam-option-1')));
    await t.pump();
    expect(c.answerOf(c.current.id), ['B']);
    expect(drafts, isNotEmpty);
    expect(find.text('已答 1/4'), findsOneWidget);

    // 前后翻、答第 2、3 题（对 A），第 4 题不答。
    for (var i = 1; i <= 2; i++) {
      await t.tap(find.byKey(const Key('exam-next')));
      await t.pump();
      await t.tap(find.byKey(const Key('exam-option-0')));
      await t.pump();
    }
    await t.tap(find.byKey(const Key('exam-prev')));
    await t.pump();
    expect(find.text('第 2/4 题'), findsOneWidget);
    expect(c.answerOf(c.current.id), ['A']);
    await t.tap(find.byKey(const Key('exam-next')));
    await t.tap(find.byKey(const Key('exam-next')));
    await t.pump();
    expect(find.text('第 4/4 题'), findsOneWidget);

    // 交卷前提示未答题，可回去答。
    await t.tap(find.byKey(const Key('exam-submit')));
    await t.pumpAndSettle();
    expect(find.textContaining('还有 1 题没答（第 4 题）'), findsOneWidget);
    await t.tap(find.byKey(const Key('exam-back-to-answer')));
    await t.pumpAndSettle();
    expect(got, isNull);
    await t.tap(find.byKey(const Key('exam-submit')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('exam-confirm-submit')));
    await t.pumpAndSettle();
    expect(got, isNotNull);
    expect(c.submitted, isTrue);

    // 交卷后不能再改答案。
    c.choose(paper.questions.first.id, 'C');
    expect(c.answerOf(paper.questions.first.id), ['B']);

    // 结果页。
    String? studied;
    var retook = false;
    Set<String>? weak;
    var exited = false;
    await t.pumpWidget(_app(ExamResultPage(
      title: '第一单元', spec: spec, paper: paper, result: got!,
      onStudyLesson: (l) => studied = l, onRetake: () => retook = true,
      onRetakeWeak: (k) => weak = k, onExit: () => exited = true,
    )));
    await t.pump();
    expect(find.byKey(const Key('exam-score')), findsOneWidget);
    expect(find.text('${got!.score} 分'), findsOneWidget);
    expect(find.text(examLevelLabel(got!.level)), findsOneWidget);
    expect(got!.unmasteredKpIds, isNotEmpty);
    final weakKp = got!.unmasteredKpIds.first;
    final lesson = {'k1': 'l1', 'k2': 'l2'}[weakKp]!;
    await t.scrollUntilVisible(find.byKey(Key('exam-study-$weakKp')), 200, scrollable: find.byType(Scrollable).first);
    await t.tap(find.byKey(Key('exam-study-$weakKp')));
    expect(studied, lesson);

    // 展开第 1 题看讲解与双方答案。
    await t.scrollUntilVisible(find.byKey(const Key('exam-item-0')), 200, scrollable: find.byType(Scrollable).first);
    await t.tap(find.byKey(const Key('exam-item-0')));
    await t.pumpAndSettle();
    expect(find.textContaining('你的答案：B'), findsOneWidget);
    expect(find.textContaining('正确答案：A'), findsOneWidget);
    expect(find.textContaining('的讲解'), findsOneWidget);

    await t.scrollUntilVisible(find.byKey(const Key('exam-retake-weak')), 200, scrollable: find.byType(Scrollable).first);
    await t.tap(find.byKey(const Key('exam-retake-weak')));
    expect(weak, got!.unmasteredKpIds.toSet());
    await t.scrollUntilVisible(find.byKey(const Key('exam-retake')), 200, scrollable: find.byType(Scrollable).first);
    await t.tap(find.byKey(const Key('exam-retake')));
    expect(retook, isTrue);
    await t.scrollUntilVisible(find.byKey(const Key('exam-exit')), 200, scrollable: find.byType(Scrollable).first);
    await t.tap(find.byKey(const Key('exam-exit')));
    expect(exited, isTrue);
    expect(t.takeException(), isNull);
    expectAllTextUsesLxFont(t, allowed: {'MaterialIcons'}); // 展开箭头是图标字体
  });

  testWidgets('草稿恢复：回到上次的题序与答案；填空题用文字框', (t) async {
    await small(t);
    const fill = ExamQuestion(id: 'f1', kpId: 'k1', unitId: 'u01', kind: 'fill', prompt: '1 米 = ？分米', answers: ['10']);
    final p = ExamPaper(scope: ExamScope.unit('u01'), seed: 1, questions: [fill, paper.questions.first], points: const [50, 50], shortfalls: const {}, poolShare: 0);
    final c = ExamController(paper: p, defaults: spec.defaults, initialAnswers: {'f1': ['10']}, initialIndex: 0);
    await t.pumpWidget(_app(ExamPaperPage(controller: c, title: 't', onSubmitted: (_) {})));
    expect(find.byKey(const Key('exam-text')), findsOneWidget);
    expect(find.text('10'), findsOneWidget);
    await t.enterText(find.byKey(const Key('exam-text')), ' 100 ');
    expect(c.answerOf('f1'), [' 100 ']);
    await t.enterText(find.byKey(const Key('exam-text')), '');
    expect(c.answerOf('f1'), isEmpty);
  });

  testWidgets('多答案题可多选并可取消', (t) async {
    await small(t);
    const q = ExamQuestion(id: 'm', kpId: 'k1', unitId: 'u01', kind: 'choice', prompt: '选所有', options: ['a', 'b', 'c'], answers: ['a', 'c']);
    final p = ExamPaper(scope: ExamScope.unit('u01'), seed: 1, questions: const [q], points: const [100], shortfalls: const {}, poolShare: 0);
    final c = ExamController(paper: p, defaults: spec.defaults);
    await t.pumpWidget(_app(ExamPaperPage(controller: c, title: 't', onSubmitted: (_) {})));
    await t.tap(find.byKey(const Key('exam-option-0')));
    await t.tap(find.byKey(const Key('exam-option-2')));
    await t.pump();
    expect(c.answerOf('m'), ['a', 'c']);
    await t.tap(find.byKey(const Key('exam-option-0')));
    await t.pump();
    expect(c.answerOf('m'), ['c']);
    expect(scoreExam(p, c.answers, spec.defaults).score, 0);
  });
}

Object? tester(WidgetTester t) => t.takeException();
