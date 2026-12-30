import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/learn/figures/ch06_balance.dart';
import 'package:lelexue_physics/learn/figures/ch06_cylinder.dart';
import 'package:lelexue_physics/learn/figures/ch06_density.dart';
import 'package:lelexue_physics/learn/figures/ch06_figures.dart';
import 'package:lelexue_physics/learn/learn_code_figure.dart';
import 'package:lelexue_physics/learn/learn_data.dart';
import 'package:lelexue_physics/learn/learn_page.dart';
import 'package:lelexue_physics/learn/learn_texts.dart';
import 'package:material_ui/material_ui.dart';

// PH-IN-218：第 6 章代码配图。刻度、读数、几何关系逐条算准；360 宽不溢出。
void main() {
  final lessons = parseLearnChapter(
    File('assets/pep/g8a/learn/ch06.json').readAsStringSync(),
  );

  group('天平', () {
    test('游码：25 小格等距，刻线位置与读数互逆', () {
      for (var t = 0; t <= kRiderMax; t += kRiderStep) {
        final x = riderX(t, left: 18, width: 280);
        expect(x, closeTo(18 + (t ~/ 2) * 280 / 25, 1e-9));
        expect(riderReadAt(x, left: 18, width: 280), t);
      }
    });

    test('左盘物体质量 = 右盘砝码 + 游码', () {
      expect(balanceReading(weightsG: 60, riderTenths: 24), 624);
      final ok = balanceReadLine(
        objectTenths: 624,
        weightsG: 60,
        riderTenths: 24,
      );
      expect(ok, contains('60 g + 2.4 g = 62.4 g'));
      expect(
        balanceReadLine(objectTenths: 624, weightsG: 60, riderTenths: 22),
        contains('指针偏左'),
      );
      expect(
        balanceReadLine(objectTenths: 624, weightsG: 60, riderTenths: 26),
        contains('指针偏右'),
      );
    });

    test('只有相等才平衡；左重为正，差得越多偏得越多', () {
      expect(trayAngle(0), 0);
      expect(trayAngle(2), greaterThan(0));
      expect(trayAngle(-2), -trayAngle(2));
      expect(trayAngle(100), greaterThan(trayAngle(2)));
      expect(trayAngle(9999), closeTo(0.14, 1e-9));
    });

    test('平衡螺母向指针偏向的反方向调', () {
      expect(levelLine(1), contains('向右调'));
      expect(levelLine(-1), contains('向左调'));
      expect(levelLine(0), contains('调平了'));
    });

    test('千克换算', () {
      expect(kilogramLine(10), '1.0 kg = 1000 g');
      expect(kilogramLine(15), '1.5 kg = 1500 g');
    });
  });

  group('量筒', () {
    test('凹液面最低处与刻线互逆', () {
      for (var v = 0; v <= kCylinderMax; v++) {
        expect(cylinderMlAt(cylinderY(v, 240), 240), closeTo(v, 1e-9));
      }
    });

    test('石块按量筒同一比例画：体积、浸没都对得上', () {
      final cm = kCylinderPxPerCm;
      final area = math.pi / 4 * math.pow(kCylinderWidth / cm, 2);
      expect(area * kCylinderPxPerMl / cm, closeTo(1, 1e-9)); // 每格 1 cm³
      for (var v = 4; v <= 12; v++) {
        final a = kStoneWidth / cm, b = stoneHeight(v) / cm;
        expect(math.pi / 6 * a * a * b, closeTo(v, 1e-9));
        expect(stoneHeight(v), lessThan((30 + v) * kCylinderPxPerMl - 5));
      }
    });

    test('放入前后读数相减', () {
      expect(stoneVolume(30, 38), 8);
      expect(displacementLine(30, 8), contains('V2 − V1 = 8 mL = 8 cm³'));
      expect(displacementLine(30, 8, ask: true), isNot(contains('−')));
    });

    test('平视准确，俯视偏大，仰视偏小', () {
      double r(double up) =>
          sightReading(ml: 30, eyeAbovePx: up, wallDx: 22, eyeDx: 170);
      expect(r(0), 30);
      expect(r(56), greaterThan(30));
      expect(r(-56), lessThan(30));
    });
  });

  group('密度', () {
    test('m-V 三点共线过原点', () {
      final o = graphPoint(0, 0);
      for (final n in ['铁', '铝', '水']) {
        final slopes = [
          for (var v = 1; v <= 10; v++)
            () {
              final p = graphPoint(v * 1.0, massOf(rhoOf(n), v * 1.0)) - o;
              return p.dy / p.dx;
            }(),
        ];
        for (final s in slopes) {
          expect(s, closeTo(slopes.first, 1e-9));
        }
      }
      expect(graphLine(4), contains('铁 31.6 g，铝 10.8 g，水 4.0 g'));
    });

    test('m = ρV 与 V = m / ρ；方块边长是体积的立方根', () {
      expect(massOf(0.8, 50), closeTo(40, 1e-9));
      expect(volumeOf(2.7, 27), closeTo(10, 1e-9));
      expect(math.pow(cubeSide(40), 3), closeTo(40, 1e-9));
      expect(
        blocksLine(sameMass: true, x: 40),
        contains('铁 5.1 cm³，铝 14.8 cm³，冰 44.4 cm³，干松木 80.0 cm³'),
      );
      expect(
        blocksLine(sameMass: false, x: 40),
        contains('铁 316.0 g，铝 108.0 g，冰 36.0 g，干松木 20.0 g'),
      );
    });

    test('条长与密度成正比', () {
      expect(densityBar(8.9) / densityBar(0.8), closeTo(8.9 / 0.8, 1e-9));
    });
  });

  test('ch06.json 用到的图都已登记，且登记的都用上了', () {
    final used = {
      for (final l in lessons)
        for (final s in l.screens)
          if (isCodeFigure(s.figure)) s.figure!.substring(5),
    };
    expect(used, ch06CodeFigures.keys.toSet());
  });

  Future<void> pump(WidgetTester t, String name) async {
    t.view.physicalSize = const Size(360, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: learnCodeFigure('code:$name'),
          ),
        ),
      ),
    );
  }

  String text(WidgetTester t, String key) => t
      .widget<Text>(
        find.descendant(of: find.byKey(Key(key)), matching: find.byType(Text)),
      )
      .data!;

  Future<void> slide(WidgetTester t, String key, double v) async {
    t.widget<Slider>(find.byKey(Key(key))).onChanged!(v);
    await t.pump();
    expect(t.takeException(), isNull);
  }

  for (final name in ch06CodeFigures.keys) {
    testWidgets('$name：360 宽不溢出，图有且只有一个「图：」说明，每个选项和滑块两端都能画', (t) async {
      final h = t.ensureSemantics();
      await pump(t, name);
      expect(t.takeException(), isNull);
      expect(find.bySemanticsLabel(RegExp('^图：')), findsOneWidget);
      final chips = find.byType(ChoiceChip).evaluate().length;
      for (var i = 0; i < math.max(1, chips); i++) {
        if (chips > 0) {
          await t.tap(find.byType(ChoiceChip).at(i));
          await t.pump();
        }
        for (final e in find.byType(Slider).evaluate().toList()) {
          final s = e.widget as Slider;
          await slide(t, (s.key! as ValueKey<String>).value, s.min);
          await slide(t, (s.key! as ValueKey<String>).value, s.max);
        }
        expect(t.takeException(), isNull);
      }
      h.dispose();
    });
  }

  testWidgets('拖游码到 2.4 g 平衡；拿掉砝码又偏左', (t) async {
    await pump(t, 'ch06_balance_read');
    expect(text(t, 'ch06-read-readout'), contains('指针偏左'));
    await slide(t, 'ch06-rider', 24);
    expect(text(t, 'ch06-read-readout'), contains('= 62.4 g'));
    await t.tap(find.byKey(const Key('ch06-weight-4')));
    await t.pump();
    expect(text(t, 'ch06-read-readout'), contains('右盘砝码 50 g'));
    expect(text(t, 'ch06-read-readout'), contains('指针偏左'));
  });

  testWidgets('换石块，水面读数和体积跟着变', (t) async {
    await pump(t, 'ch06_displacement');
    await slide(t, 'ch06-stone', 11);
    expect(text(t, 'ch06-displacement-readout'), contains('V2 = 41 mL'));
    expect(text(t, 'ch06-displacement-readout'), contains('11 cm³'));
  });

  testWidgets('小检查的图不直接给出答案', (t) async {
    await pump(t, 'ch06_mass_unit');
    expect(find.textContaining('1500'), findsNothing);
    await pump(t, 'ch06_cubes_density');
    expect(find.textContaining('2 克'), findsNothing);
    await pump(t, 'ch06_cubes_oil');
    expect(find.textContaining('40'), findsNothing);
  });

  testWidgets('第 6 章每一屏在 360×640 和 390×844 都不溢出', (t) async {
    final texts = parseLearnTexts(
      File('assets/pep/g8a/learn/ui.json').readAsStringSync(),
    );
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    for (final size in const [Size(360, 640), Size(390, 844)]) {
      t.view.physicalSize = size;
      for (final l in lessons) {
        for (var i = 0; i < l.screens.length; i++) {
          await t.pumpWidget(
            MaterialApp(
              home: LearnLessonPage(
                key: ValueKey('${l.lessonId}-$i-$size'),
                title: 't',
                lesson: l,
                texts: texts,
                initialScreen: i,
                simBuilder: (_) => const SizedBox(height: 10),
              ),
            ),
          );
          await t.pumpAndSettle();
          expect(t.takeException(), isNull, reason: '${l.lessonId}#$i $size');
        }
      }
    }
  });
}
