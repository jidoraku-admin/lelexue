// PH-IN-154：第二章音调观察、第三章沸腾观察、第六章密度观察打到结算页并上报一次。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/ch02_pitch_observation.dart';
import 'package:lelexue_physics/ch02_pitch_observation_page.dart';
import 'package:lelexue_physics/ch03_boiling_observation.dart';
import 'package:lelexue_physics/ch03_boiling_observation_page.dart';
import 'package:lelexue_physics/ch06_density_observation.dart';
import 'package:lelexue_physics/ch06_density_observation_page.dart';
import 'package:lelexue_physics/core/settle_scope.dart';
import 'package:material_ui/material_ui.dart';

import 'support/settlement_expect.dart';

String _data(String n) =>
    File('assets/pep/g8a/data/$n.json').readAsStringSync();

Future<List<int>> _mount(WidgetTester tester, Widget child) async {
  tester.view.physicalSize = const Size(800, 4000);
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
  testWidgets('第二章音调观察：5 题打完上报', (tester) async {
    final src = _data('ch02-pitch-observation');
    final all = parsePitchScenarios(src);
    final calls = await _mount(tester, Ch02PitchObservationPage(source: src));
    for (final s in all) {
      expect(calls, isEmpty);
      await tester.tap(
        find.byKey(Key('pitch-predict-${s.correctPrediction.name}')),
      );
      await tester.pump();
      tester
          .widget<Slider>(find.byKey(const Key('pitch-slider')))
          .onChanged!(s.minLevel.toDouble());
      await tester.pump();
      await tester.tap(find.byKey(const Key('pitch-pluck')));
      await tester.pump();
      tester
          .widget<Slider>(find.byKey(const Key('pitch-slider')))
          .onChanged!(s.maxLevel.toDouble());
      await tester.pump();
      await tester.tap(find.byKey(const Key('pitch-pluck')));
      await tester.pumpAndSettle();
      final compare = find.byKey(const Key('pitch-compare'));
      await tester.ensureVisible(compare);
      await tester.tap(compare);
      await tester.pump();
      final next = find.byKey(const Key('pitch-next'));
      await tester.ensureVisible(next);
      await tester.tap(next);
      await tester.pump();
    }
    _expectOnce(calls);
  });

  testWidgets('第三章沸腾观察：答完小题上报', (tester) async {
    final obs = BoilingObservation.parse(_data('ch03-boiling-observation'));
    final calls = await _mount(
      tester,
      Ch03BoilingObservationPage(observation: obs),
    );
    await tester.tap(find.byKey(const Key('boil-predict-constant')));
    await tester.pump();
    for (var i = 0; i < 5; i++) {
      await tester.ensureVisible(find.byKey(const Key('boil-record')));
      await tester.tap(find.byKey(const Key('boil-record')));
      await tester.pump();
      await tester.ensureVisible(find.byKey(const Key('boil-next')));
      await tester.tap(find.byKey(const Key('boil-next')));
      await tester.pump();
    }
    await tester.ensureVisible(find.byKey(const Key('boil-record')));
    await tester.tap(find.byKey(const Key('boil-record')));
    await tester.pump();
    final compare = find.byKey(const Key('boil-compare'));
    await tester.ensureVisible(compare);
    await tester.tap(compare);
    await tester.pump();
    expect(calls, isEmpty);
    final answers = [
      obs.boilingPointQuestion().correctIndex,
      ...obs.questions.map((q) => q.correctIndex),
    ];
    for (var qi = 0; qi < answers.length; qi++) {
      final f = find.byKey(Key('boil-q$qi-o${answers[qi]}'));
      await tester.ensureVisible(f);
      await tester.tap(f);
      await tester.pump();
    }
    _expectOnce(calls);
  });

  testWidgets('第六章密度观察：预测与排序打完上报', (tester) async {
    final src = _data('ch06-observation-density');
    final data = parseDensityData(src);
    final calls = await _mount(tester, Ch06DensityObservationPage(source: src));
    for (final p in data.predictions) {
      await tester.tap(find.byKey(Key('dens-opt-${p.answer}')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('dens-pred-next')));
      await tester.pump();
    }
    for (final s in data.sorts) {
      for (var pos = 0; pos < s.expectedOrder.length; pos++) {
        final ids = [for (final i in s.items) i.id]
          ..sort(
            (a, b) => tester
                .getTopLeft(find.byKey(Key('sort-$a')))
                .dy
                .compareTo(tester.getTopLeft(find.byKey(Key('sort-$b'))).dy),
          );
        if (ids[pos] == s.expectedOrder[pos]) continue;
        await tester.tap(find.byKey(Key('sort-${ids[pos]}')));
        await tester.pump();
        await tester.tap(find.byKey(Key('sort-${s.expectedOrder[pos]}')));
        await tester.pump();
      }
      await tester.tap(find.text('检查'));
      await tester.pump();
      await tester.tap(find.byKey(const Key('dens-sort-next')));
      await tester.pump();
    }
    _expectOnce(calls);
  });
}
