// MA-13 B3：找出被挡住的方块练习页（#3）。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/block_scene.dart';
import 'package:lelexue_math/build/occlusion_judge.dart';
import 'package:lelexue_math/build/occlusion_page.dart';
import 'package:lelexue_math/mastery/mastery_tracker.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('先标错、再漏标、最后答对；只记第一次作答，不显示答案', (t) async {
    t.view.physicalSize = const Size(900, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final items = parseOcclusionItems(
      File('assets/pep/g3a/data/math-g3-unit01-occlusion-items.json')
          .readAsStringSync(),
    );
    final tracker = MasteryTracker();
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: OcclusionPracticePage(items: [items.first], tracker: tracker),
        ),
      ),
    );
    // b013：heights [[0,1,0],[0,0,0],[0,2,0]]，被挡住的是 r0c1l1。
    // 在拉开的那一排立体图上点该块的正面。
    Future<void> tapBlock(int r, int c, int l) async {
      final row = find.byKey(Key('occlusion-row-$r'));
      final scene = t.widget<BlockScene>(row);
      await t.tapAt(t.getTopLeft(row) + scene.frontCenterOf(BlockPos(r, c, l)));
      await t.pump();
    }

    Future<void> check() async {
      await t.tap(find.byKey(const Key('occlusion-check')));
      await t.pump();
    }

    await tapBlock(2, 1, 2); // 标错
    await check();
    expect(find.textContaining('标错了'), findsOneWidget);
    await tapBlock(2, 1, 2); // 取消
    await check();
    expect(find.textContaining('没找到'), findsOneWidget);
    expect(find.byKey(const Key('occlusion-next')), findsNothing);
    await tapBlock(0, 1, 1);
    await check();
    expect(find.textContaining('找对啦'), findsOneWidget);
    expect(tracker.attemptsOf('math.g3.v1.u01.k005'), 1);
    expect(tracker.correctOf('math.g3.v1.u01.k005'), 0);
    await t.tap(find.byKey(const Key('occlusion-next')));
    await t.pump();
    expect(find.byKey(const Key('occlusion-summary')), findsOneWidget);
  });

  testWidgets('整堆积木画成立体图，三排拉开后每块都能点到', (t) async {
    t.view.physicalSize = const Size(900, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final items = parseOcclusionItems(
      File('assets/pep/g3a/data/math-g3-unit01-occlusion-items.json')
          .readAsStringSync(),
    );
    for (final item in items) {
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(body: OcclusionPracticePage(items: [item])),
        ),
      );
      expect(find.byKey(const Key('occlusion-scene')), findsOneWidget);
      for (var r = 0; r < 3; r++) {
        final scene = t.widget<BlockScene>(find.byKey(Key('occlusion-row-$r')));
        for (final b in scene.paintOrder) {
          expect(
            scene.hitTestBlock(scene.frontCenterOf(b)),
            b,
            reason:
                '${item.id} 的 ${occlusionCellId(b.row, b.col, b.level)} 点不到',
          );
        }
      }
    }
  });
}
