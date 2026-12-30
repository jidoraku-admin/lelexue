import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/basket_model.dart';
import 'package:lelexue_chemistry/content/fragment_words_model.dart';
import 'package:lelexue_chemistry/content/pour_sort_model.dart';
import 'package:lelexue_chemistry/content/triple_match_model.dart';
import 'package:lelexue_chemistry/scoring/chemistry_scoring.dart';
import 'package:lelexue_chemistry/slices/basket/basket_page.dart';
import 'package:lelexue_chemistry/slices/fragment_words/fragment_words_page.dart';
import 'package:lelexue_chemistry/slices/pour_sort/pour_sort_page.dart';
import 'package:lelexue_chemistry/slices/triple_match/triple_match_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';

// C-IN-284：玩法页连续答错 2 次出「回到学习」；答对清零；不是从课内进来时不出现。

const _hint = Key('game-step-down-hint');
const _back = Key('game-back-to-learn');

ChemistryScoring _s() => ChemistryScoring(userId: UserId('u'));

Future<void> _tap(WidgetTester t, String key) async {
  await t.ensureVisible(find.byKey(Key(key)));
  await t.tap(find.byKey(Key(key)));
  await t.pump();
}

String _data(String f) => File('assets/rj/g9a/data/$f').readAsStringSync();

void main() {
  group('倒水分类', () {
    PourLevel lv() => parsePourLevels(_data('chemistry_pour_sort.json')).first;
    Future<void> wrong(WidgetTester t, PourLevel l) async {
      final item = l.items.first;
      final bad = l.bottles.firstWhere((b) => b.id != item.bottleId);
      await _tap(t, 'ps-item-${item.id}');
      await _tap(t, 'ps-bottle-${bad.id}');
    }

    testWidgets('错一次不出，错两次出；点按钮调回调；答对清零', (t) async {
      final l = lv();
      var back = 0;
      await t.pumpWidget(
        MaterialApp(
          home: PourSortPage(
            scoring: _s(),
            level: l,
            onBackToLearn: () => back++,
          ),
        ),
      );
      await wrong(t, l);
      expect(find.byKey(_hint), findsNothing);
      await wrong(t, l);
      expect(find.byKey(_hint), findsOneWidget);
      await _tap(t, 'game-back-to-learn');
      expect(back, 1);
      // 答对一次，计数清零：再错一次不出。
      final item = l.items.first;
      await _tap(t, 'ps-item-${item.id}');
      await _tap(t, 'ps-bottle-${item.bottleId}');
      expect(find.byKey(_hint), findsNothing);
      final next = l.items[1];
      final bad = l.bottles.firstWhere((b) => b.id != next.bottleId);
      await _tap(t, 'ps-item-${next.id}');
      await _tap(t, 'ps-bottle-${bad.id}');
      expect(find.byKey(_hint), findsNothing);
    });

    testWidgets('没有回调（不是从课内进）：错再多次也不出', (t) async {
      final l = lv();
      await t.pumpWidget(
        MaterialApp(home: PourSortPage(scoring: _s(), level: l)),
      );
      await wrong(t, l);
      await wrong(t, l);
      expect(find.byKey(_hint), findsNothing);
      expect(find.byKey(_back), findsNothing);
    });
  });

  testWidgets('分类篮：连续放错两次出「回到学习」', (t) async {
    final q = parseBasketQuestions(_data('chemistry_basket.json')).first;
    var back = 0;
    await t.pumpWidget(
      MaterialApp(
        home: BasketPage(
          scoring: _s(),
          question: q,
          onBackToLearn: () => back++,
        ),
      ),
    );
    final item = q.items.first;
    final bad = q.baskets.firstWhere((b) => b.id != item.basketId);
    for (var i = 0; i < 2; i++) {
      expect(find.byKey(_hint), findsNothing);
      await _tap(t, 'basket-card-${item.id}');
      await _tap(t, 'basket-${bad.id}');
    }
    expect(find.byKey(_hint), findsOneWidget);
    await _tap(t, 'game-back-to-learn');
    expect(back, 1);
  });

  testWidgets('三合一：连续凑错两次出「回到学习」', (t) async {
    final l = parseTripleLevels(_data('chemistry_triple_match.json')).first;
    var back = 0;
    await t.pumpWidget(
      MaterialApp(
        home: TripleMatchPage(
          scoring: _s(),
          level: l,
          onBackToLearn: () => back++,
        ),
      ),
    );
    // 同组取两张，再取另一组一张：必错。
    final g0 = l.cards.where((c) => c.groupId == l.groups.first.id).toList();
    final other = l.cards.firstWhere((c) => c.groupId != l.groups.first.id);
    for (var i = 0; i < 2; i++) {
      expect(find.byKey(_hint), findsNothing);
      await _tap(t, 'tm-card-${g0[0].id}');
      await _tap(t, 'tm-card-${g0[1].id}');
      await _tap(t, 'tm-card-${other.id}');
    }
    expect(find.byKey(_hint), findsOneWidget);
    await _tap(t, 'game-back-to-learn');
    expect(back, 1);
  });

  testWidgets('碎片拼词：连续拼错两次出「回到学习」', (t) async {
    final l = parseFragmentLevels(_data('chemistry_fragment_words.json')).first;
    var back = 0;
    await t.binding.setSurfaceSize(const Size(500, 1600));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(
      MaterialApp(
        home: FragmentWordsPage(
          scoring: _s(),
          level: l,
          onBackToLearn: () => back++,
        ),
      ),
    );
    final tg = l.targets.first;
    final wrongSeq = tg.answer.reversed.toList();
    Future<void> spell() async {
      final used = <int>{};
      for (final f in wrongSeq) {
        final i = [
          for (var k = 0; k < l.pool.length; k++)
            if (l.pool[k] == f && !used.contains(k)) k,
        ].first;
        used.add(i);
        await t.tap(find.byKey(Key('fw-frag-$i')));
        await t.pump();
      }
    }

    await spell();
    expect(find.byKey(const Key('fw-note')), findsOneWidget);
    expect(find.byKey(_hint), findsNothing);
    await spell();
    expect(find.byKey(_hint), findsOneWidget);
    await t.ensureVisible(find.byKey(_back));
    await t.tap(find.byKey(_back));
    expect(back, 1);
  });
}
