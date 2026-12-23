import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/learn/learn_sim_density_app.dart';
import 'package:lelexue_physics/learn/learn_sim_registry.dart';
import 'package:material_ui/material_ui.dart';

// PH-IN-39 R0：学习屏内嵌密度应用只读演示。
void main() {
  test('密度与对照', () {
    expect(densityOf(78, 10), closeTo(7.8, 1e-9));
    for (final s in kDensityAppSamples) {
      expect(s.$1, startsWith(densityMatch(densityOf(s.$2, s.$3))));
    }
  });

  testWidgets('ch06_density_application 只读嵌入：换样品读数变化', (t) async {
    t.view.physicalSize = const Size(800, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(body: buildLearnSim('ch06_density_application')),
      ),
    );
    for (var i = 0; i < 5; i++) {
      await t.pump(const Duration(milliseconds: 200));
    }
    expect(
      find.byKey(const Key('learn-sim-ch06_density_application')),
      findsOneWidget,
    );
    String readout() =>
        (t.widget(find.byKey(const Key('densapp-readout'))) as Text).data!;
    expect(readout(), contains('7.8'));
    await t.tap(find.byKey(const Key('densapp-3')));
    await t.pump();
    expect(readout(), contains('0.9'));
    expect(readout(), contains('冰'));
  });
}
