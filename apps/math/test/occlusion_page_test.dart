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

  testWidgets('搭最少块数：搭错只说方向，不泄露数字；搭对出现下一题', (t) async {
    t.view.physicalSize = const Size(900, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final more = parseOcclusionItems(
      File('assets/pep/g3a/data/math-g3-unit01-occlusion-more-items.json')
          .readAsStringSync(),
    );
    final item = more.firstWhere((i) => i.goal == OcclusionGoal.minBlocks);
    final tracker = MasteryTracker();
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: OcclusionPracticePage(items: [item], tracker: tracker),
        ),
      ),
    );
    expect(find.byKey(const Key('occlusion-stack')), findsOneWidget);
    expect(find.byKey(const Key('occlusion-next')), findsNothing);

    Future<void> tapCell(int r, int c, int times) async {
      for (var i = 0; i < times; i++) {
        await t.tap(find.byKey(Key('occlusion-cell-$r-$c')));
        await t.pump();
      }
    }

    Future<void> check() async {
      await t.tap(find.byKey(const Key('occlusion-check')));
      await t.pump();
    }

    await check(); // 空盘
    expect(find.textContaining('再试试'), findsOneWidget);
    expect(find.textContaining('${item.targetBlocks}'), findsNothing);

    // 找到一组满足视图且块数 = 目标的摆法：从枚举里搜。
    final want = _solve(item);
    for (var r = 0; r < 3; r++) {
      for (var c = 0; c < 3; c++) {
        await tapCell(r, c, want[r][c]);
      }
    }
    expect(find.byKey(const Key('occlusion-total')), findsOneWidget);
    await check();
    expect(find.textContaining('搭对啦'), findsOneWidget);
    expect(find.byKey(const Key('occlusion-next')), findsOneWidget);
    expect(tracker.attemptsOf(item.knowledgePointId), 1);
    expect(tracker.correctOf(item.knowledgePointId), 0); // 第一次是空盘，答错
  });

  testWidgets('搭最多：视图对但块数不够，提示块数', (t) async {
    t.view.physicalSize = const Size(900, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final more = parseOcclusionItems(
      File('assets/pep/g3a/data/math-g3-unit01-occlusion-more-items.json')
          .readAsStringSync(),
    );
    final item = more.firstWhere((i) => i.goal == OcclusionGoal.maxBlocks);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(body: OcclusionPracticePage(items: [item])),
      ),
    );
    final min = _solve(
      OcclusionItem(
        id: item.id,
        knowledgePointId: item.knowledgePointId,
        prompt: '',
        heights: const [],
        goal: OcclusionGoal.minBlocks,
        frontView: item.frontView,
        leftView: item.leftView,
        targetBlocks: blockRange(item.frontView!, item.leftView!)!.min,
      ),
    );
    for (var r = 0; r < 3; r++) {
      for (var c = 0; c < 3; c++) {
        for (var i = 0; i < min[r][c]; i++) {
          await t.tap(find.byKey(Key('occlusion-cell-$r-$c')));
          await t.pump();
        }
      }
    }
    await t.tap(find.byKey(const Key('occlusion-check')));
    await t.pump();
    expect(find.textContaining('块数'), findsWidgets);
    expect(find.byKey(const Key('occlusion-next')), findsNothing);
  });

  testWidgets('不累：页面树里没有倒计时、排名', (t) async {
    final more = parseOcclusionItems(
      File('assets/pep/g3a/data/math-g3-unit01-occlusion-more-items.json')
          .readAsStringSync(),
    );
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(body: OcclusionPracticePage(items: more)),
      ),
    );
    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(find.textContaining('排名'), findsNothing);
    expect(find.textContaining('快点'), findsNothing);
    expect(find.textContaining('倒计时'), findsNothing);
  });
}

/// 测试用求解：枚举满足两个视图且块数 = 目标的一个摆法。
List<List<int>> _solve(OcclusionItem item) {
  final h = List<int>.filled(9, 0);
  List<List<int>>? found;
  void walk(int i) {
    if (found != null) return;
    if (i == 9) {
      final g = [for (var r = 0; r < 3; r++) h.sublist(r * 3, r * 3 + 3)];
      if (judgeStack(item, g).correct) {
        found = [
          for (final r in g) [...r],
        ];
      }
      return;
    }
    final cap = [
      item.frontView![i % 3],
      item.leftView![i ~/ 3],
    ].reduce((a, b) => a < b ? a : b);
    for (var v = 0; v <= cap; v++) {
      h[i] = v;
      walk(i + 1);
    }
  }

  walk(0);
  return found!;
}
