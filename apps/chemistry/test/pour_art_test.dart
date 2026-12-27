import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/pour_sort_model.dart';
import 'package:lelexue_chemistry/scoring/chemistry_scoring.dart';
import 'package:lelexue_chemistry/slices/lab_art/lab_art.dart';
import 'package:lelexue_chemistry/slices/pour_sort/pour_sort_page.dart';
import 'package:shared/core/core.dart';

/// 氧气收集关现在是看气泡的操作玩法（mode=collect），但它的六个物品仍带仪器线图；
/// 这里用同样的物品拼成一个普通倒水分类关，继续检查「物品牌上有线图」这件事。
PourLevel _k001() {
  final l = parsePourLevels(
    File('assets/rj/g9a/data/chemistry_pour_sort.json').readAsStringSync(),
  ).firstWhere((l) => l.id == 'ps-u02-k001');
  return PourLevel(
    id: l.id,
    knowledgePointId: l.knowledgePointId,
    level: l.level,
    title: l.title,
    explain: l.explain,
    bottles: l.bottles,
    items: l.items,
  );
}

void main() {
  test('氧气收集关：六项都配了仪器线图名，且都是真实的仪器', () {
    final l = _k001();
    expect(l.items.length, 6);
    for (final i in l.items) {
      expect(i.art, isNotEmpty, reason: i.id);
      expect(
        LabInstrument.values.map((e) => e.name),
        contains(i.art),
        reason: i.id,
      );
    }
  });

  testWidgets('氧气收集关：物品牌上有线图，倒对后瓶里液面升起', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final l = _k001();
    await t.pumpWidget(
      MaterialApp(
        home: PourSortPage(
          scoring: ChemistryScoring(
            userId: UserId('u'),
            reviewInterval: const Duration(days: 3),
          ),
          level: l,
        ),
      ),
    );
    expect(find.byKey(const Key('ps-art-dense')), findsOneWidget);
    for (final id in ['insol', 'exp25']) {
      final it = l.items.firstWhere((x) => x.id == id);
      await t.ensureVisible(find.byKey(Key('ps-item-$id')));
      await t.tap(find.byKey(Key('ps-item-$id')));
      await t.pump();
      await t.tap(find.byKey(Key('ps-bottle-${it.bottleId}')));
      await t.pump(const Duration(milliseconds: 900));
    }
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/pour_art_k001.png'),
    );
  });
}
