import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/ch03_workshop_kitchen.dart';
import 'package:lelexue_physics/ch03_workshop_kitchen_page.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final src = File('assets/pep/g8a/data/ch03-workshop-kitchen.json')
      .readAsStringSync();
  final data = parseKitchenData(src);
  const good = {
    'heat': 'low-after-boil',
    'lid': 'lid-on',
    'prep': 'thaw-first',
  };

  test('数据：3 槽，每槽有合理与不合理部件', () {
    expect(data.slots.length, 3);
    for (final s in data.slots) {
      final ps = data.parts.where((p) => s.acceptsKind.contains(p.part.kind));
      expect(ps.any((p) => p.tier == 2), isTrue);
      expect(ps.any((p) => p.tier == 0), isTrue);
    }
  });

  test('判定：3 槽均合理才全对，逐槽标记', () {
    expect(data.judge(good).correct, isTrue);
    final r = data.judge({...good, 'lid': 'lid-off'});
    expect(r.correct, isFalse);
    expect(r.perSlot!['lid'], isFalse);
    expect(r.perSlot!['heat'], isTrue);
    expect(data.judge({...good}..remove('prep')).correct, isFalse);
  });

  test('煮开时间与变化方向由档位推出', () {
    expect(data.boilMinutes(good), 6);
    expect(data.timeChange(good), 'shorter');
    expect(data.timeChange({...good, 'lid': 'lid-off'}), 'shorter');
    final bad = {'heat': 'always-high', 'lid': 'lid-off', 'prep': 'ice-direct'};
    expect(data.boilMinutes(bad), 18);
    expect(data.timeChange(bad), 'longer');
    expect(data.timeChange({...bad, 'lid': 'lid-on'}), 'longer');
    expect(data.timeChange({}), 'longer');
  });

  test('星级：第 1–2 次且预测对 3★；第 3–4 次或预测错 2★；其余 1★', () {
    expect(KitchenData.stars(attempt: 2, predictionOk: true), 3);
    expect(KitchenData.stars(attempt: 2, predictionOk: false), 2);
    expect(KitchenData.stars(attempt: 4, predictionOk: true), 2);
    expect(KitchenData.stars(attempt: 5, predictionOk: true), 1);
  });

  testWidgets('页面：开始后进入排序步骤', (tester) async {
    tester.view.physicalSize = const Size(900, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(home: Ch03WorkshopKitchenPage(source: src)),
    );
    expect(find.byKey(const Key('w3-start')), findsOneWidget);
    await tester.tap(find.byKey(const Key('w3-start')));
    await tester.pump();
    expect(find.byKey(const Key('w3-sort')), findsOneWidget);
  });

  test('页面文案来自数据：占位符全部代入，缺键即报错', () {
    for (final k in kitchenTextKeys) {
      final t = data.text(k, {
        'q': 'Q',
        'minutes': 1,
        'base': 2,
        'why': 'W',
        'stars': 3,
        'attempt': 1,
        'result': 'R',
        'slot': 'S',
        'part': 'P',
        'verdict': 'V',
        'hint': 'H',
      });
      expect(t, isNotEmpty);
      expect(t.contains('{'), isFalse, reason: k);
    }
    expect(
      () => parseKitchenData(src.replaceAll('"takeaway"', '"takeawayX"')),
      throwsFormatException,
    );
  });
}
