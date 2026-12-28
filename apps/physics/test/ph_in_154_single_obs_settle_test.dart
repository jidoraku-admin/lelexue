// PH-IN-154：单页观察页（熔化、反射、凸透镜成像）对照后到结算页并上报一次。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/ch03_melting_observation.dart';
import 'package:lelexue_physics/ch03_melting_observation_page.dart';
import 'package:lelexue_physics/ch04_reflection_observation.dart';
import 'package:lelexue_physics/ch04_reflection_observation_page.dart';
import 'package:lelexue_physics/ch05_lens_image_observation.dart';
import 'package:lelexue_physics/ch05_lens_image_observation_page.dart';
import 'package:lelexue_physics/core/settle_scope.dart';
import 'package:material_ui/material_ui.dart';

import 'support/refl_measure.dart';
import 'support/settlement_expect.dart';

String _data(String n) =>
    File('assets/pep/g8a/data/$n.json').readAsStringSync();

Future<List<int>> _mount(WidgetTester tester, Widget child) async {
  tester.view.physicalSize = const Size(900, 2000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final calls = <int>[];
  await tester.pumpWidget(
    MaterialApp(
      home: PhysicsSettleScope(
        onSettled: (r) => calls.add(r.length),
        child: child,
      ),
    ),
  );
  await tester.pump();
  return calls;
}

void _expectOnce(List<int> calls) {
  expectSettlementShown();
  expect(calls, hasLength(1), reason: '到结算页后应上报恰好一次');
  expect(calls.single, greaterThan(0));
}

void main() {
  testWidgets('第三章熔化单独观测关：对照后上报', (tester) async {
    final src = _data('ch03-melting-observation');
    final curves = parseMeltCurves(src);
    final ui =
        (jsonDecode(src) as Map<String, dynamic>)['ui']
            as Map<String, dynamic>;
    final calls = await _mount(
      tester,
      Ch03MeltingObservationPage(curve: curves[0], ui: ui),
    );
    await tester.tap(find.byKey(const Key('melt-predict-plateau')));
    await tester.pump();
    for (var i = 0; i < 10; i++) {
      await tester.tap(find.byKey(const Key('melt-record')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('melt-step')));
      await tester.pump();
    }
    await tester.tap(find.byKey(const Key('melt-record')));
    await tester.pump();
    expect(calls, isEmpty);
    await tester.ensureVisible(find.byKey(const Key('melt-compare')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('melt-compare')));
    await tester.pump();
    _expectOnce(calls);
  });

  testWidgets('第四章反射观察：对照后上报', (tester) async {
    final data = parseReflectionData(_data('ch04-observation-reflection'));
    final calls = await _mount(tester, Ch04ReflectionObservationPage(data: data));
    await tester.tap(find.byKey(const Key('refl-rel-equal')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('refl-deg-20')));
    await tester.pump();
    await reflMeasure(tester, 30);
    await reflMeasure(tester, 45);
    expect(calls, isEmpty);
    await tester.tap(find.byKey(const Key('refl-compare')));
    await tester.pump();
    _expectOnce(calls);
  });

  testWidgets('第五章凸透镜成像观察：对照后上报', (tester) async {
    final data = parseLensData(_data('ch05-observation-lens-image'));
    final calls = await _mount(tester, Ch05LensImageObservationPage(data: data));
    await tester.tap(find.byKey(const Key('lens-size-smaller')));
    await tester.tap(find.byKey(const Key('lens-upright-false')));
    await tester.tap(find.byKey(const Key('lens-virtual-false')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('lens-submit')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('lens-set-A')));
    await tester.tap(find.byKey(const Key('lens-set-B')));
    await tester.tap(find.byKey(const Key('lens-set-E')));
    await tester.pump();
    expect(calls, isEmpty);
    await tester.tap(find.byKey(const Key('lens-compare')));
    await tester.pump();
    _expectOnce(calls);
  });
}
