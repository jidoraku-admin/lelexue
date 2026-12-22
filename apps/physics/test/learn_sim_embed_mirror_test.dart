import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/learn/learn_sim_registry.dart';
import 'package:material_ui/material_ui.dart';

// PH-IN-39 R0：学习屏内嵌平面镜成像只读观测（不带额外 Scaffold，无进度回调）。
void main() {
  testWidgets('ch04_mirror_image_observation 只读嵌入：预测后可调物距并看到示意图', (t) async {
    t.view.physicalSize = const Size(800, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(body: buildLearnSim('ch04_mirror_image_observation')),
      ),
    );
    for (var i = 0; i < 5; i++) {
      await t.pump(const Duration(milliseconds: 200));
    }
    expect(
      find.byKey(const Key('learn-sim-ch04_mirror_image_observation')),
      findsOneWidget,
    );
    expect(find.byType(Scaffold), findsOneWidget);
    Finder byPrefix(String p) => find.byWidgetPredicate(
      (w) => w.key is ValueKey && '${(w.key as ValueKey).value}'.startsWith(p),
    );
    await t.tap(byPrefix('mirror-guess-').first);
    await t.pump(const Duration(milliseconds: 300));
    await t.tap(byPrefix('mirror-set-').first);
    await t.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const Key('mirror-diagram')), findsOneWidget);
  });
}
