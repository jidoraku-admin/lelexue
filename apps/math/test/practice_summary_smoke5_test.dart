// MA-65：结算页冒烟测试第五批（#4438）。
// 算式拆解台、数位竖式十换一：玩到结算页，390 与 1280 宽下显示结果、不溢出、不空白。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/expr_judge.dart';
import 'package:lelexue_math/build/expr_page.dart';
import 'package:lelexue_math/build/place_value_judge.dart';
import 'package:lelexue_math/build/place_value_page.dart';
import 'package:material_ui/material_ui.dart';

String _data(String name) =>
    File('assets/pep/g3a/data/math-g3-$name.json').readAsStringSync();

void main() {
  final expr = parseExprItems(_data('unit02-expr-items')).first;
  final pv = parsePlaceValueItems(_data('unit04-place-value-items')).first;

  Future<void> tapKey(WidgetTester t, String k) async {
    final f = find.byKey(Key(k));
    await t.ensureVisible(f);
    await t.tap(f);
    await t.pump();
  }

  Future<void> toSummary(WidgetTester t, String p) async {
    await tapKey(t, '$p-next');
    expect(t.takeException(), isNull);
    expect(find.byKey(Key('$p-summary')), findsOneWidget);
    expect(find.textContaining('答对 1 / 1'), findsOneWidget);
  }

  for (final width in [390.0, 1280.0]) {
    void setView(WidgetTester t) {
      t.view.physicalSize = Size(width, width < 600 ? 844 : 900);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
    }

    testWidgets('算式拆解台 ${width.toInt()} 宽：玩到结算页并显示结果', (t) async {
      setView(t);
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(body: ExprPracticePage(items: [expr])),
        ),
      );
      final p = expr.parens;
      if (expr.askParens && p != null) {
        await tapKey(t, 'expr-paren-${p.start}-${p.end}');
      }
      for (final k in expr.order) {
        await tapKey(t, 'expr-card-$k');
      }
      await tapKey(t, 'expr-run');
      await toSummary(t, 'expr');
    });

    testWidgets('数位竖式 ${width.toInt()} 宽：玩到结算页并显示结果', (t) async {
      setView(t);
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(body: PlaceValuePracticePage(items: [pv])),
        ),
      );
      final count = <int, int>{};
      for (var p = 0; p < pv.blocksPerPlace.length; p++) {
        if (pv.blocksPerPlace[p] == 0) continue;
        for (var g = 0; g < pv.multiplier; g++) {
          await tapKey(t, 'pv-group-$p');
          count[p] = (count[p] ?? 0) + pv.blocksPerPlace[p];
        }
      }
      for (var p = 0; p < placeValueMaxPlaces - 1; p++) {
        while ((count[p] ?? 0) >= 10) {
          await tapKey(t, 'pv-ten-$p');
          count[p] = count[p]! - 10;
          count[p + 1] = (count[p + 1] ?? 0) + 1;
        }
      }
      await tapKey(t, 'pv-check');
      await toSummary(t, 'place-value');
    });
  }
}
