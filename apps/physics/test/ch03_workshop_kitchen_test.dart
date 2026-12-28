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

  test('PH-IN-165：设计步的槽位带标签；总结覆盖升华与凝华', () {
    expect(data.slots.map((s) => s.label), ['火力', '锅盖', '食材处理']);
    final all = [data.summary, ...data.summaryMore];
    expect(all.length, 3);
    final text = all.map((q) => q.q + q.options.join()).join();
    expect(text.contains('升华'), isTrue);
    expect(text.contains('凝华'), isTrue);
    expect(data.text('takeaway').contains('升华'), isTrue);
    expect(data.text('takeaway').contains('凝华'), isTrue);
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

  testWidgets('PH-IN-165：总结三题依次作答，答对才可下一题，最后一题才有完成', (tester) async {
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Ch03WorkshopKitchenPage(source: src, startAtSummary: true),
      ),
    );
    final all = [data.summary, ...data.summaryMore];
    for (var step = 0; step < all.length; step++) {
      final q = all[step];
      String k(int i) => step == 0 ? 'w3-sum-$i' : 'w3-sum$step-$i';
      final wrong = q.answer == 0 ? 1 : 0;
      await tester.tap(find.byKey(Key(k(wrong))));
      await tester.pump();
      expect(find.byKey(const Key('w3-sum-next')), findsNothing);
      expect(find.byKey(const Key('w3-finish')), findsNothing);
      await tester.tap(find.byKey(Key(k(q.answer))));
      await tester.pump();
      if (step == 0) {
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/ph_in_165_kitchen_summary.png'),
        );
      }
      final last = step == all.length - 1;
      final btn = find.byKey(Key(last ? 'w3-finish' : 'w3-sum-next'));
      await tester.ensureVisible(btn);
      await tester.tap(btn);
      await tester.pump();
    }
    expect(find.byType(Ch03WorkshopDoneView), findsOneWidget);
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
