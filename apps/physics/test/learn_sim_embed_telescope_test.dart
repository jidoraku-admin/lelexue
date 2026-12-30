import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/learn/learn_sim_registry.dart';
import 'package:lelexue_physics/learn/learn_sim_telescope.dart';
import 'package:material_ui/material_ui.dart';

// PH-IN-39 R0：学习屏内嵌望远镜只读演示。
void main() {
  test('镜筒 = 两者之和；读数只写定性结论，不写放大倍数', () {
    expect(telescopeTubeCm(40, 4), 44);
    expect(telescopeReadout(40, 4), isNot(contains('倍')));
    expect(telescopeReadout(40, 4), contains('目镜再把它放大'));
  });

  testWidgets('ch05_telescope_workshop 只读嵌入：换镜头读数随之变化', (t) async {
    t.view.physicalSize = const Size(800, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(body: buildLearnSim('ch05_telescope_workshop')),
      ),
    );
    for (var i = 0; i < 5; i++) {
      await t.pump(const Duration(milliseconds: 200));
    }
    expect(
      find.byKey(const Key('learn-sim-ch05_telescope_workshop')),
      findsOneWidget,
    );
    String readout() =>
        (t.widget(find.byKey(const Key('telescope-readout'))) as Text).data!;
    expect(readout(), contains('镜筒约 44 cm'));
    await t.tap(find.byKey(const Key('obj-60')));
    await t.pump();
    expect(readout(), contains('镜筒约 64 cm'));
    await t.tap(find.byKey(const Key('eye-2')));
    await t.pump();
    expect(readout(), contains('镜筒约 62 cm'));
    expect(readout(), isNot(contains('倍数')));
    expect(find.byKey(const Key('telescope-canvas')), findsOneWidget);
  });
}
