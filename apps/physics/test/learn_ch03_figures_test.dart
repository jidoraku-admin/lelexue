// 第 3 章学页配图（PH-IN-218）：刻度换算、读数文字、曲线数据、登记与 360 宽布局。
import 'dart:convert';
import 'dart:io';

import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/learn/figures/ch03_boiling.dart';
import 'package:lelexue_physics/learn/figures/ch03_draw.dart';
import 'package:lelexue_physics/learn/figures/ch03_figures.dart';
import 'package:lelexue_physics/learn/figures/ch03_melting.dart';
import 'package:lelexue_physics/learn/figures/ch03_sublimation.dart';
import 'package:lelexue_physics/learn/figures/ch03_thermometer.dart';
import 'package:lelexue_physics/learn/learn_code_figure.dart';
import 'package:lelexue_physics/learn/learn_data.dart';
import 'package:lelexue_physics/learn/learn_page.dart';
import 'package:lelexue_physics/learn/learn_texts.dart';
import 'package:material_ui/material_ui.dart';

const _data = 'assets/pep/g8a/data';

void main() {
  group('温度计刻度', () {
    double y(num t) =>
        scaleY(t, kThermoMin, kThermoMax, kThermoYMin, kThermoYMax);

    test('−20 与 100 在两端，每 1 ℃ 等距，越热越高', () {
      expect(y(-20), kThermoYMin);
      expect(y(100), kThermoYMax);
      final step = (kThermoYMin - kThermoYMax) / 120;
      for (var t = kThermoMin; t < kThermoMax; t++) {
        expect(y(t) - y(t + 1), closeTo(step, 1e-9));
      }
      // 0 到 100 之间正好 100 等份。
      expect(y(0) - y(100), closeTo(step * 100, 1e-9));
    });

    test('数小格的读法与读数一致', () {
      for (var t = kThermoMin; t <= kThermoMax; t++) {
        final s = thermoCount(t).replaceAll('−', '-');
        final base = int.parse(RegExp(r'-?\d+').firstMatch(s)!.group(0)!);
        final m = RegExp(r'数 (\d+) 小格').firstMatch(s);
        final d = m == null ? 0 : int.parse(m.group(1)!);
        expect(base + (s.contains('往下') ? -d : d), t);
        expect(d, lessThanOrEqualTo(5));
      }
      expect(thermoReadLine(-13), contains('−13 ℃（零下 13 摄氏度）'));
      expect(thermoReadLine(0), contains('正对着 0 的刻线'));
    });

    test('冰水混合物 0 ℃，沸水 100 ℃', () {
      expect(kThermoCups.first.$2, 0);
      expect(kThermoCups.last.$2, 100);
    });

    test('视线：俯视偏大，相平准确，仰视偏小', () {
      expect(sightReading(26, eyeUp: 72), closeTo(27, 1e-9));
      expect(sightReading(26, eyeUp: 0), 26);
      expect(sightReading(26, eyeUp: -72), closeTo(25, 1e-9));
    });
  });

  group('体温计', () {
    test('35～42 ℃ 分成 70 小格，等距', () {
      expect(clinicalX(35), kClinicalX35);
      expect(clinicalX(42), closeTo(kClinicalX42, 1e-9));
      for (var v = 350; v < 420; v++) {
        expect(
          clinicalX((v + 1) / 10) - clinicalX(v / 10),
          closeTo((kClinicalX42 - kClinicalX35) / 70, 1e-9),
        );
      }
    });

    test('读数保留一位小数；离开人体读数不变；甩后没有读数', () {
      expect(clinicalReadLine(368), contains('在 36 的刻线往右数 8 小格，读数是 36.8 ℃'));
      expect(clinicalReadLine(420), contains('正对着 42 的刻线，读数是 42.0 ℃'));
      expect(clinicalLine(1, 391), contains('39.1 ℃'));
      expect(clinicalLine(2, 391), isNot(contains('℃')));
    });
  });

  group('曲线', () {
    List<int> temps(List p) => [
      for (final e in p) ((e as List)[1] as num).toInt(),
    ];

    test('熔化曲线与观测关数据相同', () {
      final j = jsonDecode(
        File('$_data/ch03-melting-observation.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      final c = j['curves'] as List;
      expect(temps(c[0]['points'] as List), kHypoCurve);
      expect(temps(c[1]['points'] as List), kWaxCurve);
    });

    test('沸腾曲线与观测关数据相同', () {
      final j = jsonDecode(
        File('$_data/ch03-boiling-observation.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      expect(temps(j['points'] as List), kBoilCurve);
    });

    test('海波有一段温度不变，石蜡一直上升', () {
      expect(kHypoCurve.where((t) => t == kHypoMeltPoint).length, 4);
      for (var i = 1; i < kWaxCurve.length; i++) {
        expect(kWaxCurve[i], greaterThan(kWaxCurve[i - 1]));
      }
      expect(
        [for (var m = 0; m <= 10; m++) hypoState(m)],
        [
          '固态', '固态', '固态', '开始熔化', //
          '正在熔化，温度不变', '正在熔化，温度不变', '刚好化完',
          '液态', '液态', '液态', '液态',
        ],
      );
    });

    test('描点落在格线上', () {
      expect(kHypoFrame.at(0, 30), kHypoFrame.plot.bottomLeft);
      expect(kHypoFrame.at(10, 80), kHypoFrame.plot.topRight);
      final p = kBoilFrame.at(5, 80);
      expect(p.dx, closeTo(kBoilFrame.plot.center.dx, 1e-9));
      expect(p.dy, closeTo(kBoilFrame.plot.center.dy, 1e-9));
    });

    test('沸腾后温度不变；气泡沸腾前越升越小、沸腾时越升越大', () {
      for (var m = 0; m <= 10; m++) {
        expect(isBoiling(m), m >= 5);
        expect(boilLine(m), contains('${kBoilCurve[m]} ℃'));
      }
      expect(
        bubbleRadius(1, boiling: false),
        lessThan(bubbleRadius(0, boiling: false)),
      );
      expect(
        bubbleRadius(1, boiling: true),
        greaterThan(bubbleRadius(0, boiling: true)),
      );
    });
  });

  group('熔点与物态', () {
    test('熔点标尺按刻度落点，状态判断正确', () {
      for (final (_, m) in kLowMelt) {
        final f = (m - kRulerMin) / (kRulerMax - kRulerMin);
        expect(meltRulerY(m), closeTo(232 - 204 * f, 1e-9));
      }
      expect(meltPointLine(-50), '−50 ℃ 时：海波是固态，冰是固态，水银是固态，酒精是液态。');
      expect(meltPointLine(20), '20 ℃ 时：海波是固态，冰是液态，水银是液态，酒精是液态。');
      expect(meltPointLine(0), contains('冰正好在熔点上'));
    });

    test('六种物态变化：吸热三种、放热三种，互逆成对', () {
      final by = {for (final e in kSixChanges) e.$1: e};
      expect(by.length, 6);
      expect(
        {
          for (final e in kSixChanges)
            if (e.$4) e.$1,
        },
        {'熔化', '汽化', '升华'},
      );
      for (final (a, b) in [('熔化', '凝固'), ('汽化', '液化'), ('升华', '凝华')]) {
        expect((by[a]!.$2, by[a]!.$3), (by[b]!.$3, by[b]!.$2));
      }
    });

    test('碘：加热蒸气增多，冷却蒸气减少；樟脑丸越放越小', () {
      for (var s = 0; s < 5; s++) {
        expect(iodineVapor(true, s + 1), greaterThan(iodineVapor(true, s)));
        expect(iodineVapor(false, s + 1), lessThan(iodineVapor(false, s)));
      }
      for (var s = 0; s < 4; s++) {
        expect(camphorRadius(s + 1), lessThan(camphorRadius(s)));
        expect(camphorRadius(s + 1), greaterThan(0));
      }
    });
  });

  test('ch03.json 里的 code: 图都已登记，登记的也都用上', () {
    final used = <String>{};
    for (final l in parseLearnChapter(
      File('assets/pep/g8a/learn/ch03.json').readAsStringSync(),
    )) {
      for (final s in l.screens) {
        if (isCodeFigure(s.figure)) {
          used.add(s.figure!.substring(kCodeFigurePrefix.length));
        }
      }
    }
    expect(used, ch03CodeFigures.keys.toSet());
  });

  for (final name in ch03CodeFigures.keys) {
    testWidgets('$name：360 宽不溢出，整图一句「图：」', (t) async {
      final h = t.ensureSemantics();
      t.view.physicalSize = const Size(360, 1400);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(16),
              child: learnCodeFigure('code:$name'),
            ),
          ),
        ),
      );
      expect(t.takeException(), isNull);
      expect(find.bySemanticsLabel(RegExp('^图：')), findsOneWidget);
      // 控件都点一遍，画面不报错。
      for (var i = 0; i < find.byType(ChoiceChip).evaluate().length; i++) {
        await t.tap(find.byType(ChoiceChip).at(i));
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
      }
      if (find.byType(Slider).evaluate().isNotEmpty) {
        final s = t.widget<Slider>(find.byType(Slider));
        for (final v in [s.min, s.max]) {
          s.onChanged?.call(v);
          await t.pumpAndSettle();
          expect(t.takeException(), isNull);
        }
      }
      h.dispose();
    });
  }

  testWidgets('拖动滑块，读数实时变化且是 liveRegion', (t) async {
    final h = t.ensureSemantics();
    Future<void> check(String fig, String slider, double v, String want) async {
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(child: learnCodeFigure('code:$fig')),
          ),
        ),
      );
      t.widget<Slider>(find.byKey(Key(slider))).onChanged!(v);
      await t.pumpAndSettle();
      expect(find.textContaining(want), findsOneWidget);
      final data = t.getSemantics(find.textContaining(want)).getSemanticsData();
      expect(data.flagsCollection.isLiveRegion, isTrue);
    }

    await check('ch03_thermo_scale', 'ch03-scale-slider', 73, '读数是 73 ℃');
    await check('ch03_melt_curves', 'ch03-curve-slider', 8, '海波 60 ℃，液态');
    await check('ch03_boil_hold', 'ch03-boil-slider', 2, '第 2 分钟：76 ℃');
    await check('ch03_melting_points', 'ch03-mp-slider', -39, '水银正好在熔点上');
    h.dispose();
  });

  testWidgets('体温计：拖动读数变；离开人体后不能再拖，读数保留', (t) async {
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: learnCodeFigure('code:ch03_thermo_use'),
          ),
        ),
      ),
    );
    await t.tap(find.byKey(const Key('ch03-use-2')));
    await t.pumpAndSettle();
    Slider s() =>
        t.widget<Slider>(find.byKey(const Key('ch03-clinical-slider')));
    s().onChanged!(385);
    await t.pumpAndSettle();
    expect(find.textContaining('读数是 38.5 ℃'), findsOneWidget);
    await t.ensureVisible(find.byKey(const Key('ch03-clinical-1')));
    await t.tap(find.byKey(const Key('ch03-clinical-1')));
    await t.pumpAndSettle();
    expect(s().onChanged, isNull);
    expect(find.textContaining('读数是 38.5 ℃'), findsOneWidget);
  });

  testWidgets('学页第 3 章每一屏在 360×640、390×844 不报错', (t) async {
    final texts = parseLearnTexts(
      File('assets/pep/g8a/learn/ui.json').readAsStringSync(),
    );
    final ch = parseLearnChapter(
      File('assets/pep/g8a/learn/ch03.json').readAsStringSync(),
    );
    addTearDown(t.view.reset);
    t.view.devicePixelRatio = 1;
    for (final size in const [Size(360, 640), Size(390, 844)]) {
      t.view.physicalSize = size;
      for (final l in ch) {
        for (var i = 0; i < l.screens.length; i++) {
          await t.pumpWidget(
            MaterialApp(
              home: LearnLessonPage(
                key: ValueKey('${l.lessonId}-$i-$size'),
                title: 't',
                lesson: l,
                texts: texts,
                initialScreen: i,
                simBuilder: (_) => const SizedBox(),
              ),
            ),
          );
          await t.pumpAndSettle();
          expect(t.takeException(), isNull, reason: '${l.lessonId}#$i $size');
          final compactCheck =
              size.height == 640 && l.screens[i].type == LearnScreenType.check;
          if (l.screens[i].figure != null && !compactCheck) {
            expect(
              find.byKey(ValueKey('learn-figure-$i')),
              findsOneWidget,
              reason: '${l.lessonId}#$i',
            );
          }
        }
      }
    }
  });
}
