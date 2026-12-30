// S-82-b：考试三页的组件测试（真的点到交卷、结果页、补学回调、换题重考）与 golden。
// 更新基准：flutter test --update-goldens test/exam/exam_pages_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/exam.dart';
import 'package:shared/progress/progress_store.dart';

final _spec = ExamSpec(
  editionId: 't.v1',
  volume: 'a',
  midtermUnitIds: const ['u01'],
  defaults: const ExamDefaults(unitCount: 4),
  units: [
    ExamUnit(unitId: 'u01', title: '第一单元', points: const [
      ExamKnowledgePoint(kpId: 'k1', name: '认识毫米', lessonId: 'l1'),
      ExamKnowledgePoint(kpId: 'k2', name: '认识分米', lessonId: 'l2'),
    ]),
  ],
);

List<ExamQuestion> _bank() => [
      for (final k in ['k1', 'k2'])
        for (var i = 0; i < 8; i++)
          ExamQuestion(
            id: '$k.q$i',
            kpId: k,
            unitId: 'u01',
            kind: 'choice',
            prompt: '题 $k-$i',
            options: const ['甲', '乙'],
            answers: const ['甲'],
            explanation: '因为选甲',
          ),
    ];

Future<void> _size(WidgetTester t, Size s) async {
  t.view.devicePixelRatio = 1;
  await t.binding.setSurfaceSize(s);
  addTearDown(t.view.resetDevicePixelRatio);
  addTearDown(() => t.binding.setSurfaceSize(null));
}

