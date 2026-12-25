// MA-103：运算顺序牌面括号圈住的一段写成整体的 golden 图（决定 0094：截图 = golden）。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/expr_judge.dart';
import 'package:lelexue_math/build/expr_page.dart';
import 'package:material_ui/material_ui.dart';

const _path = 'assets/pep/g3a/data/math-g3-unit02-expr-items.json';

void main() {
  testWidgets('(8+2)×3：括号圈住的一段在牌上写成整体，并玩到结算页', (t) async {
    final items = parseExprItems(File(_path).readAsStringSync());
    final item = items.firstWhere(
      (i) => i.tokens.join() == '8+2×3' && i.parens != null,
    );
    t.view.physicalSize = const Size(900, 1400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(body: ExprPracticePage(items: [item], groupSize: 1)),
      ),
    );
    final p = item.parens!;
    await t.tap(find.byKey(Key('expr-paren-${p.start}-${p.end}')));
    await t.pump();
    expect(find.text('(8 + 2) × 3'), findsWidgets);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/ma103_expr_paren_card.png'),
    );
    await t.tap(find.byKey(const Key('expr-card-0')));
    await t.pump();
    await t.tap(find.byKey(const Key('expr-card-1')));
    await t.pump();
    await t.tap(find.byKey(const Key('expr-run')));
    await t.pump();
    await t.tap(find.byKey(const Key('expr-next')));
    await t.pump();
    expect(find.byKey(const Key('expr-next')), findsNothing);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/ma103_expr_settlement.png'),
    );
  });
}
