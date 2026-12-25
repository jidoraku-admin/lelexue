import 'volume_paths.dart';

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared/widgets/widgets.dart' show ChoiceTile, SettlementPanel;
import 'package:lelexue_chinese/domain/word_chain_session.dart';
import 'package:lelexue_chinese/ui/word_chain_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/game_kit/game_kit.dart';

// CH-07-c：词语接龙测试（链判定、回退与界面回归）。
List<WordChainRound> load() => parseWordChainRounds(
  jsonDecode(
    File('$testVolumeDir/chinese-unit1-wordchain-items.json')
        .readAsStringSync(),
  ) as Map<String, dynamic>,
);

Finder card(String id) => find.byKey(ValueKey('chain-card-$id'));

void main() {
  test('链判定：每题从后往前出牌也能接完，且无接错', () {
    for (final r in load()) {
      final s = WordChainSession(r, (_) {});
      var plays = 0;
      while (!s.finished) {
        final i = s.hand.lastIndexWhere((c) => c.attribute == s.top.attribute);
        expect(s.play(i), isTrue, reason: r.id);
        plays++;
      }
      expect(plays, r.linkCount, reason: r.id);
      expect(s.mistakes, 0, reason: r.id);
    }
  });

  test('回退：接错不改变手牌，只累计接错次数并上报错误', () {
    final answers = <GameAnswer>[];
    final r = load().first;
    final s = WordChainSession(r, answers.add);
    final wrong = r.hand.indexWhere((c) => c.key != r.start.key);
    for (var n = 1; n <= 3; n++) {
      expect(s.play(wrong), isFalse);
      expect(s.mistakes, n);
      expect(s.hand.length, r.hand.length);
    }
    expect(answers.length, 3);
    expect(answers.every((a) => !a.correct), isTrue);
    expect(s.finished, isFalse);
  });

  test('回退：接错之后仍可继续接上', () {
    final r = load().first;
    final s = WordChainSession(r, (_) {});
    s.play(r.hand.indexWhere((c) => c.key != r.start.key));
    final ok = s.hand.indexWhere((c) => c.attribute == s.top.attribute);
    expect(s.play(ok), isTrue);
    expect(s.mistakes, 1);
  });

  test('结束后再出牌不响应、不计接错、不再上报', () {
    final answers = <GameAnswer>[];
    final s = WordChainSession(load().first, answers.add);
    while (!s.finished) {
      s.play(s.hand.indexWhere((c) => c.attribute == s.top.attribute));
    }
    final n = answers.length;
    expect(s.play(0), isFalse);
    expect(s.mistakes, 0);
    expect(answers.length, n);
  });

  testWidgets('界面：结束后手牌不可点，最后一题再玩一次回到第 1 题', (tester) async {
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final rounds = load();
    await tester.pumpWidget(
      MaterialApp(
        home: WordChainPage(rounds: rounds, onAnswer: (_) {}),
      ),
    );
    for (var i = 0; i < rounds.length; i++) {
      final r = rounds[i];
      expect(
        find.textContaining('第 ${i + 1}/${rounds.length} 题'),
        findsOneWidget,
      );
      for (final c in r.hand.where((c) => c.key == r.start.key)) {
        await tester.tap(card(c.id));
        await tester.pump();
      }
      if (i + 1 == rounds.length) break;
      expect(find.byKey(const ValueKey('chain-done')), findsOneWidget);
      final rest = r.hand.firstWhere((c) => c.key != r.start.key);
      final button = tester.widget<ChoiceTile>(card(rest.id));
      expect(button.onTap, isNull);
      if (i + 1 < rounds.length) {
        await tester.tap(find.byKey(const ValueKey('chain-next')));
        await tester.pump();
      }
    }
    expect(find.byKey(const ValueKey('chain-next')), findsNothing);
    // CH-139：最后一题接完直接进共通结算页。
    expect(find.byKey(const ValueKey('chain-result')), findsOneWidget);
    expect(find.byType(SettlementPanel), findsOneWidget);
    await expectLater(
      find.byType(SettlementPanel),
      matchesGoldenFile('goldens/ch139_word_chain_settlement.png'),
    );
    await tester.tap(find.text('再玩一组'));
    await tester.pump();
    expect(find.textContaining('第 1/${rounds.length} 题'), findsOneWidget);
    expect(find.text('接错 0 次'), findsOneWidget);
  });

  testWidgets('界面：换题后接错次数与提示清零', (tester) async {
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final rounds = load();
    await tester.pumpWidget(
      MaterialApp(
        home: WordChainPage(rounds: rounds, onAnswer: (_) {}),
      ),
    );
    final r = rounds.first;
    await tester.tap(card(r.hand.firstWhere((c) => c.key != r.start.key).id));
    await tester.pump();
    expect(find.text('接错 1 次'), findsOneWidget);
    await tester.tap(find.byKey(const Key('feedback-continue')));
    await tester.pump();
    expect(find.text('接错 0 次'), findsOneWidget);
    expect(find.text('点一点含有接龙字的词语'), findsOneWidget);
  });
}
