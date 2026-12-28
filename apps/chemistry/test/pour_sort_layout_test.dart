import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/pour_sort_model.dart';
import 'package:lelexue_chemistry/scoring/chemistry_scoring.dart';
import 'package:lelexue_chemistry/slices/pour_sort/pour_sort_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';

/// 倒水分类的版面稳定：放对、放错、出现讲解后，瓶子的位置和大小都不变，不会下移或变高。
void main() {
  testWidgets('放进物品、出现讲解后，瓶子位置和大小不变', (t) async {
    final level = parsePourLevels(
      File('assets/rj/g9a/data/chemistry_pour_sort.json').readAsStringSync(),
    ).first;
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        home: PourSortPage(
          scoring: ChemistryScoring(userId: UserId('u')),
          level: level,
        ),
      ),
    );
    Map<String, Rect> bottles() => {
      for (final b in level.bottles)
        b.id: t.getRect(find.byKey(Key('ps-bottle-${b.id}'))),
    };
    final before = bottles();
    // 先放错一次（出现讲解），再按顺序放对前两个物品。
    final first = level.items.first;
    final wrong = level.bottles.firstWhere((b) => b.id != first.bottleId);
    await t.tap(find.byKey(Key('ps-item-${first.id}')));
    await t.pump();
    await t.tap(find.byKey(Key('ps-bottle-${wrong.id}')));
    await t.pump(const Duration(milliseconds: 900));
    expect(find.byKey(const Key('ps-note')), findsOneWidget);
    expect(bottles(), before);
    for (final it in level.items.take(3)) {
      await t.tap(find.byKey(Key('ps-item-${it.id}')));
      await t.pump();
      await t.tap(find.byKey(Key('ps-bottle-${it.bottleId}')));
      await t.pump(const Duration(milliseconds: 900));
      expect(bottles(), before, reason: '放进 ${it.label} 后');
    }
  });

  testWidgets('矮屏 360×560：前几件物品一开始就露得出来、点得到', (t) async {
    final level = parsePourLevels(
      File('assets/rj/g9a/data/chemistry_pour_sort.json').readAsStringSync(),
    ).first;
    t.view.physicalSize = const Size(360, 560);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        home: PourSortPage(
          scoring: ChemistryScoring(userId: UserId('u')),
          level: level,
        ),
      ),
    );
    await t.pump();
    for (final it in level.items.take(3)) {
      final r = t.getRect(find.byKey(Key('ps-item-${it.id}')));
      expect(r.bottom <= 560, isTrue, reason: '${it.label} $r');
    }
    for (final b in level.bottles) {
      final r = t.getRect(find.byKey(Key('ps-bottle-${b.id}')));
      expect(r.bottom <= 560 && r.top >= 0, isTrue, reason: '${b.id} $r');
    }
    // 其余物品可在物品区里滚动到。
    final last = level.items.last;
    await t.ensureVisible(find.byKey(Key('ps-item-${last.id}')));
    await t.pump();
    expect(
      t.getRect(find.byKey(Key('ps-item-${last.id}'))).bottom <= 560,
      isTrue,
    );
  });
}
