import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/ch05_lens_image_observation.dart';
import 'package:lelexue_physics/learn/learn_sim_registry.dart';
import 'package:material_ui/material_ui.dart';

// PH-IN-39 R0：学习屏内嵌凸透镜成像只读演示。
void main() {
  test('透镜公式边界：2f 外缩小实像，f 处不成像，f 内正立放大虚像', () {
    expect(computeLens(30, 10).size, LensSize.smaller);
    expect(computeLens(10, 10).imaged, isFalse);
    final r = computeLens(5, 10);
    expect(r.virtual && r.upright, isTrue);
    expect(r.size, LensSize.larger);
  });

  testWidgets('ch05_lens_image_observation 只读嵌入：拖物距，读数变化', (t) async {
    t.view.physicalSize = const Size(800, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(body: buildLearnSim('ch05_lens_image_observation')),
      ),
    );
    for (var i = 0; i < 5; i++) {
      await t.pump(const Duration(milliseconds: 200));
    }
    expect(
      find.byKey(const Key('learn-sim-ch05_lens_image_observation')),
      findsOneWidget,
    );
    expect(find.byType(Scaffold), findsOneWidget);
    String readout() =>
        (t.widget(find.byKey(const Key('lens-sim-readout'))) as Text).data!;
    final before = readout();
    await t.drag(
      find.byKey(const Key('lens-sim-object')),
      const Offset(-400, 0),
    );
    await t.pump();
    expect(readout(), isNot(before));
    expect(find.byKey(const Key('lens-sim-diagram')), findsOneWidget);
  });
}
