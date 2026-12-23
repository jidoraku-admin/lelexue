import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/learn/learn_sim_eye.dart';
import 'package:lelexue_physics/learn/learn_sim_registry.dart';
import 'package:material_ui/material_ui.dart';

// PH-IN-39 R0：学习屏内嵌眼睛成像只读演示。
void main() {
  test('近视像在前、远视像在后、矫正后落在视网膜上', () {
    expect(eyeImageOffset(EyeKind.myopia, corrected: false), lessThan(0));
    expect(eyeImageOffset(EyeKind.hyperopia, corrected: false), greaterThan(0));
    expect(eyeImageOffset(EyeKind.myopia, corrected: true), 0);
    expect(eyeImageOffset(EyeKind.hyperopia, corrected: true), 0);
  });

  testWidgets('ch05_eye 只读嵌入：选眼型与矫正，读数随之变化', (t) async {
    t.view.physicalSize = const Size(800, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(home: Scaffold(body: buildLearnSim('ch05_eye'))),
    );
    for (var i = 0; i < 5; i++) {
      await t.pump(const Duration(milliseconds: 200));
    }
    expect(find.byKey(const Key('learn-sim-ch05_eye')), findsOneWidget);
    String readout() =>
        (t.widget(find.byKey(const Key('eye-readout'))) as Text).data!;
    await t.tap(find.byKey(const Key('eye-myopia')));
    await t.pump();
    expect(readout(), contains('视网膜前'));
    await t.tap(find.byKey(const Key('eye-correct')));
    await t.pump();
    expect(readout(), contains('凹透镜'));
    expect(readout(), contains('看清'));
    await t.tap(find.byKey(const Key('eye-hyperopia')));
    await t.pump();
    expect(readout(), contains('视网膜后'));
    expect(find.byKey(const Key('eye-canvas')), findsOneWidget);
  });
}
