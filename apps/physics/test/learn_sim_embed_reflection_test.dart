import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/ch04_reflection_observation.dart';
import 'package:lelexue_physics/learn/learn_sim_registry.dart';
import 'package:material_ui/material_ui.dart';

// PH-IN-39 R0：学习屏内嵌光的反射只读观测（不带额外 Scaffold，无进度回调）。
void main() {
  testWidgets('ch04_reflection_observation 只读嵌入：预测后出现对照按钮', (t) async {
    t.view.physicalSize = const Size(800, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(body: buildLearnSim('ch04_reflection_observation')),
      ),
    );
    for (var i = 0; i < 5; i++) {
      await t.pump(const Duration(milliseconds: 200));
    }
    expect(
      find.byKey(const Key('learn-sim-ch04_reflection_observation')),
      findsOneWidget,
    );
    expect(find.byType(Scaffold), findsOneWidget);
    await t.tap(find.byKey(Key('refl-rel-${AngleRelation.values.first.name}')));
    await t.pump(const Duration(milliseconds: 300));
    final deg = find.byWidgetPredicate(
      (w) =>
          w.key is ValueKey &&
          '${(w.key as ValueKey).value}'.startsWith('refl-deg-'),
    );
    await t.tap(deg.first);
    await t.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const Key('refl-compare')), findsOneWidget);
  });
}
