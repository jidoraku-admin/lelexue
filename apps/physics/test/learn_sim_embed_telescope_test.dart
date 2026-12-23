import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/learn/learn_sim_registry.dart';
import 'package:lelexue_physics/learn/learn_sim_telescope.dart';
import 'package:material_ui/material_ui.dart';

// PH-IN-39 R0：学习屏内嵌望远镜只读演示。
void main() {
  test('放大倍数 = 物镜焦距/目镜焦距，镜筒 = 两者之和', () {
    expect(telescopeMagnification(40, 4), 10);
    expect(telescopeTubeCm(40, 4), 44);
    expect(
      telescopeMagnification(60, 2),
      greaterThan(telescopeMagnification(20, 2)),
    );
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
    expect(readout(), contains('10 倍'));
    await t.tap(find.byKey(const Key('obj-60')));
    await t.pump();
    expect(readout(), contains('15 倍'));
    await t.tap(find.byKey(const Key('eye-2')));
    await t.pump();
    expect(readout(), contains('30 倍'));
    expect(find.byKey(const Key('telescope-canvas')), findsOneWidget);
  });
}
