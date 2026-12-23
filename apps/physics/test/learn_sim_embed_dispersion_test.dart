import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/learn/learn_sim_registry.dart';
import 'package:material_ui/material_ui.dart';

// PH-IN-39 R0：学习屏内嵌色散只读演示。
void main() {
  testWidgets('ch04_dispersion 只读嵌入：点色光，读数随之变化', (t) async {
    t.view.physicalSize = const Size(800, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(home: Scaffold(body: buildLearnSim('ch04_dispersion'))),
    );
    for (var i = 0; i < 5; i++) {
      await t.pump(const Duration(milliseconds: 200));
    }
    expect(find.byKey(const Key('learn-sim-ch04_dispersion')), findsOneWidget);
    String readout() =>
        (t.widget(find.byKey(const Key('disp-sim-readout'))) as Text).data!;
    final before = readout();
    await t.tap(find.byKey(const Key('disp-sim-band-6')));
    await t.pump();
    expect(readout(), isNot(before));
    expect(readout(), startsWith('紫光'));
    expect(readout(), contains('最大'));
    await t.tap(find.byKey(const Key('disp-sim-band-0')));
    await t.pump();
    expect(readout(), contains('最小'));
  });
}
