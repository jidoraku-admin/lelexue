// MA-192 批次 4：新增三步题（运算顺序）与「比 1/3 大」（分块拼分数）的点击/拖放到结算页 + golden 图。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/expr_judge.dart';
import 'package:lelexue_math/build/expr_page.dart';
import 'package:lelexue_math/build/fraction_judge.dart';
import 'package:lelexue_math/build/fraction_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

void main() {
  testWidgets('运算顺序三步题：点三张牌排好，执行后逐步算出，进入结算页', (t) async {
    final item = parseExprItems(
      File('assets/pep/g3a/data/math-g3-unit02-expr-items.json')
          .readAsStringSync(),
    ).firstWhere((i) => i.id.endsWith('.e030'));
    expect(item.order, [0, 1, 2]);
    t.view.physicalSize = const Size(900, 1400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(body: ExprPracticePage(items: [item], groupSize: 1)),
      ),
    );
    // 三张牌，按先后 0、1、2 点（牌面乱序摆放，点的是牌自己的编号）。
    for (final k in item.order) {
      await t.tap(find.byKey(Key('expr-card-$k')));
      await t.pump();
    }
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/ma192_expr_three_step_placed.png'),
    );
    await t.tap(find.byKey(const Key('expr-run')));
    await t.pump();
    expect(find.byKey(const Key('expr-trace-2')), findsOneWidget);
    expect(find.byKey(const Key('expr-next')), findsOneWidget);
    await t.tap(find.byKey(const Key('expr-next')));
    await t.pump();
    expect(find.byKey(const Key('expr-next')), findsNothing);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/ma192_expr_three_step_settlement.png'),
    );
  });

  testWidgets('分块拼分数「比 1/3 大」：只摆 1 块判错，摆 2 块判对，进入结算页', (t) async {
    final item = parseFractionItems(
      File('assets/pep/g3a/data/math-g3-unit06-build-items.json')
          .readAsStringSync(),
    ).firstWhere((i) => i.id.endsWith('.b009'));
    expect(item.mode, FractionMode.greater);
    t.view.physicalSize = const Size(900, 1600);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(body: FractionPracticePage(items: [item])),
      ),
    );
    final engine = t.widget<DragBuildView>(find.byType(DragBuildView)).engine;
    expect(engine.place('s0', 'f-0'), isTrue);
    engine.submit();
    await t.pump();
    expect(
      find.byKey(const Key('fraction-next')),
      findsNothing,
      reason: '1 块不比 1/3 大',
    );
    expect(engine.place('s1', 'f-1'), isTrue);
    await t.pump();
    engine.submit();
    await t.pump();
    expect(find.byKey(const Key('fraction-next')), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/ma192_fraction_greater_third.png'),
    );
    await t.tap(find.byKey(const Key('fraction-next')));
    await t.pump();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/ma192_fraction_settlement.png'),
    );
  });
}
