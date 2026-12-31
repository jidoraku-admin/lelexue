import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/learn/figures/ch01_figures.dart';
import 'package:lelexue_physics/learn/figures/ch01_frame.dart';
import 'package:lelexue_physics/learn/figures/ch01_incline.dart';
import 'package:lelexue_physics/learn/figures/ch01_measure.dart';
import 'package:lelexue_physics/learn/figures/ch01_speed.dart';
import 'package:lelexue_physics/learn/learn_code_figure.dart';
import 'package:material_ui/material_ui.dart';

// PH-IN-218：第 1 章代码配图——刻度、读数、几何关系与 360 宽。
void main() {
  test('分度值：刻线数 = 格数 + 1，整厘米处都有刻线', () {
    expect(rulerCells(1), 100);
    expect(rulerCells(5), 20);
    for (final d in kDivisionsMm) {
      final ticks = rulerTicksMm(d);
      expect(ticks.length, rulerCells(d) + 1);
      expect(ticks.first, 0);
      expect(ticks.last, 100);
      for (var cm = 0; cm <= 10; cm++) {
        expect(ticks, contains(cm * 10));
      }
    }
  });

  test('视线：正对读 5.2 cm，左斜偏大，右斜偏小', () {
    expect(sightHitMm(52), 52);
    expect(sightHitMm(38), closeTo(58, 1e-9));
    expect(sightHitMm(66), closeTo(46, 1e-9));
    expect(sightReadout(52), contains('5.2 cm'));
    expect(sightReadout(38), contains('左边'));
  });

  test('钟面角度与秒表读数', () {
    expect(secondHandDeg(200), 120); // 20 s 指在 4
    expect(minuteHandDeg(60), 6); // 1 min 走 1 小格
    expect(minuteHandDeg(600), 60); // 10 min 指在 2
    expect(hourHandDeg(3600), 30);
    expect(stopwatchText(435), '07:15');
    expect(clockReadout(200), contains('3 min 20 s = 3 × 60 s + 20 s = 200 s'));
  });

  test('平均值', () {
    expect(repeatMeanCm(5), closeTo(60.2, 1e-9));
    expect(repeatReadout(5), contains('= 60.2 cm'));
    expect(repeatReadout(4), contains('≈ 60.2 cm'));
  });

  test('参照物：相对速度的方向与结论', () {
    const f = FrameScene.trainFaster;
    expect(relativeSpeed(f, FrameBody.mine, FrameBody.other), lessThan(0));
    expect(relativeSpeed(f, FrameBody.mine, FrameBody.ground), greaterThan(0));
    for (final s in FrameScene.values) {
      for (final b in FrameBody.values) {
        expect(relativeSpeed(s, b, b), 0);
      }
    }
    expect(frameFigReadout(f, 0), contains('向后'));
    const same = FrameScene.trainSame;
    expect(frameFigReadout(same, 0), contains('运动'));
    expect(frameFigReadout(same, 1), contains('静止'));
    expect(frameFigReadout(same, 2), contains('运动'));
    expect(frameFigReadout(same, 3), contains('静止'));
  });

  test('赛道、匀速、变速、平均速度', () {
    expect(raceMetres((60, 10), 5), 30);
    expect(raceMetres((60, 10), 12), 60);
    expect(uniformMetres(8, 4, 1), 2);
    expect(uniformReadout(5, 10), contains('= 0.5 m/s（= 1.8 km/h）'));
    expect(uniformReadout(5, 3), contains('≈ 1.67 m/s（≈ 6 km/h）'));
    expect(stepLengths(kUniformMarks).toSet().length, 1);
    expect(stepLengths(kVaryingMarks).toSet().length, greaterThan(1));
    expect(kVaryingMarks.last, kUniformMarks.last);
    expect(tripMetres(5), 40);
    expect(tripMetres(10), 45);
    expect(tripReadout(20), contains('= 5 m/s'));
  });

  test('斜面：越滑越快；各段 v = s / t，不是两段速度相加再平均', () {
    expect(inclineMetres(0), 0);
    expect(inclineMetres(3), closeTo(.9, 1e-9));
    var last = 0.0;
    for (var i = 1; i <= 6; i++) {
      final step = inclineMetres(i * .5) - inclineMetres((i - 1) * .5);
      expect(step, greaterThan(last));
      last = step;
    }
    expect(inclineSegment(InclinePart.upper), (.45, 2.1));
    expect(inclineSegment(InclinePart.lower), (.45, .9));
    expect(inclineResult(InclinePart.full), contains('= 0.30 m/s'));
    expect(inclineResult(InclinePart.upper), contains('≈ 0.21 m/s'));
    expect(inclineResult(InclinePart.lower), contains('= 0.50 m/s'));
    expect(inclineFrontCm(InclinePart.upper, 2.1), 45);
  });

  test('ch01.json 用到的 code: 图都已登记，登记的也都用到', () {
    final d = jsonDecode(
      File('assets/pep/g8a/learn/ch01.json').readAsStringSync(),
    );
    final used = {
      for (final l in d['lessons'])
        for (final s in l['screens'])
          if (isCodeFigure(s['figure'] as String?))
            (s['figure'] as String).substring(kCodeFigurePrefix.length),
    };
    expect(used, {...ch01CodeFigures.keys, 'ch01_ruler_read'});
  });

  Future<void> pump(WidgetTester t, String name, {bool still = false}) async {
    t.view.physicalSize = const Size(360, 640);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(
            size: const Size(360, 640),
            disableAnimations: still,
          ),
          child: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: ch01CodeFigures[name]!(),
            ),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
  }

  String text(WidgetTester t, String key) => t
      .widget<Text>(
        find.descendant(of: find.byKey(Key(key)), matching: find.byType(Text)),
      )
      .data!;

  for (final name in ch01CodeFigures.keys) {
    testWidgets('$name：360 宽不溢出，整张图只有一句「图：…」', (t) async {
      final h = t.ensureSemantics();
      await pump(t, name);
      expect(t.takeException(), isNull);
      expect(find.bySemanticsLabel(RegExp('^图：')), findsOneWidget);
      h.dispose();
    });
  }

  testWidgets('拖滑块，读数跟着变', (t) async {
    Future<void> set(String key, double v) async {
      t.widget<Slider>(find.byKey(Key(key))).onChanged!(v);
      await t.pump();
    }

    await pump(t, 'ch01_ruler_scale');
    await set('ruler-scale-slider', 2);
    expect(text(t, 'ruler-scale-readout'), contains('5 mm'));
    await pump(t, 'ch01_sight');
    await set('sight-slider', 66);
    expect(text(t, 'sight-readout'), contains('4.6 cm'));
    await pump(t, 'ch01_clock');
    await set('clock-slider', 435);
    expect(text(t, 'clock-readout'), contains('435 s'));
    await pump(t, 'ch01_race');
    await set('race-slider', .5);
    expect(text(t, 'race-readout'), '第 5 s：红车跑到 30 m；蓝车跑到 20 m。');
  });

  testWidgets('比快慢：先不给结论，点「看结果」才给；换比赛重新猜', (t) async {
    await pump(t, 'ch01_race_choose');
    expect(find.byKey(const Key('race-verdict')), findsNothing);
    await t.ensureVisible(find.byKey(const Key('race-show')));
    await t.tap(find.byKey(const Key('race-show')));
    await t.pump();
    expect(text(t, 'race-verdict'), contains('红车快'));
    await t.ensureVisible(find.byKey(const Key('race-case-2')));
    await t.tap(find.byKey(const Key('race-case-2')));
    await t.pump();
    expect(find.byKey(const Key('race-verdict')), findsNothing);
  });

  testWidgets('放小车：播放后停在挡板处；减少动画时直接到终点', (t) async {
    await pump(t, 'ch01_incline_measure');
    await t.tap(find.byKey(const Key('incline-part-1')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('incline-play')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 1000));
    expect(text(t, 'incline-readout'), contains('秒表 1.0 s'));
    await t.pumpAndSettle();
    expect(text(t, 'incline-readout'), '秒表 2.1 s，车头在 45 cm 处。');
    await pump(t, 'ch01_race', still: true);
    await t.tap(find.byKey(const Key('race-play')));
    await t.pump();
    expect(text(t, 'race-readout'), contains('第 10 s'));
  });
}
