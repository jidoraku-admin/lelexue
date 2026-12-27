// PH-IN-154：第一章 Boss、归类 Boss、选择关打到结算页，并经 PhysicsSettleScope 上报恰好一次。
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/boss/basket_boss.dart';
import 'package:lelexue_physics/ch01_boss_page.dart';
import 'package:lelexue_physics/choice_level_page.dart';
import 'package:lelexue_physics/core/settle_scope.dart';
import 'package:lelexue_physics/data/choice_level.dart';
import 'package:lelexue_physics/physics_settlement.dart';
import 'package:material_ui/material_ui.dart';

import 'support/ch01_fixture.dart';
import 'support/lamp_texts_fixture.dart';

Future<List<int>> _mount(WidgetTester t, Widget page) async {
  await t.binding.setSurfaceSize(const Size(390, 1800));
  addTearDown(() => t.binding.setSurfaceSize(null));
  final calls = <int>[];
  await t.pumpWidget(
    MaterialApp(
      home: PhysicsSettleScope(
        onSettled: (r) => calls.add(r.length),
        child: page,
      ),
    ),
  );
  await t.pump();
  expect(calls, isEmpty);
  return calls;
}

void _expectReportedOnce(List<int> calls) {
  expect(find.byType(PhysicsSettlement), findsOneWidget);
  expect(calls, hasLength(1), reason: '到结算页后应上报恰好一次');
  expect(calls.single, greaterThan(0));
}

void main() {
  testWidgets('第一章 Boss：全对击败后上报', (t) async {
    final calls = await _mount(
      t,
      Ch01BossPage(
        questions: ch01BossQuestions,
        reserve: ch01BossReserve,
        texts: ch01BossTexts,
      ),
    );
    for (var i = 0; i < ch01BossQuestions.length; i++) {
      final idx = ch01BossQuestions[i].correctIndex;
      await t.tap(find.byKey(Key('boss-option-$idx')));
      await t.pump();
      final last = i == ch01BossQuestions.length - 1;
      await t.tap(find.text(last ? '查看结果' : '下一题'));
      await t.pump();
    }
    _expectReportedOnce(calls);
  });

  testWidgets('归类 Boss（第五章）：全对通关后上报', (t) async {
    final d = parseBasketBoss(
      File('assets/pep/g8a/data/bossbasket-ch05.json').readAsStringSync(),
    );
    final calls = await _mount(t, BasketBossPage(data: d, chapter: 5));
    for (var i = 0; i < d.total; i++) {
      final text = (t.widget(find.descendant(
        of: find.byKey(const Key('basket-card')),
        matching: find.byType(Text),
      )) as Text).data!;
      final basket = [for (final r in d.rounds) ...r.cards]
          .firstWhere((c) => c.text == text)
          .basket;
      await t.tap(find.byKey(Key('basket-$basket')));
      await t.pump();
      await t.ensureVisible(find.byKey(const Key('basket-next')));
      await t.tap(find.byKey(const Key('basket-next')));
      await t.pump();
    }
    _expectReportedOnce(calls);
  });

  testWidgets('选择关（第二章概念关）：答完全部题后上报', (t) async {
    const loader = ChoiceLevelLoader();
    final index = loader.parseIndex(
      File('assets/pep/g8a/data/levels.json').readAsStringSync(),
    );
    final entry = index.firstWhere((e) => e.id == 'ch02-sound-concept');
    final level = loader.parseLevel(File(entry.asset).readAsStringSync());
    final calls = await _mount(
      t,
      ChoiceLevelPage(lampTexts: testLampTexts, level: level),
    );
    for (final q in level.questions) {
      await t.tap(find.byKey(Key('choice-option-${q.correctIndex}')));
      await t.pump();
      await t.tap(find.text(level.text('next')));
      await t.pump();
    }
    await t.pumpAndSettle();
    _expectReportedOnce(calls);
  });
}
