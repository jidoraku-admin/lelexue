// MA-103①：尺长较长的题（第 4 题起）毫米尺只标整十数字，刻度不再挤成一团（决定 0094：截图 = golden）。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/ruler_judge.dart';
import 'package:lelexue_math/build/ruler_page.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('刻度尺长题：画面可见，数字只标整十', (t) async {
    final all = parseRulerItems(
      File(
        'assets/pep/g3a/data/math-g3-unit03-ruler-items.json',
      ).readAsStringSync(),
    );
    final long = all.where((i) => i.rulerMm > 100).toList();
    expect(long, isNotEmpty);
    t.view.physicalSize = const Size(900, 1400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RulerPracticePage(items: [long.first], groupSize: 1),
        ),
      ),
    );
    await t.pump();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/ma103_ruler_long.png'),
    );
  });
}
