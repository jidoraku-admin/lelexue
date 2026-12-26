// PH-IN-110：章 Boss 归类闯关——六章数据可读；全对通过、故意答错未通过可再挑战、拖拽可放入。
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/boss/basket_boss.dart';
import 'package:shared/animation/animation.dart';

BasketBossData load(int n) => parseBasketBoss(
  File('assets/pep/g8a/data/bossbasket-ch0$n.json').readAsStringSync(),
);

Widget host(BasketBossData d, {VoidCallback? onPassed}) => MaterialApp(
  home: BasketBossPage(data: d, chapter: 1, onPassed: onPassed),
);

/// 当前卡片的正确筐：卡片文字在数据里找。
String correctBasket(BasketBossData d, WidgetTester t) {
  final text = (t.widget(find.descendant(
    of: find.byKey(const Key('basket-card')),
    matching: find.byType(Text),
  )) as Text).data!;
  for (final r in d.rounds) {
    for (final c in r.cards) {
      if (c.text == text) return c.basket;
    }
  }
  throw StateError('找不到卡片 $text');
}

String wrongBasket(BasketBossData d, WidgetTester t) {
  final right = correctBasket(d, t);
  final text = (t.widget(find.descendant(
    of: find.byKey(const Key('basket-card')),
    matching: find.byType(Text),
  )) as Text).data!;
  for (final r in d.rounds) {
    if (r.cards.any((c) => c.text == text)) {
      return r.baskets.keys.firstWhere((k) => k != right);
    }
  }
  throw StateError('x');
}

Future<void> playAll(
  WidgetTester t,
  BasketBossData d, {
  required bool correct,
}) async {
  for (var i = 0; i < d.total; i++) {
    final b = correct ? correctBasket(d, t) : wrongBasket(d, t);
    await t.tap(find.byKey(Key('basket-$b')));
    await t.pump();
    expect(find.byKey(const Key('basket-feedback')), findsOneWidget);
    await t.ensureVisible(find.byKey(const Key('basket-next')));
    await t.tap(find.byKey(const Key('basket-next')));
    await t.pump();
  }
}

void main() {
  storyTests();
  bestTests();
  test('归类 Boss 数据（一、四、五、六章）都能读，卡片不少于 15 张（第一章 4 轮，其余 3 轮；二三章 Boss 改用操作游戏）', () {
    for (final n in [1, 4, 5, 6]) {
      final d = load(n);
      expect(d.rounds.length, n == 1 ? 4 : 3, reason: 'ch$n');
      expect(d.total, greaterThanOrEqualTo(15), reason: 'ch$n');
    }
  });

  testWidgets('全答对：Boss 被击败，通过回调一次，出现统一结算页', (t) async {
    final d = load(5);
    var passed = 0;
    await t.binding.setSurfaceSize(const Size(390, 1400));
    await t.pumpWidget(host(d, onPassed: () => passed++));
    await playAll(t, d, correct: true);
    expect(passed, 1);
    expect(find.byKey(const Key('basket-settlement')), findsOneWidget);
  });

  testWidgets('全答错：未通过，列出薄弱点；再挑战回到第 1 轮且不回调通过', (t) async {
    final d = load(4);
    var passed = 0;
    await t.binding.setSurfaceSize(const Size(390, 1400));
    await t.pumpWidget(host(d, onPassed: () => passed++));
    await playAll(t, d, correct: false);
    expect(passed, 0);
    expect(find.byKey(const Key('basket-failed')), findsOneWidget);
    expect(find.textContaining('光的直线传播、反射与折射'), findsWidgets);
    await t.tap(find.byKey(const Key('basket-retry')));
    await t.pump();
    expect(find.textContaining('第 1 / 3 轮'), findsOneWidget);
    expect(find.byKey(const Key('basket-card')), findsOneWidget);
  });

  testWidgets('拖卡片到筐里也算作答；答错时给出正确的筐', (t) async {
    final d = load(1);
    await t.binding.setSurfaceSize(const Size(390, 1400));
    await t.pumpWidget(host(d));
    final wrong = wrongBasket(d, t);
    await t.drag(find.byKey(const Key('basket-card')),
        t.getCenter(find.byKey(Key('basket-$wrong'))) -
            t.getCenter(find.byKey(const Key('basket-card'))));
    await t.pump();
    expect(find.textContaining('放错了，应放进'), findsOneWidget);
  });

  test('数据校验：卡片指向不存在的筐会报错', () {
    expect(
      () => parseBasketBoss(
        File('assets/pep/g8a/data/bossbasket-ch01.json')
            .readAsStringSync()
            .replaceFirst('"basket": "mm"', '"basket": "zz"'),
      ),
      throwsFormatException,
    );
  });
}

void bestTests() {
  testWidgets('再挑战打得差：结算按历史最好的一次算，星级只升不降', (t) async {
    resetBasketBossBestForTest();
    final d = load(5);
    await t.binding.setSurfaceSize(const Size(390, 1400));
    // 第一次：全对。
    await t.pumpWidget(host(d));
    await playAll(t, d, correct: true);
    expect(find.textContaining('造成 ${d.total} 点伤害'), findsOneWidget);
    // 第二次进入：只错一张，仍然通过，但结算显示第一次的最好成绩。
    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(host(d));
    var first = true;
    for (var i = 0; i < d.total; i++) {
      final b = first ? wrongBasket(d, t) : correctBasket(d, t);
      first = false;
      await t.tap(find.byKey(Key('basket-$b')));
      await t.pump();
      await t.ensureVisible(find.byKey(const Key('basket-next')));
      await t.tap(find.byKey(const Key('basket-next')));
      await t.pump();
    }
    expect(find.byKey(const Key('basket-settlement')), findsOneWidget);
    expect(find.textContaining('造成 ${d.total} 点伤害'), findsOneWidget);
    resetBasketBossBestForTest();
  });
}

void storyTests() {
  testWidgets('带故事的章 Boss 有「看故事」入口，不带故事的没有', (t) async {
    final d = load(6);
    await t.binding.setSurfaceSize(const Size(390, 1400));
    await t.pumpWidget(MaterialApp(
      home: BasketBossPage(
        data: d,
        chapter: 6,
        story: (
          load: () async => throw StateError('不读'),
          pick: (a) => a,
          service: () => throw StateError('不用'),
          animationKey: AnimationKey('t'),
        ),
      ),
    ));
    expect(find.byKey(const Key('boss-story-open')), findsOneWidget);
    await t.pumpWidget(host(d));
    expect(find.byKey(const Key('boss-story-open')), findsNothing);
  });
}
