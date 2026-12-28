// MA-199：分数条工坊三种新玩法（拼成 1、排大小、验算说法）的 golden 图（决定 0094：截图 = golden）。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/fraction_ops_judge.dart';
import 'package:lelexue_math/build/fraction_ops_page.dart';
import 'package:material_ui/material_ui.dart';

FractionOpsItem _first(FractionOpsMode m, {bool? claimCorrect}) =>
    parseFractionOpsItems(
      File('assets/pep/g3a/data/math-g3-unit06-fraction-ops-items.json')
          .readAsStringSync(),
    ).firstWhere(
      (i) =>
          i.mode == m &&
          (claimCorrect == null || i.claimCorrect == claimCorrect),
    );

Future<void> _pump(WidgetTester t, FractionOpsItem it, Size s) async {
  t.view.physicalSize = s;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    MaterialApp(
      home: Scaffold(body: FractionOpsPracticePage(items: [it])),
    ),
  );
}

Future<void> _tap(WidgetTester t, String key) async {
  await t.tap(find.byKey(Key(key)));
  await t.pump();
}

void main() {
  const phone = Size(390, 844);

  testWidgets('拼成 1：涂满整条出现「= 1」，答对后复述算式', (t) async {
    final it = _first(FractionOpsMode.fillWhole);
    await _pump(t, it, phone);
    for (var i = it.a; i < it.denominator; i++) {
      await _tap(t, 'fops-result-cell-$i');
    }
    await _tap(t, 'fops-check');
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/ma199_fill_whole.png'),
    );
  });

  testWidgets('排大小：排到一半（第 1 位已放，取回键在位置上）', (t) async {
    final it = _first(FractionOpsMode.order);
    await _pump(t, it, phone);
    await _tap(t, 'fops-order-bar-${it.orderAnswer[0]}');
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/ma199_order_half.png'),
    );
  });

  testWidgets('排大小：排对后亮出份数', (t) async {
    final it = _first(FractionOpsMode.order);
    await _pump(t, it, phone);
    for (final i in it.orderAnswer) {
      await _tap(t, 'fops-order-bar-$i');
    }
    await _tap(t, 'fops-check');
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/ma199_order_solved.png'),
    );
  });

  testWidgets('验算说法：涂出 3/5，判「她的答案不对」，答对后复述正确说法', (t) async {
    final it = _first(FractionOpsMode.verify, claimCorrect: false);
    await _pump(t, it, phone);
    for (var i = 0; i < it.targetShaded; i++) {
      await _tap(t, 'fops-result-cell-$i');
    }
    await _tap(t, 'fops-verify-wrong');
    await _tap(t, 'fops-check');
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/ma199_verify_wrong_claim.png'),
    );
  });

  testWidgets('360×640 小屏：拼成 1 题底栏按钮在屏内', (t) async {
    final it = _first(FractionOpsMode.fillWhole);
    await _pump(t, it, const Size(360, 640));
    await _tap(t, 'fops-result-cell-${it.a}');
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/ma199_fill_whole_360.png'),
    );
  });
}
