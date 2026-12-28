// PH-IN-175：凸透镜成像观测画出光路和像（实像实线倒立箭头，虚像虚线正立箭头）。
import 'dart:io';

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/ch05_lens_image_observation.dart';
import 'package:lelexue_physics/ch05_lens_image_observation_page.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final data = parseLensData(
    File('assets/pep/g8a/data/ch05-observation-lens-image.json').readAsStringSync(),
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
}
