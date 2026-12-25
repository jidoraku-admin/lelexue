// MA-103⑤：分数条拼板——两条标注份数、结果条可点涂（决定 0094：截图 = golden）。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/fraction_ops_judge.dart';
import 'package:lelexue_math/build/fraction_ops_page.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('分数条拼板：第 1 题两条标注份数、涂出结果条', (t) async {
    final items = parseFractionOpsItems(
      File(
        'assets/pep/g3a/data/math-g3-unit06-fraction-ops-items.json',
      ).readAsStringSync(),
    );
    t.view.physicalSize = const Size(900, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(body: FractionOpsPracticePage(items: items)),
      ),
    );
    await t.tap(find.byKey(const Key('fops-result-cell-0')));
    await t.tap(find.byKey(const Key('fops-result-cell-1')));
    await t.pump();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/ma103_fraction_ops_board.png'),
    );
  });
}
