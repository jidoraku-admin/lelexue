// 第一到三单元「学」页配图：登记的屏上真有这张图，交互有效，数据守恒。
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/slices/learn/figures/figure_registry.dart';
import 'package:lelexue_chemistry/slices/learn/figures/figures_u1_3.dart';
import 'package:lelexue_chemistry/slices/learn/figures/u01/fig_u01_l2_s5.dart';
import 'package:lelexue_chemistry/slices/learn/figures/u02/fig_u02_l1_air.dart';
import 'package:lelexue_chemistry/slices/learn/figures/u03/fig_u03_l1_s3.dart';
import 'package:lelexue_chemistry/slices/learn/figures/u03/fig_u03_l1_s4.dart';
import 'package:lelexue_chemistry/slices/learn/figures/u03/fig_u03_l2_atoms.dart';

Future<void> _show(
  WidgetTester t,
  Widget w, {
  Size size = const Size(420, 380),
}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: RepaintBoundary(
          key: const Key('shot'),
          child: Padding(padding: const EdgeInsets.all(8), child: w),
        ),
      ),
    ),
  );
}

void main() {
  test('第一到三单元的键都登记到总表里', () {
    for (final k in kFiguresU1to3.keys) {
      expect(kScreenFigures.containsKey(k), isTrue, reason: k);
    }
  });

  testWidgets('温度越高粒子走得越快', (t) async {
    await _show(t, const HeatMotionFigure());
    final st = t.state<HeatMotionFigureState>(find.byType(HeatMotionFigure));
    st.temp = 20;
    st.travelled = 0;
    st.step(1);
    final cold = st.travelled;
    st.temp = 80;
    st.travelled = 0;
    st.step(1);
    expect(st.travelled > cold * 1.3, isTrue);
    expect(particleSpeedFactor(80) > particleSpeedFactor(20), isTrue);
    await expectLater(
      find.byKey(const Key('shot')),
      matchesGoldenFile('goldens/fig_u03_l1_s3.png'),
    );
  });

  test('热水里品红扩散得比冷水快', () {
    for (final t in [0.2, 0.5, 1.0]) {
      expect(
        diffusionRadius(t, hot: true) > diffusionRadius(t, hot: false),
        isTrue,
      );
    }
    expect(diffusionRadius(0, hot: true), 0);
  });

  testWidgets('品红扩散图拖到最后', (t) async {
    await _show(t, const DiffusionFigure());
    await t.drag(find.byType(Slider), const Offset(400, 0));
    await t.pump();
    await expectLater(
      find.byKey(const Key('shot')),
      matchesGoldenFile('goldens/fig_u03_l1_s4.png'),
    );
  });

  testWidgets('原子里质子数等于电子数；钠失去一个电子成为钠离子、氯得到一个电子成为氯离子', (t) async {
    for (final e in kAtomShells.entries) {
      expect(
        e.value.shells.fold<int>(0, (a, b) => a + b),
        e.value.protons,
        reason: e.key,
      );
    }
    await _show(t, const AtomFigure(AtomFigureMode.ion));
    expect(find.textContaining('不显电性'), findsOneWidget);
    await t.tap(find.byKey(const Key('fig-ion-toggle')));
    await t.pump();
    expect(find.textContaining('钠离子：质子 11 个，电子 10 个'), findsOneWidget);
    await expectLater(
      find.byKey(const Key('shot')),
      matchesGoldenFile('goldens/fig_u03_l2_ion_na.png'),
    );
    await t.tap(find.text('氯 Cl'));
    await t.pump();
    await t.tap(find.byKey(const Key('fig-ion-toggle')));
    await t.pump();
    expect(find.textContaining('氯离子：质子 17 个，电子 18 个'), findsOneWidget);
  });

  testWidgets('原子结构：质子电子相等、示意图', (t) async {
    await _show(t, const AtomFigure(AtomFigureMode.balance));
    await t.tap(find.text('钠 Na'));
    await t.pump();
    expect(find.textContaining('质子 11 个'), findsOneWidget);
    await expectLater(
      find.byKey(const Key('shot')),
      matchesGoldenFile('goldens/fig_u03_l2_balance.png'),
    );
    await _show(t, const AtomFigure(AtomFigureMode.diagram));
    await expectLater(
      find.byKey(const Key('shot')),
      matchesGoldenFile('goldens/fig_u03_l2_diagram.png'),
    );
  });

  test('空气 100 份：氮 78、氧 21、其他 1', () {
    expect(kAirParts.map((e) => e.parts).fold<int>(0, (a, b) => a + b), 100);
    expect(kAirParts[0].parts, 78);
    expect(kAirParts[1].parts, 21);
    expect(waterRise(1), closeTo(0.2, 1e-9));
    expect(waterRise(0), 0);
  });

  testWidgets('空气组成与红磷测氧图', (t) async {
    await _show(t, const AirCompositionFigure());
    await t.tap(find.textContaining('氧气 约 21%'));
    await t.pump();
    expect(find.text('21 份'), findsNothing); // 字画在画布上，不在控件树里
    await expectLater(
      find.byKey(const Key('shot')),
      matchesGoldenFile('goldens/fig_u02_l1_s2.png'),
    );
    await _show(t, const PhosphorusAirFigure());
    await t.drag(find.byType(Slider), const Offset(400, 0));
    await t.pump();
    expect(find.textContaining('约占瓶内空气体积的 1/5'), findsOneWidget);
    await expectLater(
      find.byKey(const Key('shot')),
      matchesGoldenFile('goldens/fig_u02_l1_s3.png'),
    );
  });

  test('量筒读数：仰视偏小、俯视偏大、平视正确', () {
    expect(readingOf(-1).bias, -1);
    expect(readingOf(0).bias, 0);
    expect(readingOf(1).bias, 1);
  });

  testWidgets('量筒读数图', (t) async {
    await _show(t, const CylinderReadingFigure());
    await t.drag(find.byType(Slider), const Offset(-400, 0));
    await t.pump();
    expect(find.textContaining('仰视：读数偏小'), findsOneWidget);
    await expectLater(
      find.byKey(const Key('shot')),
      matchesGoldenFile('goldens/fig_u01_l2_s5_up.png'),
    );
    await t.drag(find.byType(Slider), const Offset(800, 0));
    await t.pump();
    expect(find.textContaining('俯视：读数偏大'), findsOneWidget);
    await expectLater(
      find.byKey(const Key('shot')),
      matchesGoldenFile('goldens/fig_u01_l2_s5_down.png'),
    );
  });

  test('每张图文件都在 u01/u02/u03 目录下', () {
    for (final d in ['u01', 'u02', 'u03']) {
      expect(Directory('lib/slices/learn/figures/$d').existsSync(), isTrue);
    }
  });
}