void main() {
  final scope = ExamScope.unit('u01');

  Widget flow(ExamHistoryStore store, List<ExamKnowledgePoint> reviewed,
          {bool unlockAll = false, int stars = 0, List<int>? seeds, VoidCallback? onClose}) {
    var n = 0;
    return MaterialApp(
      home: ExamFlow(
        spec: _spec,
        scope: scope,
        bank: _bank(),
        gate: LessonStarsGate(spec: _spec, starsOf: (_) => stars, unlockAll: unlockAll),
        store: store,
        onReviewLesson: reviewed.add,
        onClose: onClose ?? () {},
        now: () => DateTime.utc(2026, 12, 30),
        newSeed: () => (seeds ?? const [1, 2, 3, 4])[n++],
      ),
    );
  }

  ExamHistoryStore newStore([InMemoryProgressStorage? s]) => ExamHistoryStore(
      storage: s ?? InMemoryProgressStorage(), subject: SubjectCode.math, userId: UserId('u-1'));

  // 选第 idx 个选项并点「下一题」，共 n 题；最后一题点交卷前由调用方处理。
  Future<void> answerAll(WidgetTester t, {required int n, int option = 0, int skipIndex = -1}) async {
    for (var i = 0; i < n; i++) {
      if (i != skipIndex) await t.tap(find.byKey(Key('exam-option-$option')));
      await t.pump();
      if (i < n - 1) {
        await t.tap(find.byKey(const Key('exam-next')));
        await t.pump();
      }
    }
  }

  testWidgets('入口 → 作答（不显示对错）→ 全答交卷 → 结果页满分', (t) async {
    await _size(t, const Size(360, 640));
    final reviewed = <ExamKnowledgePoint>[];
    await t.pumpWidget(flow(newStore(), reviewed, unlockAll: true));
    await t.pumpAndSettle();
    expect(find.text('共 4 题，满分 100 分'), findsOneWidget);
    expect(find.byKey(const Key('exam-not-ready')), findsNothing);
    await t.tap(find.byKey(const Key('exam-start')));
    await t.pumpAndSettle();

    expect(find.text('已答 0 / 4'), findsOneWidget);
    await t.tap(find.byKey(const Key('exam-option-0')));
    await t.pump();
    expect(find.text('已答 1 / 4'), findsOneWidget);
    for (final w in ['正确', '错误', '答对', '答错', '不对']) {
      expect(find.textContaining(w), findsNothing, reason: '作答中不能出现对错提示：$w');
    }
    await t.tap(find.byKey(const Key('exam-next')));
    await t.pump();
    await t.tap(find.byKey(const Key('exam-prev'))); // 可往回翻
    await t.pump();
    expect(find.text('第 1 / 4 题'), findsOneWidget);
    await t.tap(find.byKey(const Key('exam-option-1'))); // 改答案
    await t.pump();
    await t.tap(find.byKey(const Key('exam-option-0')));
    await t.pump();
    await t.tap(find.byKey(const Key('exam-next')));
    await t.pump();
    await answerAll(t, n: 3, option: 0); // 第 2~4 题
    expect(find.byKey(const Key('exam-submit')), findsOneWidget);
    await t.tap(find.byKey(const Key('exam-submit')));
    await t.pumpAndSettle();

    expect(find.byKey(const Key('exam-score')), findsOneWidget);
    expect(find.text('100 分'), findsOneWidget);
    expect(find.text('掌握'), findsOneWidget);
    expect(find.byKey(const Key('exam-retake-unmastered')), findsNothing);
  });

  testWidgets('交卷前列出未答题；回去做 / 仍然交卷；没掌握的知识点有补学回调', (t) async {
    await _size(t, const Size(360, 640));
    final reviewed = <ExamKnowledgePoint>[];
    await t.pumpWidget(flow(newStore(), reviewed, stars: 0));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('exam-not-ready')), findsOneWidget);
    expect(find.text('还有 2 课没学完，先去学更稳；也可以先试试。'), findsOneWidget);
    expect(find.text('先试试'), findsOneWidget);
    await t.tap(find.byKey(const Key('exam-start')));
    await t.pumpAndSettle();

    // 只在中途点「交卷」：第 1 题答了，其余未答。
    await t.tap(find.byKey(const Key('exam-option-0')));
    await t.pump();
    await t.tap(find.byKey(const Key('exam-submit-early')));
    await t.pumpAndSettle();
    expect(find.text('未答：第 2、3、4 题。'), findsOneWidget);
    await t.tap(find.byKey(const Key('exam-back')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('exam-score')), findsNothing);

    await t.tap(find.byKey(const Key('exam-submit-early')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('exam-confirm-submit')));
    await t.pumpAndSettle();

    expect(find.byKey(const Key('exam-score')), findsOneWidget);
    expect(find.text('再巩固'), findsOneWidget);
    // 4 题中只可能对 1 题：至少一个知识点没掌握，且有「回去补学」。
    final reviewBtn = find.textContaining('回去补学');
    expect(reviewBtn, findsWidgets);
    await t.tap(reviewBtn.first);
    await t.pump();
    expect(reviewed, hasLength(1));
    expect(['l1', 'l2'], contains(reviewed.single.lessonId));
    // 每题讲解点开可见自己的答案与正确答案。
    await t.tap(find.byKey(const Key('exam-item-1')));
    await t.pumpAndSettle();
    expect(find.text('你的答案：没答'), findsOneWidget);
    expect(find.text('正确答案：甲'), findsWidgets);
    expect(find.text('因为选甲'), findsWidgets);
  });

  testWidgets('中途退出保存草稿，回来可继续；换题重考与只考没掌握的', (t) async {
    await _size(t, const Size(360, 640));
    final storage = InMemoryProgressStorage();
    final reviewed = <ExamKnowledgePoint>[];
    await t.pumpWidget(flow(newStore(storage), reviewed, unlockAll: true));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('exam-start')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('exam-option-0')));
    await t.pump();
    await t.tap(find.byKey(const Key('exam-next')));
    await t.pump();
    await t.tap(find.byKey(const Key('exam-exit')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('exam-continue')), findsOneWidget);
    await t.tap(find.byKey(const Key('exam-continue')));
    await t.pumpAndSettle();
    expect(find.text('第 2 / 4 题'), findsOneWidget);
    expect(find.text('已答 1 / 4'), findsOneWidget);

    // 全部选「乙」交卷 → 0 分，两个知识点都没掌握。
    await t.tap(find.byKey(const Key('exam-option-1')));
    await t.pump();
    await t.tap(find.byKey(const Key('exam-next')));
    await t.pump();
    await t.tap(find.byKey(const Key('exam-prev')));
    await t.pump();
    await t.tap(find.byKey(const Key('exam-prev')));
    await t.pump();
    await answerAll(t, n: 4, option: 1);
    await t.tap(find.byKey(const Key('exam-submit')));
    await t.pumpAndSettle();
    expect(find.text('0 分'), findsOneWidget);

    // 换题重考：新卷（seed 2），回到作答页第 1 题且未答。
    await t.tap(find.byKey(const Key('exam-retake')));
    await t.pumpAndSettle();
    expect(find.text('第 1 / 4 题'), findsOneWidget);
    expect(find.text('已答 0 / 4'), findsOneWidget);
    await t.tap(find.byKey(const Key('exam-option-0')));
    await t.pump();
    await answerAll(t, n: 4, option: 1);
    await t.tap(find.byKey(const Key('exam-submit')));
    await t.pumpAndSettle();
    // 只考没掌握的。
    await t.tap(find.byKey(const Key('exam-retake-unmastered')));
    await t.pumpAndSettle();
    expect(find.text('第 1 / 4 题'), findsOneWidget);

    // 成绩已保存：关掉再进，入口页显示上次成绩。
    final h = await newStore(storage).load(scope);
    expect(h.attempts.length, 2);
  });

  testWidgets('通用题型：判断、填空、排序、配对，学科 builder 可注入', (t) async {
    await _size(t, const Size(360, 640));
    List<String> got = const [];
    Widget host(ExamQuestion q, {ExamQuestionBuilder? b}) => MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (c, set) => ExamQuestionView(
                question: q,
                given: got,
                builder: b,
                onChanged: (v) => set(() => got = v),
              ),
            ),
          ),
        );
    ExamQuestion mk(String kind, List<String> opts, List<String> ans) => ExamQuestion(
        id: 'x', kpId: 'k', unitId: 'u', kind: kind, prompt: '题', options: opts, answers: ans);

    await t.pumpWidget(host(mk('judge', const [], const ['对'])));
    await t.tap(find.text('对'));
    await t.pump();
    expect(got, ['对']);

    got = const [];
    await t.pumpWidget(host(mk('fill', const [], const ['10'])));
    await t.enterText(find.byKey(const Key('exam-fill')), '10');
    expect(got, ['10']);

    got = const [];
    final order = mk('order', const ['乙', '甲', '丙'], const ['甲乙丙']);
    await t.pumpWidget(host(order));
    await t.tap(find.byKey(const Key('exam-order-1')));
    await t.pump();
    await t.tap(find.byKey(const Key('exam-order-0')));
    await t.pump();
    await t.tap(find.byKey(const Key('exam-order-2')));
    await t.pump();
    expect(got, ['甲乙丙']);
    expect(isAnswerCorrect(order, got), isTrue);

    got = const [];
    final match = mk('match', const ['1|一', '2|二'], const ['1|一', '2|二']);
    await t.pumpWidget(host(match));
    await t.tap(find.byKey(const Key('exam-match-0')));
    await t.pumpAndSettle();
    await t.tap(find.text('一').last);
    await t.pumpAndSettle();
    expect(got, ['1|一']);

    got = const [];
    await t.pumpWidget(host(mk('chem-balance', const [], const ['x']),
        b: (c, q, g, on) => q.kind == 'chem-balance' ? TextButton(onPressed: () => on(['x']), child: const Text('配平')) : null));
    await t.tap(find.text('配平'));
    expect(got, ['x']);
  });

  for (final s in [const Size(360, 640), const Size(1280, 900)]) {
    final w = s.width.toInt();
    testWidgets('golden 入口/作答/结果 $w', (t) async {
      await _size(t, s);
      final spec = _spec;
      final paper = composeExam(spec: spec, scope: scope, bank: _bank(), seed: 1);
      final answers = {for (final q in paper.questions.take(2)) q.id: const ['甲']};
      final result = scoreExam(paper, answers, spec.defaults);
      final key = GlobalKey();
      Widget wrap(Widget c) => MaterialApp(debugShowCheckedModeBanner: false, home: RepaintBoundary(key: key, child: c));

      await t.pumpWidget(wrap(ExamIntroPage(
        spec: spec,
        scope: scope,
        readiness: const ExamReadiness(ready: false, remainingLessons: 2),
        questionCount: 4,
        onStart: () {},
        onClose: () {},
      )));
      await expectLater(find.byKey(key), matchesGoldenFile('goldens/exam_intro_$w.png'));

      await t.pumpWidget(wrap(ExamPaperPage(
          spec: spec, paper: paper, onSubmit: (_) {}, onExit: () {}, initialAnswers: {paper.questions.first.id: const ['甲']})));
      await expectLater(find.byKey(key), matchesGoldenFile('goldens/exam_paper_$w.png'));

      await t.pumpWidget(wrap(ExamResultPage(
          spec: spec,
          paper: paper,
          result: result,
          onReview: (_) {},
          onRetake: () {},
          onRetakeUnmastered: () {},
          onClose: () {})));
      await expectLater(find.byKey(key), matchesGoldenFile('goldens/exam_result_$w.png'));
      expect(t.takeException(), isNull);
    });
  }
}
