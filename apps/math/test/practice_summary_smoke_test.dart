// MA-65：结算页冒烟测试（#4438）。
// 用测试数据玩到结算页，390 与 1280 宽下都能显示结果、不溢出、不空白。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/geometry_judge.dart';
import 'package:lelexue_math/build/geometry_page.dart';
import 'package:lelexue_math/build/net_judge.dart';
import 'package:lelexue_math/build/net_page.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  for (final width in [390.0, 1280.0]) {
    testWidgets('展开图练习 ${width.toInt()} 宽：玩到结算页并显示结果', (t) async {
      t.view.physicalSize = Size(width, width < 600 ? 844 : 900);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final it = parseNetItems(
        File('assets/pep/g3a/data/math-g3-unit01-net-items.json')
            .readAsStringSync(),
      ).firstWhere((i) => !i.foldable);
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(body: NetPracticePage(items: [it])),
        ),
      );
      await t.tap(find.byKey(const Key('net-cannot')));
      await t.pump();
      await t.tap(find.byKey(const Key('net-next')));
      await t.pump();
      expect(t.takeException(), isNull);
      expect(find.byKey(const Key('net-summary')), findsOneWidget);
      expect(find.textContaining('答对 1 / 1'), findsOneWidget);
    });

    testWidgets('线的延伸练习 ${width.toInt()} 宽：玩到结算页并显示结果', (t) async {
      t.view.physicalSize = Size(width, width < 600 ? 844 : 900);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final it = parseGeometryItems(
        File('assets/pep/g3a/data/math-g3-unit05-geometry-items.json')
            .readAsStringSync(),
      ).firstWhere((i) => i.mode == GeometryMode.measure);
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(body: GeometryPracticePage(items: [it])),
        ),
      );
      // 量一量题起始是两端都延伸，要先把两端收回，再点「量一量」。
      await t.tap(find.byKey(const Key('geometry-left')));
      await t.tap(find.byKey(const Key('geometry-right')));
      await t.tap(find.byKey(const Key('geometry-measure')));
      await t.pump();
      await t.tap(find.byKey(const Key('geometry-check')));
      await t.pump();
      await t.tap(find.byKey(const Key('geometry-next')));
      await t.pump();
      expect(t.takeException(), isNull);
      expect(find.byKey(const Key('geometry-summary')), findsOneWidget);
      expect(find.textContaining('答对 1 / 1'), findsOneWidget);
    });
  }
}
