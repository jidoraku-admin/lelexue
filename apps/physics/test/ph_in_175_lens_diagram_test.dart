// PH-IN-175：凸透镜成像观测画出光路和像（实像实线倒立箭头，虚像虚线正立箭头）。
import 'dart:io';

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/ch05_lens_image_observation.dart';
import 'package:lelexue_physics/ch05_lens_image_observation_page.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final data = parseLensData(
    File('assets/pep/g8a/data/ch05-observation-lens-image.json')
        .readAsStringSync(),
  );

  Future<void> open(WidgetTester tester, String stage) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: RepaintBoundary(
          key: const Key('shot'),
          child: Ch05LensImageObservationPage(data: data),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('lens-size-smaller')));
    await tester.tap(find.byKey(const Key('lens-upright-false')));
    await tester.tap(find.byKey(const Key('lens-virtual-false')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('lens-submit')));
    await tester.pump();
    await tester.tap(find.byKey(Key('lens-set-$stage')));
    await tester.pump();
  }

  testWidgets('实像档（A）：画出光路与倒立箭头', (tester) async {
    await open(tester, 'A');
    expect(find.byKey(const Key('lens-diagram')), findsOneWidget);
    await expectLater(
      find.byKey(const Key('shot')),
      matchesGoldenFile('goldens/ph_in_175_lens_real.png'),
    );
  });

  testWidgets('虚像档（E）：画出虚线正立箭头', (tester) async {
    await open(tester, 'E');
    await expectLater(
      find.byKey(const Key('shot')),
      matchesGoldenFile('goldens/ph_in_175_lens_virtual.png'),
    );
  });

  testWidgets('每一档读数下都有本档的规律句（PH-IN-180）', (tester) async {
    await open(tester, 'A');
    String rule() =>
        tester.widget<Text>(find.byKey(const Key('lens-rule'))).data!;
    expect(rule(), contains('大于 2F'));
    for (final e in {
      'B': '等于 2F',
      'C': 'F 与 2F 之间',
      'D': '等于 F',
      'E': '小于 F',
    }.entries) {
      await tester.tap(find.byKey(Key('lens-set-${e.key}')));
      await tester.pump();
      expect(rule(), contains(e.value), reason: '档 ${e.key}');
    }
  });

  testWidgets('对照时图和读数回到预测的那一档，并标明物距（PH-IN-181）', (tester) async {
    await open(tester, 'A');
    for (final k in ['C', 'D', 'E']) {
      await tester.tap(find.byKey(Key('lens-set-$k')));
      await tester.pump();
    }
    await tester.ensureVisible(find.byKey(const Key('lens-compare')));
    await tester.tap(find.byKey(const Key('lens-compare')));
    await tester.pump();
    expect(find.byKey(const Key('lens-compare-stage')), findsOneWidget);
    final stage = tester
        .widget<Text>(find.byKey(const Key('lens-compare-stage')))
        .data!;
    expect(stage, contains('物距 30 厘米'));
    // 读数与规律句也回到 A 档（30 厘米，大于 2F），与对照文字同一个物距。
    expect(
      tester.widget<Text>(find.byKey(const Key('lens-rule'))).data!,
      contains('大于 2F'),
    );
    expect(find.textContaining('读数：物距 30 厘米'), findsOneWidget);
    await expectLater(
      find.byKey(const Key('shot')),
      matchesGoldenFile('goldens/ph_in_181_lens_compare.png'),
    );
  });
}
