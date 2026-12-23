import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/learn/learn_sim_registry.dart';
import 'package:lelexue_physics/learn/learn_sim_sublimation.dart';
import 'package:material_ui/material_ui.dart';

// PH-IN-39 R0：学习屏内嵌升华凝华只读演示。
void main() {
  test('状态与蒸气浓度', () {
    expect(sublimationState(true), contains('升华'));
    expect(sublimationState(false), contains('凝华'));
    expect(sublimationVapor(true, 0), 0);
    expect(sublimationVapor(true, 5), 1);
    expect(sublimationVapor(false, 0), 1);
    expect(sublimationVapor(false, 5), 0);
  });

  testWidgets('ch03_sublimation 只读嵌入：加热变浓，冷却变淡', (t) async {
    t.view.physicalSize = const Size(800, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(home: Scaffold(body: buildLearnSim('ch03_sublimation'))),
    );
    for (var i = 0; i < 5; i++) {
      await t.pump(const Duration(milliseconds: 200));
    }
    expect(find.byKey(const Key('learn-sim-ch03_sublimation')), findsOneWidget);
    String readout() =>
        (t.widget(find.byKey(const Key('subl-readout'))) as Text).data!;
    expect(readout(), contains('浓度 0%'));
    for (var i = 0; i < 5; i++) {
      await t.tap(find.byKey(const Key('subl-step')));
      await t.pump();
    }
    expect(readout(), contains('浓度 100%'));
    expect(readout(), contains('升华'));
    await t.tap(find.byKey(const Key('subl-cool')));
    await t.pump();
    await t.tap(find.byKey(const Key('subl-step')));
    await t.pump();
    expect(readout(), contains('浓度 80%'));
    expect(readout(), contains('凝华'));
  });
}
