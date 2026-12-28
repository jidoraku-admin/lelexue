import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/pour_sort_model.dart';
import 'package:lelexue_chemistry/scoring/chemistry_scoring.dart';
import 'package:lelexue_chemistry/slices/lab_art/lab_art.dart';
import 'package:lelexue_chemistry/slices/pour_sort/pour_sort_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';

PourLevel _med() => parsePourLevels(
  File('assets/rj/g9a/data/chemistry_pour_sort.json').readAsStringSync(),
).firstWhere((l) => l.id == 'ps-u01-k002-b');

void main() {
  test('药品取用关：每项有图和后果动画，瓶子项数不等且都不少于 2 项，含对的做法', () {
    final l = _med();
    final counts = <String, int>{for (final b in l.bottles) b.id: 0};
    for (final i in l.items) {
      counts[i.bottleId] = counts[i.bottleId]! + 1;
      expect(i.art, isNotEmpty, reason: '${i.id} 没有图');
      expect(
        LabInstrument.values.map((e) => e.name),
        contains(i.art),
        reason: i.id,
      );
      expect(
        const {'stain', 'overflow', 'blister', 'ok'},
        contains(i.fx),
        reason: '${i.id} 没有后果动画',
      );
    }
    counts.forEach((b, c) => expect(c, greaterThanOrEqualTo(2), reason: b));
    expect(counts.values.toSet().length, greaterThan(1), reason: '每瓶项数应不等');
    expect(counts.containsKey('fine'), isTrue);
    // 瓶名只写后果，不带任何具体做法。
    for (final b in l.bottles) {
      expect(b.name.length, lessThanOrEqualTo(6), reason: b.name);
    }
  });

  testWidgets('放对一项后，瓶里演示后果小动画，放错没有', (t) async {
    t.view.physicalSize = const Size(390, 1600);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final l = _med();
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
    final p1 = l.items.firstWhere((i) => i.id == 'p1');
    Future<void> put(PourItem i, String bottle) async {
      await t.ensureVisible(find.byKey(Key('ps-item-${i.id}')));
      await t.tap(find.byKey(Key('ps-item-${i.id}')));
      await t.pump();
      await t.ensureVisible(find.byKey(Key('ps-bottle-$bottle')));
      await t.tap(find.byKey(Key('ps-bottle-$bottle')));
      await t.pump(const Duration(milliseconds: 100));
    }

    await put(p1, 'waste'); // 放错
    expect(find.byKey(const Key('ps-fx-waste')), findsNothing);
    await t.pump(const Duration(seconds: 2));
    await put(p1, 'pollute'); // 放对
    expect(find.byKey(const Key('ps-fx-pollute')), findsOneWidget);
    // 后果也直接演示在刚放进去的药品／试管图上（C-IN-246）。
    expect(find.byKey(const Key('ps-item-fx-p1')), findsOneWidget);
    await t.pump(const Duration(milliseconds: 500));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/pour_consequence_stain.png'),
    );
    await t.pump(const Duration(seconds: 2));
    expect(find.byKey(const Key('ps-fx-pollute')), findsNothing);
    expect(find.byKey(const Key('ps-item-fx-p1')), findsNothing);
  });
}
