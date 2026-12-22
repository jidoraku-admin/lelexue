import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/learn/learn_sim_registry.dart';
import 'package:material_ui/material_ui.dart';

// PH-IN-39 R0：学习屏内嵌沸腾曲线只读观测（不带额外 Scaffold，不产生掌握事件）。
void main() {
  testWidgets('ch03_boiling 只读嵌入：预测后出现步进', (t) async {
    t.view.physicalSize = const Size(800, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
        home: Scaffold(body: buildLearnSim('ch03_boiling_observation'))));
    for (var i = 0; i < 5; i++) {
      await t.pump(const Duration(milliseconds: 200));
    }
    expect(find.byKey(const Key('learn-sim-ch03_boiling_observation')),
        findsOneWidget);
    expect(find.byType(Scaffold), findsOneWidget);
    await t.tap(find.byKey(const Key('boil-predict-rising')));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const Key('boil-next')), findsOneWidget);
  });
}
