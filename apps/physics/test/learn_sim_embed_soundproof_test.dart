import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/learn/learn_sim_registry.dart';
import 'package:lelexue_physics/learn/learn_sim_soundproof.dart';
import 'package:material_ui/material_ui.dart';

// PH-IN-39 R0：学习屏内嵌隔音材料只读演示。
void main() {
  test('隔声档越高噪声越小', () {
    expect(soundInside(0), 65);
    expect(soundInside(2), 35);
    expect(soundInside(2), lessThan(soundInside(1)));
  });

  testWidgets('ch02_soundproof_workshop 只读嵌入：换材料读数变化', (t) async {
    t.view.physicalSize = const Size(800, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(body: buildLearnSim('ch02_soundproof_workshop')),
      ),
    );
    for (var i = 0; i < 5; i++) {
      await t.pump(const Duration(milliseconds: 200));
    }
    expect(
      find.byKey(const Key('learn-sim-ch02_soundproof_workshop')),
      findsOneWidget,
    );
    String readout() =>
        (t.widget(find.byKey(const Key('soundproof-readout'))) as Text).data!;
    expect(readout(), contains('65'));
    await t.tap(find.byKey(const Key('soundproof-2')));
    await t.pump();
    expect(readout(), contains('35'));
  });
}
