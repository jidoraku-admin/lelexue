import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/learn/learn_sim_refraction.dart';
import 'package:lelexue_physics/learn/learn_sim_registry.dart';
import 'package:material_ui/material_ui.dart';

// PH-IN-39 R0：学习屏内嵌折射只读演示。
void main() {
  test('斯涅尔定律：空气入水折射角小于入射角，水入空气可全反射', () {
    final r = refractionAngleDeg(45, 1.0, 1.33)!;
    expect(r, lessThan(45));
    expect(r, closeTo(32.1, 0.2));
    expect(refractionAngleDeg(60, 1.33, 1.0), isNull);
  });

  testWidgets('ch04_refraction_observation 只读嵌入：切介质、拖角度，读数变化', (t) async {
    t.view.physicalSize = const Size(800, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(body: buildLearnSim('ch04_refraction_observation')),
      ),
    );
    for (var i = 0; i < 5; i++) {
      await t.pump(const Duration(milliseconds: 200));
    }
    expect(
      find.byKey(const Key('learn-sim-ch04_refraction_observation')),
      findsOneWidget,
    );
    expect(find.byType(Scaffold), findsOneWidget);
    String readout() =>
        (t.widget(find.byKey(const Key('refraction-readout'))) as Text).data!;
    final before = readout();
    await t.drag(
      find.byKey(const Key('refraction-angle')),
      const Offset(200, 0),
    );
    await t.pump();
    expect(readout(), isNot(before));
    await t.tap(find.byKey(const Key('refraction-pair-1')));
    await t.pump();
    expect(find.byKey(const Key('refraction-diagram')), findsOneWidget);
  });
}
