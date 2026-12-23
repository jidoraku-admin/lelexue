import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/learn/learn_sim_noise.dart';
import 'package:lelexue_physics/learn/learn_sim_registry.dart';
import 'package:material_ui/material_ui.dart';

// PH-IN-39 R0：学习屏内嵌噪声只读演示。
void main() {
  test('分贝读数与判语', () {
    expect(noiseLevelDb(80, 25), 55);
    expect(noiseLevelDb(30, 25), 5);
    expect(noiseVerdict(100), '损伤听力');
    expect(noiseVerdict(30), '比较安静');
  });

  testWidgets('ch02_noise 只读嵌入：换声源与途径读数随之变化', (t) async {
    t.view.physicalSize = const Size(800, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(home: Scaffold(body: buildLearnSim('ch02_noise'))),
    );
    for (var i = 0; i < 5; i++) {
      await t.pump(const Duration(milliseconds: 200));
    }
    expect(find.byKey(const Key('learn-sim-ch02_noise')), findsOneWidget);
    String readout() =>
        (t.widget(find.byKey(const Key('noise-readout'))) as Text).data!;
    expect(readout(), contains('80 分贝'));
    await t.tap(find.byKey(const Key('noise-src-3')));
    await t.pump();
    expect(readout(), contains('损伤听力'));
    await t.tap(find.byKey(const Key('noise-way-3')));
    await t.pump();
    expect(readout(), contains('75 分贝'));
    expect(find.byKey(const Key('noise-canvas')), findsOneWidget);
  });
}
