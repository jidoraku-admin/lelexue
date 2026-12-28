// PH-IN-171：3.2 熔化观测改为「自己读数描点」，4.2 反射观测改为「自己转激光笔再量一量」：截图。
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/ch03_melting_observation.dart';
import 'package:lelexue_physics/ch03_melting_observation_page.dart';
import 'package:lelexue_physics/ch04_reflection_observation.dart';
import 'package:lelexue_physics/ch04_reflection_observation_page.dart';

import 'support/refl_measure.dart';

void main() {
  testWidgets('熔化观测：已描 3 个点的曲线（中途）', (tester) async {
    final src = File('assets/pep/g8a/data/ch03-melting-observation.json')
        .readAsStringSync();
    final curves = parseMeltCurves(src);
    final ui = (jsonDecode(src) as Map<String, dynamic>)['ui']
        as Map<String, dynamic>;
    tester.view.physicalSize = const Size(390, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      RepaintBoundary(
        key: const Key('shot'),
        child: MaterialApp(
          home: Ch03MeltingObservationPage(curve: curves[0], ui: ui),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('melt-predict-plateau')));
    await tester.pump();
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.byKey(const Key('melt-record')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('melt-step')));
      await tester.pump();
    }
    await expectLater(
      find.byKey(const Key('shot')),
      matchesGoldenFile('goldens/ph_in_171_melt_recorded.png'),
    );
  });

  testWidgets('反射观测：转到 45° 量一量后', (tester) async {
    final data = parseReflectionData(
      File('assets/pep/g8a/data/ch04-observation-reflection.json')
          .readAsStringSync(),
    );
    tester.view.physicalSize = const Size(390, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      RepaintBoundary(
        key: const Key('shot'),
        child: MaterialApp(home: Ch04ReflectionObservationPage(data: data)),
      ),
    );
    await tester.tap(find.byKey(const Key('refl-rel-equal')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('refl-deg-20')));
    await tester.pump();
    await reflMeasure(tester, 45);
    await expectLater(
      find.byKey(const Key('shot')),
      matchesGoldenFile('goldens/ph_in_171_reflect_measured.png'),
    );
  });
}
