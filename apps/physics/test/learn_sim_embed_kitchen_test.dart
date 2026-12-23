import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/learn/learn_sim_kitchen.dart';
import 'package:lelexue_physics/learn/learn_sim_registry.dart';
import 'package:material_ui/material_ui.dart';

// PH-IN-39 R0：学习屏内嵌厨房物态变化只读演示。
void main() {
  test('吸放热与物态变化对应', () {
    expect(kitchenSummary(0), contains('熔化'));
    expect(kitchenSummary(0), contains('吸热'));
    expect(kitchenSummary(2), contains('液化'));
    expect(kitchenSummary(2), contains('放热'));
  });

  testWidgets('ch03_kitchen_workshop 只读嵌入：换现象读数变化', (t) async {
    t.view.physicalSize = const Size(800, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(body: buildLearnSim('ch03_kitchen_workshop')),
      ),
    );
    for (var i = 0; i < 5; i++) {
      await t.pump(const Duration(milliseconds: 200));
    }
    expect(
      find.byKey(const Key('learn-sim-ch03_kitchen_workshop')),
      findsOneWidget,
    );
    String readout() =>
        (t.widget(find.byKey(const Key('kitchen-readout'))) as Text).data!;
    expect(readout(), contains('熔化'));
    await t.tap(find.byKey(const Key('kitchen-2')));
    await t.pump();
    expect(readout(), contains('放热'));
  });
}
