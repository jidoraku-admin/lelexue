// MA-202：期中（30 题）、期末（40 题）开考页、作答页、结果页 golden，窄屏 360×640 与宽屏 1280×800。
// 固定随机种子，作答前 3/4 按标准答案、其余故意答错，画面稳定。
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
  for (final size in [const Size(360, 640), const Size(1280, 800)]) {
    final tag = size.width.toInt();
    for (final c in [
      (ExamScope.midterm(), 30, '期中考试', 'midterm'),
      (ExamScope.final_(), 40, '期末考试', 'final'),
    ]) {
      testWidgets('${c.$3} 开考页、作答页、结果页 golden $tag', (t) async {
        await t.binding.setSurfaceSize(size);
        addTearDown(() => t.binding.setSurfaceSize(null));
        final loaded = await t.runAsync(() async {
          final spec = await loadMathExamSpec(_read);
          final bank = await loadMathExamBank([1, 2, 3, 4, 5, 6, 7], _read, (n) => unitSpecFor(n)?.dataFile);
          return (spec, bank);
        }) as (ExamSpec, List<ExamQuestion>);
        final (spec, bank) = loaded;
        await t.pumpWidget(MaterialApp(
          theme: UiTokens.theme(),
          home: MathExamFlow(
            scope: c.$1, title: c.$3, spec: spec, bank: bank,
            userId: UserId('stu-1'), storage: InMemoryProgressStorage(),
            readiness: const ExamReadiness(ready: true, remainingLessons: 0),
            onStudyLesson: (_) {}, onExit: () {},
            seedOf: () => 10, nowIso: () => '2026-12-31T00:00:00Z',
          ),
        ));
        await t.pumpAndSettle();
        await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/math_${c.$4}_exam_intro_$tag.png'));

        await t.tap(find.byKey(const Key('exam-start')));
        await t.pumpAndSettle();
        await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/math_${c.$4}_exam_paper_$tag.png'));

        final paper = composeExam(
          spec: spec, scope: c.$1, bank: bank, seed: 10,
          history: const ExamComposeHistory(),
        );
        final n = c.$2;
        for (var i = 0; i < n; i++) {
          final q = paper.questions[i];
          final want = i < n * 3 ~/ 4 ? q.answers.single : q.options.firstWhere((o) => o != q.answers.single);
          await t.tap(find.text(want));
          await t.pump();
          if (i < n - 1) {
            await t.tap(find.byKey(const Key('exam-next')));
            await t.pumpAndSettle();
          }
        }
        await t.tap(find.byKey(const Key('exam-submit')).first);
        await t.pumpAndSettle();
        await t.tap(find.byKey(const Key('exam-confirm-submit')));
        await t.pumpAndSettle();
        await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/math_${c.$4}_exam_result_$tag.png'));
      });
    }
  }
}
