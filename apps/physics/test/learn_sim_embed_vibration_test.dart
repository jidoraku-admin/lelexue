import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/learn/learn_sim_registry.dart';
import 'package:material_ui/material_ui.dart';

// PH-IN-39 R0：学习屏内嵌振动只读演示。
void main() {
  testWidgets('ch02_vibration 只读嵌入：拖滑杆，米粒与读数变化', (t) async {
    t.view.physicalSize = const Size(800, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(home: Scaffold(body: buildLearnSim('ch02_vibration'))),
    );
    for (var i = 0; i < 5; i++) {
      await t.pump(const Duration(milliseconds: 200));
    }
    expect(find.byKey(const Key('learn-sim-ch02_vibration')), findsOneWidget);
    String readout() =>
        (t.widget(find.byKey(const Key('vib-sim-readout'))) as Text).data!;
    final before = readout();
    final y0 = t.getTopLeft(find.byKey(const Key('vib-sim-grain'))).dy;
    await t.drag(find.byKey(const Key('vib-sim-amp')), const Offset(300, 0));
    await t.pump();
    expect(readout(), isNot(before));
    expect(t.getTopLeft(find.byKey(const Key('vib-sim-grain'))).dy, lessThan(y0));
  });
}
