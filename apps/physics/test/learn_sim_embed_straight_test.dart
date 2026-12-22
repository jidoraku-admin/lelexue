import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/learn/learn_sim_registry.dart';
import 'package:material_ui/material_ui.dart';

// PH-IN-39 R0：学习屏内嵌直线传播只读观测（不带额外 Scaffold，不产生掌握事件）。
void main() {
  testWidgets('ch04_straight_light 只读嵌入：预测后出现孔位档', (t) async {
    t.view.physicalSize = const Size(800, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
        home: Scaffold(body: buildLearnSim('ch04_straight_light'))));
    for (var i = 0; i < 5; i++) {
      await t.pump(const Duration(milliseconds: 200));
    }
    expect(find.byKey(const Key('learn-sim-ch04_straight_light')),
        findsOneWidget);
    expect(find.byType(Scaffold), findsOneWidget);
    await t.tap(find.byKey(const Key('light-predict-appears')));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const Key('light-level-0')), findsOneWidget);
  });
}
