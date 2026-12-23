import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/learn/learn_sim_balance.dart';
import 'package:lelexue_physics/learn/learn_sim_registry.dart';
import 'package:material_ui/material_ui.dart';

// PH-IN-39 R0：学习屏内嵌天平只读演示。
void main() {
  test('横梁状态与倾角', () {
    expect(balanceState(23, 10), contains('偏向左盘'));
    expect(balanceState(23, 30), contains('偏向右盘'));
    expect(balanceState(23, 23), contains('平衡'));
    expect(balanceAngle(23, 23), 0);
    expect(balanceAngle(1000, 0), 0.25);
  });

  testWidgets('ch06_balance 只读嵌入：加砝码直到平衡', (t) async {
    t.view.physicalSize = const Size(800, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(home: Scaffold(body: buildLearnSim('ch06_balance'))),
    );
    for (var i = 0; i < 5; i++) {
      await t.pump(const Duration(milliseconds: 200));
    }
    expect(find.byKey(const Key('learn-sim-ch06_balance')), findsOneWidget);
    String readout() =>
        (t.widget(find.byKey(const Key('balance-readout'))) as Text).data!;
    expect(readout(), contains('偏向左盘'));
    for (final w in [20, 1, 1, 1]) {
      await t.tap(find.byKey(Key('balance-add-$w')));
      await t.pump();
    }
    expect(readout(), contains('共 23 g'));
    expect(readout(), contains('横梁平衡'));
    await t.tap(find.byKey(const Key('balance-add-5')));
    await t.pump();
    expect(readout(), contains('偏向右盘'));
    expect(find.byKey(const Key('balance-canvas')), findsOneWidget);
  });
}
