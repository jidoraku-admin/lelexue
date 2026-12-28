// PH-IN-110：概念关温度计、透镜改成操作式——拖滑块看液柱、把透镜放进光路。
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/concept_ops/lens_bench_page.dart';
import 'package:lelexue_physics/concept_ops/thermo_bench_page.dart';

LensBenchData lens() => LensBenchData.parse(
  File('assets/pep/g8a/data/lensbench-ch05.json').readAsStringSync(),
);
ThermoBenchData thermo() => ThermoBenchData.parse(
  File('assets/pep/g8a/data/thermobench-ch03.json').readAsStringSync(),
);

void main() {
  testWidgets('透镜实验台：放错再换，放对进下一题，全部走完到结算（首次错 1 题）', (t) async {
    final d = lens();
    await t.binding.setSurfaceSize(const Size(390, 1400));
    await t.pumpWidget(MaterialApp(home: LensBenchPage(data: d)));
    for (var i = 0; i < d.tasks.length; i++) {
      final ans = d.tasks[i].answer;
      if (i == 0) {
        // 故意先放凹透镜：给出提示，不进下一题。
        await t.tap(find.byKey(const Key('lensbench-card-concave')));
        await t.pump();
        await t.tap(find.byKey(const Key('lensbench-check')));
        await t.pump();
        expect(find.textContaining('这块不对'), findsOneWidget);
        expect(find.byKey(const Key('lensbench-next')), findsNothing);
      }
      await t.tap(find.byKey(Key('lensbench-card-$ans')));
      await t.pump();
      await t.tap(find.byKey(const Key('lensbench-check')));
      await t.pump();
      expect(find.byKey(const Key('lensbench-next')), findsOneWidget);
      await t.tap(find.byKey(const Key('lensbench-next')));
      await t.pump();
    }
    expect(find.byKey(const Key('lensbench-settlement')), findsOneWidget);
  });

  testWidgets('透镜实验台：拖透镜到光路也能放入', (t) async {
    await t.binding.setSurfaceSize(const Size(390, 1400));
    await t.pumpWidget(MaterialApp(home: LensBenchPage(data: lens())));
    await t.drag(
      find.byKey(const Key('lensbench-card-convex')),
      t.getCenter(find.byKey(const Key('lensbench-beam'))) -
          t.getCenter(find.byKey(const Key('lensbench-card-convex'))),
    );
    await t.pump();
    await t.tap(find.byKey(const Key('lensbench-check')));
    await t.pump();
    expect(
      find.byKey(const Key('lensbench-next')),
      findsOneWidget,
    ); // 第 1 题答案是凸透镜
  });

  testWidgets('温度计：±1 ℃ 精调按钮每次只动 1 ℃', (t) async {
    final d = thermo();
    await t.binding.setSurfaceSize(const Size(390, 1400));
    await t.pumpWidget(MaterialApp(home: ThermoBenchPage(data: d)));
    expect(find.textContaining('20 ℃'), findsWidgets);
    await t.tap(find.byKey(const Key('thermo-plus')));
    await t.pump();
    expect(find.byKey(const Key('thermo-water')), findsOneWidget);
    expect((t.widget<Text>(find.byKey(const Key('thermo-water')))).data, contains('21'));
    await t.tap(find.byKey(const Key('thermo-minus')));
    await t.tap(find.byKey(const Key('thermo-minus')));
    await t.pump();
    expect((t.widget<Text>(find.byKey(const Key('thermo-water')))).data, contains('19'));
  });

  testWidgets('温度计：滑块改水温，调不到目标时提示高低，调对后下一步', (t) async {
    final d = thermo();
    await t.binding.setSurfaceSize(const Size(390, 1400));
    await t.pumpWidget(MaterialApp(home: ThermoBenchPage(data: d)));
    // 第 1 步：水温默认 20 ℃，还没到 60 ℃ 以上，点确定应提示。
    await t.tap(find.byKey(const Key('thermo-check')));
    await t.pump();
    expect(find.textContaining('还要再高一些'), findsOneWidget);
    // 调到 100 ℃：滑块最右。
    final slider = find.byKey(const Key('thermo-slider'));
    await t.drag(slider, const Offset(600, 0));
    await t.pump();
    expect(find.textContaining('110 ℃'), findsOneWidget);
    await t.tap(find.byKey(const Key('thermo-check')));
    await t.pump();
    expect(find.byKey(const Key('thermo-next')), findsOneWidget);
  });

  testWidgets('温度计：微调按钮每次一度，不用拖准滑块', (t) async {
    final d = thermo();
    await t.binding.setSurfaceSize(const Size(390, 1400));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(MaterialApp(home: ThermoBenchPage(data: d)));
    // 默认 20 ℃：加三下是 23 ℃，减一下是 22 ℃。
    for (var i = 0; i < 3; i++) {
      await t.tap(find.byKey(const Key('thermo-plus')));
      await t.pump();
    }
    await t.tap(find.byKey(const Key('thermo-minus')));
    await t.pump();
    expect(find.textContaining('22 ℃'), findsWidgets);
  });

  testWidgets('温度计：走完全部步骤到结算，放法选错再选对', (t) async {
    final d = thermo();
    await t.binding.setSurfaceSize(const Size(390, 1400));
    await t.pumpWidget(MaterialApp(home: ThermoBenchPage(data: d)));
    final slider = find.byKey(const Key('thermo-slider'));
    for (final task in d.tasks) {
      if (task.kind == 'temp') {
        // 先拖到最左 (-20)，再按目标逐格移动不方便：直接用键盘/语义不可用时，
        // 用 tester 按比例拖到目标位置。
        final rect = t.getRect(slider);
        final frac = ((task.lo + task.hi) / 2 - d.min) / (d.max - d.min);
        final target = Offset(
          rect.left + 24 + (rect.width - 48) * frac,
          rect.center.dy,
        );
        await t.tapAt(target);
        await t.pump();
      } else {
        await t.tap(find.byKey(const Key('thermo-pos-top')));
        await t.pump();
        await t.tap(find.byKey(const Key('thermo-check')));
        await t.pump();
        expect(find.textContaining('测到的是空气的温度'), findsOneWidget);
        await t.tap(find.byKey(Key('thermo-pos-${task.answer}')));
        await t.pump();
      }
      await t.tap(find.byKey(const Key('thermo-check')));
      await t.pump();
      expect(
        find.byKey(const Key('thermo-next')),
        findsOneWidget,
        reason: task.prompt,
      );
      await t.tap(find.byKey(const Key('thermo-next')));
      await t.pump();
    }
    expect(find.byKey(const Key('thermo-settlement')), findsOneWidget);
  });

  test('数据校验：温度范围超出量程会报错', () {
    final src = File('assets/pep/g8a/data/thermobench-ch03.json')
        .readAsStringSync()
        .replaceFirst('"hi": 110', '"hi": 999');
    expect(() => ThermoBenchData.parse(src), throwsFormatException);
  });
}
