import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';

import 'package:lelexue_chemistry/scoring/chemistry_scoring.dart';
import 'package:lelexue_chemistry/slices/sim_trial/sim_trial_page.dart';

import 'package:lelexue_chemistry/content/sim_trial_model.dart';

void main() {
  pageTests();
  test('低碳：不做事不通过；只减排或只吸收都不通过；两头一起做通过', () {
    expect(runLowCarbon(const LowCarbonPlan()).passed, isFalse);
    final cutOnly = runLowCarbon(
      const LowCarbonPlan(cleanEnergy: 5, saving: 5),
    );
    expect(cutOnly.peakOk, isTrue);
    expect(cutOnly.neutralOk, isFalse);
    final absorbOnly = runLowCarbon(const LowCarbonPlan(trees: 5, capture: 5));
    expect(absorbOnly.passed, isFalse);
    expect(absorbOnly.peakOk, isFalse);
    final both = runLowCarbon(
      const LowCarbonPlan(cleanEnergy: 5, saving: 3, trees: 3, capture: 4),
    );
    expect(both.passed, isTrue);
    expect(both.peakYear, lessThanOrEqualTo(lowCarbonPeakYear));
  });

  test('家用燃料：每种燃料都有合适的进风口；太小冒烟产生一氧化碳，太大火力变弱，不通风不通过', () {
    for (final f in homeFuels) {
      final ok = runFuel(f, f.need, true);
      expect(ok.passed, isTrue, reason: f.name);
      expect(runFuel(f, f.need, false).passed, isFalse, reason: f.name);
      final low = runFuel(f, f.need - 30, true);
      expect(low.passed, isFalse);
      expect(low.co, greaterThan(fuelMaxBad));
      final high = runFuel(f, 100, true);
      if (f.need < 55) {
        expect(high.heat, lessThan(fuelPassHeat));
        expect(high.passed, isFalse);
      }
    }
    expect(runFuel(homeFuels[2], 40, true).smoke, greaterThan(fuelMaxBad));
    // 气体燃料不充分燃烧也不冒那么多黑烟，但一氧化碳照样产生。
    final gasLow = runFuel(homeFuels[0], 15, true);
    expect(gasLow.smoke, lessThan(gasLow.co));
  });
}

void pageTests() {
  testWidgets('低碳页面：什么都不做提交不通过，调旋钮后能提交通过并到结算', (tester) async {
    tester.view.physicalSize = const Size(600, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: LowCarbonPage(scoring: ChemistryScoring(userId: UserId('u'))),
      ),
    );
    await tester.tap(find.byKey(const Key('sim-submit')));
    await tester.pump();
    expect(find.byKey(const Key('sim-next')), findsNothing);
    expect(find.byKey(const Key('sim-advice')), findsOneWidget);
    for (final e in {
      'sim-clean': 5.0,
      'sim-saving': 3.0,
      'sim-trees': 3.0,
      'sim-capture': 4.0,
    }.entries) {
      tester.widget<Slider>(find.byKey(Key(e.key))).onChanged!(e.value);
      await tester.pump();
    }
    await tester.tap(find.byKey(const Key('sim-submit')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('sim-next')));
    await tester.pump();
    expect(find.byKey(const Key('chem-settlement')), findsOneWidget);
  });

  testWidgets('家用燃料页面：进风口太小不通过，调到合适并通风后通过', (tester) async {
    tester.view.physicalSize = const Size(600, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: HomeFuelPage(scoring: ChemistryScoring(userId: UserId('u'))),
      ),
    );
    await tester.tap(find.byKey(const Key('sim-submit')));
    await tester.pump();
    expect(find.byKey(const Key('sim-next')), findsNothing);
    tester.widget<Slider>(find.byKey(const Key('sim-air'))).onChanged!(45);
    await tester.pump();
    await tester.tap(find.byKey(const Key('sim-vent')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('sim-submit')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('sim-next')));
    await tester.pump();
    expect(find.byKey(const Key('chem-settlement')), findsOneWidget);
  });
}
