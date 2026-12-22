// MA-65：结算页冒烟测试（#4438）。
// 用测试数据玩到结算页，390 与 1280 宽下都能显示结果、不溢出、不空白。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/geometry_judge.dart';
import 'package:lelexue_math/build/geometry_page.dart';
import 'package:lelexue_math/build/net_judge.dart';
import 'package:lelexue_math/build/net_page.dart';
import 'package:lelexue_math/build/occlusion_judge.dart';
import 'package:lelexue_math/build/occlusion_page.dart';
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
        MaterialApp(home: Scaffold(body: NetPracticePage(items: [it]))),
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
      ).firstWhere((i) => i.targetKind == LineKind.segment);
      await t.pumpWidget(
        MaterialApp(home: Scaffold(body: GeometryPracticePage(items: [it]))),
      );
      await t.tap(find.byKey(const Key('geometry-check')));
      await t.pump();
      await t.tap(find.byKey(const Key('geometry-next')));
      await t.pump();
      expect(t.takeException(), isNull);
      expect(find.byKey(const Key('geometry-summary')), findsOneWidget);
      expect(find.textContaining('答对 1 / 1'), findsOneWidget);
    });

    testWidgets('找方块（最少块数）${width.toInt()} 宽：玩到结算页并显示结果', (t) async {
      t.view.physicalSize = Size(width, width < 600 ? 844 : 900);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      const it = OcclusionItem(
        id: 'smoke',
        knowledgePointId: 'math.g3.v1.u01.k005',
        prompt: '最少用几块？',
        heights: [],
        goal: OcclusionGoal.minBlocks,
        frontView: [1, 1, 1],
        leftView: [1, 1, 1],
        targetBlocks: 3,
      );
      await t.pumpWidget(
        MaterialApp(home: Scaffold(body: OcclusionPracticePage(items: [it]))),
      );
      for (var i = 0; i < 3; i++) {
        final cell = find.byKey(Key('occlusion-cell-$i-$i'));
        await t.ensureVisible(cell);
        await t.tap(cell);
        await t.pump();
      }
      await t.ensureVisible(find.byKey(const Key('occlusion-check')));
      await t.tap(find.byKey(const Key('occlusion-check')));
      await t.pump();
      await t.ensureVisible(find.byKey(const Key('occlusion-next')));
      await t.tap(find.byKey(const Key('occlusion-next')));
      await t.pump();
      expect(t.takeException(), isNull);
      expect(find.byKey(const Key('occlusion-summary')), findsOneWidget);
      expect(find.text('找方块练习完成！'), findsOneWidget);
    });
  }
}
