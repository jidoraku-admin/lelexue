import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/learn/learn_sim_registry.dart';
import 'package:material_ui/material_ui.dart';

// PH-IN-39 R0：学习屏内嵌密度只读演示。
void main() {
  testWidgets('ch06_density_observation 只读嵌入：拖体积，质量变而 m/V 不变', (t) async {
    t.view.physicalSize = const Size(800, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(body: buildLearnSim('ch06_density_observation')),
      ),
    );
    for (var i = 0; i < 5; i++) {
      await t.pump(const Duration(milliseconds: 200));
    }
    expect(
      find.byKey(const Key('learn-sim-ch06_density_observation')),
      findsOneWidget,
    );
    String readout() =>
        (t.widget(find.byKey(const Key('density-sim-readout'))) as Text).data!;
    final before = readout();
    await t.drag(
      find.byKey(const Key('density-sim-volume')),
      const Offset(300, 0),
    );
    await t.pump();
    final after = readout();
    expect(after, isNot(before));
    String ratio(String s) => s.split('m/V = ').last;
    expect(ratio(after), ratio(before));
    await t.tap(find.byKey(const Key('density-sim-pick-1')));
    await t.pump();
    expect(ratio(readout()), isNot(ratio(after)));
  });
}
