// MA-170：360×640 下 expr 换题后滚动容器重建，滚动位置回到顶部，语义树与画面对齐。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/expr_judge.dart';
import 'package:lelexue_math/build/expr_page.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('360×640 expr 换题后滚回顶部，题号推进', (t) async {
    t.view.physicalSize = const Size(360, 640);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final items = parseExprItems(
      File('assets/pep/g3a/data/math-g3-unit02-expr-items.json')
          .readAsStringSync(),
    ).where((i) => i.parens == null && i.operandCount == 3).take(2).toList();
    await t.pumpWidget(MaterialApp(
      home: Scaffold(body: ExprPracticePage(items: items, groupSize: 5)),
    ));
    for (final k in items.first.order) {
      await t.tap(find.byKey(Key('expr-card-$k')));
      await t.pump();
    }
    await t.tap(find.byKey(const Key('expr-run')));
    await t.pump();
    await t.ensureVisible(find.byKey(const Key('expr-next')));
    await t.tap(find.byKey(const Key('expr-next')));
    await t.pump();
    expect(find.textContaining('第 2 / 2 题'), findsOneWidget);
    final pos = t
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position
        .pixels;
    expect(pos, 0);
  });
}
