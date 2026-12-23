import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/learn/learn_sim_registry.dart';
import 'package:material_ui/material_ui.dart';

// PH-IN-39 R0：学习屏内嵌温度计只读演示。
void main() {
  testWidgets('ch03_thermometer 只读嵌入：拖滑杆，读数变化', (t) async {
    t.view.physicalSize = const Size(800, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(home: Scaffold(body: buildLearnSim('ch03_thermometer'))),
    );
    for (var i = 0; i < 5; i++) {
      await t.pump(const Duration(milliseconds: 200));
    }
    expect(find.byKey(const Key('learn-sim-ch03_thermometer')), findsOneWidget);
    String readout() =>
        (t.widget(find.byKey(const Key('thermo-sim-readout'))) as Text).data!;
    final before = readout();
    await t.drag(
      find.byKey(const Key('thermo-sim-temp')),
      const Offset(300, 0),
    );
    await t.pump();
    expect(readout(), isNot(before));
  });
}
