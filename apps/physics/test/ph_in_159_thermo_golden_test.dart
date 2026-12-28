// PH-IN-159（决定 0094）：温度计概念关滑块旁的「−1 ℃ / +1 ℃」微调按钮 golden。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/concept_ops/thermo_bench_page.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('温度计：微调按钮 golden（390 宽，点两下 +1 后）', (t) async {
    final d = ThermoBenchData.parse(
      File('assets/pep/g8a/data/thermobench-ch03.json').readAsStringSync(),
    );
    t.view.physicalSize = const Size(390, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: ThermoBenchPage(data: d),
      ),
    );
    await t.tap(find.byKey(const Key('thermo-plus')));
    await t.pump();
    await t.tap(find.byKey(const Key('thermo-plus')));
    await t.pump();
    expect(find.textContaining('22 ℃'), findsWidgets);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/ph_in_159_thermo_steps.png'),
    );
  });
}
