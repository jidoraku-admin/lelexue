// MA-198「量具房」：各玩法的界面 golden 图（决定 0094：截图 = golden），390×844 与 360×640 各一张。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/length_judge.dart';
import 'package:lelexue_math/build/length_page.dart';
import 'package:material_ui/material_ui.dart';

List<LengthItem> _all() => parseLengthItems(
  File('assets/pep/g3a/data/math-g3-unit03-build-items.json')
      .readAsStringSync(),
);

Future<void> _tap(WidgetTester t, String key) async {
  final f = find.byKey(Key(key));
  await t.ensureVisible(f);
  await t.tap(f);
  await t.pump();
}

Future<void> _open(WidgetTester t, Size size, LengthItem it) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    MaterialApp(
      home: Scaffold(body: LengthPracticePage(items: [it])),
    ),
  );
  await t.pump();
}

Future<void> _shot(WidgetTester t, String name) => expectLater(
  find.byType(MaterialApp),
  matchesGoldenFile('goldens/ma198_$name.png'),
);

void main() {
  for (final size in const [Size(390, 844), Size(360, 640)]) {
    final tag = '${size.width.toInt()}x${size.height.toInt()}';

    testWidgets('先估后量：估对后摆出条块 $tag', (t) async {
      final it = _all().firstWhere((i) => i.mode == LengthMode.estimate);
      await _open(t, size, it);
      await _shot(t, 'estimate_ask_$tag');
      await _tap(t, 'length-estimate-${it.estimateAnswer}');
      for (var i = 0; i < 3; i++) {
        await _tap(t, 'length-add-cm');
      }
      await _shot(t, 'estimate_measure_$tag');
    });

    testWidgets('换条：10 根毫米条并成 1 根厘米条 $tag', (t) async {
      final it = _all().firstWhere((i) => i.exchange.contains('mm>cm'));
      await _open(t, size, it);
      for (var i = 0; i < 10; i++) {
        await _tap(t, 'length-add-mm');
      }
      await _shot(t, 'exchange_before_$tag');
      await _tap(t, 'length-exchange-mm>cm');
      await _shot(t, 'exchange_after_$tag');
    });

    testWidgets('比长短：点出更长的 $tag', (t) async {
      final it = _all().firstWhere((i) => i.mode == LengthMode.compare);
      await _open(t, size, it);
      for (final mm in [it.targetMm, it.compareTarget!.mm]) {
        for (var i = 0; i < mm ~/ 10; i++) {
          await _tap(t, 'length-add-cm');
        }
        for (var i = 0; i < mm % 10; i++) {
          await _tap(t, 'length-add-mm');
        }
        await _tap(t, 'length-check');
      }
      await _shot(t, 'compare_pick_$tag');
    });

    testWidgets('限块数：块数超限的提示 $tag', (t) async {
      final it = _all().firstWhere(
        (i) => i.mode == LengthMode.limit && i.targetMm == 18,
      );
      await _open(t, size, it);
      await _tap(t, 'length-add-cm');
      for (var i = 0; i < 8; i++) {
        await _tap(t, 'length-add-mm');
      }
      await _shot(t, 'limit_ok_$tag');
    });

    testWidgets('拼量带物品与对齐线 $tag', (t) async {
      final it = _all().firstWhere(
        (i) => i.mode == LengthMode.measure && i.object != null,
      );
      await _open(t, size, it);
      await _shot(t, 'measure_object_$tag');
    });
  }
}
