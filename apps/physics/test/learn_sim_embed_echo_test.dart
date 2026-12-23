import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/learn/learn_sim_echo.dart';
import 'package:lelexue_physics/learn/learn_sim_registry.dart';
import 'package:material_ui/material_ui.dart';

// PH-IN-39 R0：学习屏内嵌回声只读演示。
void main() {
  test('回声时间与可分辨判定', () {
    expect(echoDelay(34), closeTo(0.2, 1e-9));
    expect(echoAudible(17), isTrue);
    expect(echoAudible(10), isFalse);
  });

  testWidgets('ch02_echo 只读嵌入：点距离，读数随之变化', (t) async {
    t.view.physicalSize = const Size(800, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(home: Scaffold(body: buildLearnSim('ch02_echo'))),
    );
    for (var i = 0; i < 5; i++) {
      await t.pump(const Duration(milliseconds: 200));
    }
    expect(find.byKey(const Key('learn-sim-ch02_echo')), findsOneWidget);
    String readout() =>
        (t.widget(find.byKey(const Key('echo-sim-readout'))) as Text).data!;
    final before = readout();
    await t.tap(find.byKey(const Key('echo-sim-d-4')));
    await t.pump();
    expect(readout(), isNot(before));
    expect(readout(), contains('0.40'));
    await t.tap(find.byKey(const Key('echo-sim-d-0')));
    await t.pump();
    expect(readout(), contains('混在一起'));
  });
}
