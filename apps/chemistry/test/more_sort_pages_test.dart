import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/sort_loader.dart';
import 'package:lelexue_chemistry/scoring/chemistry_scoring.dart';
import 'package:lelexue_chemistry/slices/f02_sort/sort_page.dart';
import 'package:shared/core/core.dart';

/// 其余单元的步骤排序题：按标准答案摆好后点「检查」，都要进入结算页。
void main() {
  final qs = parseSortQuestions(
    File('assets/rj/g9a/data/chemistry_more_sort.json').readAsStringSync(),
  );
  for (final q in qs) {
    testWidgets('${q.title}：摆对后点检查进入结算', (tester) async {
      tester.view.physicalSize = const Size(390, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: SortPage(
            scoring: ChemistryScoring(
              userId: UserId('u'),
              reviewInterval: const Duration(days: 1),
            ),
            question: q,
          ),
        ),
      );
      if (find.text('我读完了').evaluate().isNotEmpty) {
        await tester.tap(find.text('我读完了'));
        await tester.pump();
      }
      final label = {for (final i in q.items) i.id: i.label};
      final ids = q.expectedOrder;
      for (var i = 0; i < ids.length; i++) {
        final ys = {
          for (final id in ids) id: tester.getCenter(find.text(label[id]!)).dy,
        };
        final cur = ids.toList()..sort((a, b) => ys[a]!.compareTo(ys[b]!));
        if (cur.indexOf(ids[i]) != i) {
          await tester.tap(find.text(label[ids[i]]!));
          await tester.pump();
          await tester.tap(find.text(label[cur[i]]!));
          await tester.pump();
        }
      }
      await tester.tap(find.text('检查'));
      await tester.pump();
      expect(find.byKey(const Key('chem-settlement')), findsOneWidget);
    });
  }
}
