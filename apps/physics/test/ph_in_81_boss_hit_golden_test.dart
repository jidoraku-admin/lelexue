import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/boss_figure.dart';

// PH-IN-81 ⑤（决定 0094）：Boss 被打中瞬间（闪红+抖动、眼睛眯起）的 golden。
void main() {
  testWidgets('Boss 被打中瞬间 golden（闪红）', (tester) async {
    tester.view.physicalSize = const Size(300, 200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    Widget app(int hp) => MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(body: BossFigure(hp: hp, maxHp: 6)),
    );
    await tester.pumpWidget(app(4));
    await tester.pumpWidget(app(3));
    await tester.pump(const Duration(milliseconds: 100));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/ph_in_81_boss_hit.png'),
    );
    await tester.pump(const Duration(milliseconds: 500));
  });
}
