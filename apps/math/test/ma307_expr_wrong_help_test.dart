// MA-307：运算顺序答错后「回去看讲解」自动滚入可见、在固定栏上方、点得动（360×640 与 1905 宽）。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/expr_judge.dart';
import 'package:lelexue_math/build/expr_page.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  for (final size in [const Size(360, 640), const Size(1905, 840)]) {
    testWidgets(
      '${size.width.toInt()}×${size.height.toInt()} 运算顺序答错：✗、提示、回去看讲解可点',
      (t) async {
        t.view.physicalSize = size;
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        final items =
            parseExprItems(
                  File('assets/pep/g3a/data/math-g3-unit02-expr-items.json')
                      .readAsStringSync(),
                )
                .where(
                  (i) =>
                      i.parens == null && i.operandCount == 3 && i.hint != null,
                )
                .take(1)
                .toList();
        var back = 0;
        await t.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: ExprPracticePage(
                items: items,
                groupSize: 5,
                onBackToLearn: () => back++,
              ),
            ),
          ),
        );
        for (final k in items.first.order.reversed) {
          await t.tap(find.byKey(Key('expr-card-$k')));
          await t.pump();
        }
        await t.tap(find.byKey(const Key('expr-run')));
        await t.pump();
        await t.pumpAndSettle();
        expect(find.textContaining('✗'), findsWidgets);
        expect(find.byKey(const Key('expr-hint')), findsOneWidget);
        // 不手动滚动：按钮自己要在可见区内、在固定栏上方。
        final learn = t.getRect(find.byKey(const Key('expr-learn')));
        final bar = t.getRect(find.byKey(const Key('expr-run')));
        expect(learn.top, greaterThanOrEqualTo(0));
        expect(learn.bottom, lessThanOrEqualTo(bar.top), reason: '被固定栏压住');
        await t.tap(find.byKey(const Key('expr-learn')));
        expect(back, 1);
      },
    );
  }
}
