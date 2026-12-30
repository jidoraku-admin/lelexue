// 数学考试：每个范围（7 个单元、期中、期末）从题库按题目编号取标准答案，整场点完，必须 100 分。
// 目的：证明「全答对就是满分」在真实题库、真实页面上成立（不靠匹配题干文字）。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/exam/math_exam_data.dart';
import 'package:lelexue_math/exam/math_exam_flow.dart';
import 'package:lelexue_math/units/unit_manifest.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/exam.dart';
import 'package:shared/progress/progress_store.dart';
import 'package:shared/widgets/ui_kit.dart';

Future<String> _read(String f) async => File(f).readAsStringSync();

void main() {
  final cases = <(ExamScope, int?, String, int)>[
    for (var n = 1; n <= 7; n++) (ExamScope.unit('u0$n'), n, '第 $n 单元 单元测试', 20),
    (ExamScope.midterm(), null, '期中考试', 30),
    (ExamScope.final_(), null, '期末考试', 40),
  ];
  for (final c in cases) {
    testWidgets('${c.$3}：${c.$4} 题全按标准答案作答 → 100 分，没有薄弱点', (t) async {
      await t.binding.setSurfaceSize(const Size(1280, 800));
      addTearDown(() => t.binding.setSurfaceSize(null));
      final spec = await t.runAsync(() => loadMathExamSpec(_read)) as ExamSpec;
      final bank = await t.runAsync(
        () => loadMathExamBank([1, 2, 3, 4, 5, 6, 7], _read, (n) => unitSpecFor(n)?.dataFile),
      ) as List<ExamQuestion>;
      final storage = InMemoryProgressStorage();
      const seed = 7;
      await t.pumpWidget(MaterialApp(
        theme: UiTokens.theme(),
        home: MathExamFlow(
          unitNo: c.$2, scope: c.$1, title: c.$3, spec: spec, bank: bank,
          userId: UserId('stu-full'), storage: storage,
          readiness: const ExamReadiness(ready: true, remainingLessons: 0),
          onStudyLesson: (_) {}, onExit: () {},
          seedOf: () => seed, nowIso: () => '2026-12-30T00:00:00Z',
        ),
      ));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('exam-start')));
      await t.pumpAndSettle();

      final paper = composeExam(spec: spec, scope: c.$1, bank: bank, seed: seed, history: const ExamComposeHistory());
      expect(paper.questions.length, c.$4);
      for (var i = 0; i < c.$4; i++) {
        final q = paper.questions[i];
        expect(find.text(q.prompt), findsOneWidget, reason: '第 ${i + 1} 题 ${q.id}');
        await t.tap(find.text(q.answers.single));
        await t.pump();
        if (i < c.$4 - 1) {
          await t.tap(find.byKey(const Key('exam-next')));
          await t.pumpAndSettle();
        }
      }
      await t.tap(find.byKey(const Key('exam-submit')).first);
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('exam-confirm-submit')));
      await t.pumpAndSettle();

      expect(find.text('100 分'), findsOneWidget);
      final h = await ExamHistoryStore(storage: storage, subject: SubjectCode.math, userId: UserId('stu-full')).load(c.$1);
      expect(h.attempts.single.score, 100);
      expect(find.text('回去补学'), findsNothing);
    });
  }
}
