// E1～E4 选择题实验页：入口已不再单列（C-IN-109），页面代码还在，这里在两种屏幕下把每页
// 全部题走完：每题先点错一个，确认出现讲解，再点对，进下一题，最后走到结果页。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/chemistry_assets.dart';
import 'package:lelexue_chemistry/content/e1_question_loader.dart';
import 'package:lelexue_chemistry/content/e3_question_loader.dart';
import 'package:lelexue_chemistry/content/question.dart';
import 'package:lelexue_chemistry/scoring/chemistry_scoring.dart';
import 'package:lelexue_chemistry/slices/e1_collect_method/e1_page.dart';
import 'package:lelexue_chemistry/slices/e2_h2o2_oxygen/e2_page.dart';
import 'package:lelexue_chemistry/slices/e3_oxygen_test/e3_page.dart';
import 'package:lelexue_chemistry/slices/e4_charcoal_iron/e4_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';

const _sizes = <String, Size>{
  '宽屏 1905×840': Size(1905, 840),
  '手机 360×640': Size(360, 640),
};

void main() {
  for (final e in _sizes.entries) {
    testWidgets('E1～E4 全部题走到结果 · ${e.key}', (t) async {
      t.view.physicalSize = e.value;
      t.view.devicePixelRatio = 1.0;
      addTearDown(t.view.reset);
      final sets = <String, List<Question>>{};
      await t.runAsync(() async {
        sets['E1'] = await loadE1Questions(chemistryBundle);
        sets['E2'] = (await loadE2Questions()).questions;
        sets['E3'] = await loadE3Questions(chemistryBundle);
        sets['E4'] = (await loadE4Questions()).questions;
      });
      final pages = <String, Widget Function(ChemistryScoring)>{
        'E1': (s) => E1Page(scoring: s),
        'E2': (s) => E2Page(scoring: s),
        'E3': (s) => E3Page(scoring: s),
        'E4': (s) => E4Page(scoring: s),
      };
      for (final name in pages.keys) {
        final qs = sets[name]!;
        expect(qs, isNotEmpty, reason: '$name 没有题');
        await t.pumpWidget(
          MaterialApp(
            key: UniqueKey(),
            home: pages[name]!(ChemistryScoring(userId: UserId('u'))),
          ),
        );
        for (var k = 0; k < 20; k++) {
          await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)),
          );
          await t.pump(const Duration(milliseconds: 50));
          if (find.text(qs.first.prompt).evaluate().isNotEmpty) break;
        }
        for (final q in qs) {
          expect(find.text(q.prompt), findsOneWidget, reason: '$name ${q.id}');
          final wrong = (q.answerIndex + 1) % q.options.length;
          final w = find.text(q.options[wrong]);
          await t.ensureVisible(w.first);
          await t.pumpAndSettle();
          await t.tap(w.first);
          await t.pump();
          expect(
            find.textContaining(q.explanation),
            findsWidgets,
            reason: '$name ${q.id} 答错后应有讲解',
          );
          final next = find.text(q == qs.last ? '查看结果' : '下一题');
          await t.ensureVisible(next);
          await t.tap(next);
          await t.pump();
        }
        expect(
          find.textContaining('一次答对'),
          findsWidgets,
          reason: '$name 应走到结果',
        );
      }
    });
  }
}
