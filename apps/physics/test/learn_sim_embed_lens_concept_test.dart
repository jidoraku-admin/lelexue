import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/learn/learn_sim_lens_concept.dart';
import 'package:lelexue_physics/learn/learn_sim_registry.dart';
import 'package:material_ui/material_ui.dart';

// PH-IN-39 R0：学习屏内嵌凸/凹透镜会聚发散只读演示。
void main() {
  test('凸透镜会聚、凹透镜发散', () {
    expect(lensRayY(true, 30, 1).abs(), lessThan(30));
    expect(lensRayY(false, 30, 1).abs(), greaterThan(30));
  });

  testWidgets('ch05_lens_concept 只读嵌入：切换透镜，读数随之变化', (t) async {
    t.view.physicalSize = const Size(800, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(home: Scaffold(body: buildLearnSim('ch05_lens_concept'))),
    );
    for (var i = 0; i < 5; i++) {
      await t.pump(const Duration(milliseconds: 200));
    }
    expect(find.byKey(const Key('learn-sim-ch05_lens_concept')), findsOneWidget);
    String readout() =>
        (t.widget(find.byKey(const Key('lens-concept-readout'))) as Text).data!;
    final before = readout();
    await t.tap(find.byKey(const Key('lens-concept-convex')));
    await t.pump();
    expect(readout(), contains('会聚'));
    expect(readout(), isNot(before));
    await t.tap(find.byKey(const Key('lens-concept-concave')));
    await t.pump();
    expect(readout(), contains('散开'));
    expect(find.byKey(const Key('lens-concept-canvas')), findsOneWidget);
  });
}
