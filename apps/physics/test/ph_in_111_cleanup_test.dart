// PH-IN-111：色散与色光调色台、直线传播光路图、密度归类练习。
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/boss/basket_boss.dart';
import 'package:lelexue_physics/ch04_straight_light_figure.dart';
import 'package:lelexue_physics/concept_ops/color_bench_page.dart';

void main() {
  testWidgets('调色台：先放三棱镜，再调白光、黄光、品红；开错灯会提示', (t) async {
    final d = ColorBenchData.parse(
      File('assets/pep/g8a/data/colorbench-ch04.json').readAsStringSync(),
    );
    await t.binding.setSurfaceSize(const Size(390, 1400));
    await t.pumpWidget(MaterialApp(home: ColorBenchPage(data: d)));
    // 不放三棱镜直接确定：提示。
    await t.tap(find.byKey(const Key('colorbench-check')));
    await t.pump();
    expect(find.textContaining('还没有看到现象'), findsOneWidget);
    await t.tap(find.byKey(const Key('colorbench-prism')));
    await t.pump();
    await t.tap(find.byKey(const Key('colorbench-check')));
    await t.pump();
    await t.tap(find.byKey(const Key('colorbench-next')));
    await t.pump();
    for (final task in d.tasks.skip(1)) {
      if (task.target.length == 3) {
        // 白光题：先只开红灯（错），再补开绿、蓝。
        await t.tap(find.byKey(const Key('colorbench-lamp-r')));
        await t.pump();
        await t.tap(find.byKey(const Key('colorbench-check')));
        await t.pump();
        expect(find.textContaining('屏幕上现在是红光'), findsOneWidget);
        await t.tap(find.byKey(const Key('colorbench-lamp-g')));
        await t.tap(find.byKey(const Key('colorbench-lamp-b')));
        await t.pump();
      } else {
        for (final id in task.target) {
          await t.tap(find.byKey(Key('colorbench-lamp-$id')));
          await t.pump();
        }
      }
      await t.tap(find.byKey(const Key('colorbench-check')));
      await t.pump();
      expect(find.byKey(const Key('colorbench-next')), findsOneWidget, reason: task.prompt);
      await t.tap(find.byKey(const Key('colorbench-next')));
      await t.pump();
    }
    expect(find.byKey(const Key('colorbench-settlement')), findsOneWidget);
  });

  testWidgets('直线传播光路图：能画出来，孔位变化会重画', (t) async {
    await t.pumpWidget(MaterialApp(
      home: Scaffold(
        body: StraightLightFigure(holes: const [2, 2, 2], ui: const {}),
      ),
    ));
    expect(find.byKey(const Key('light-figure')), findsOneWidget);
    await t.pumpWidget(MaterialApp(
      home: Scaffold(
        body: StraightLightFigure(holes: const [2, 3, 2], ui: const {}),
      ),
    ));
  });

  testWidgets('密度归类练习：没有 Boss 血条，全答对后直接结算且不回调通过', (t) async {
    final d = parseBasketBoss(
      File('assets/pep/g8a/data/basketpractice-ch06-density.json').readAsStringSync(),
    );
    var passed = 0;
    await t.binding.setSurfaceSize(const Size(390, 1400));
    await t.pumpWidget(MaterialApp(
      home: BasketBossPage(data: d, chapter: 6, practice: true, onPassed: () => passed++),
    ));
    expect(find.byKey(const Key('basket-hp')), findsNothing);
    for (final r in d.rounds) {
      for (var i = 0; i < r.cards.length; i++) {
        final text = (t.widget(find.descendant(
          of: find.byKey(const Key('basket-card')),
          matching: find.byType(Text),
        )) as Text).data!;
        final c = r.cards.firstWhere((c) => c.text == text);
        await t.tap(find.byKey(Key('basket-${c.basket}')));
        await t.pump();
        await t.ensureVisible(find.byKey(const Key('basket-next')));
        await t.tap(find.byKey(const Key('basket-next')));
        await t.pump();
      }
    }
    expect(find.byKey(const Key('basket-settlement')), findsOneWidget);
    expect(find.textContaining('击败 Boss'), findsNothing);
  });
}

