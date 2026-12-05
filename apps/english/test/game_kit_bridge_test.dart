import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/english_game_adapter.dart';
import 'package:lelexue_english/domain/game_kit_bridge.dart';
import 'package:lelexue_english/domain/twenty_questions.dart';
import 'package:lelexue_english/domain/unit.dart';
import 'package:shared/game_kit/engines.dart';

class _Fixed implements Random {
  _Fixed(this.value);
  final int value;
  @override
  int nextInt(int max) => value % max;
  @override
  bool nextBool() => false;
  @override
  double nextDouble() => 0;
}

void main() {
  final words = [
    Word(en: 'hello', zh: '你好', page: 1),
    Word(en: 'hi', zh: '嗨', page: 1),
    Word(en: 'bye', zh: '再见', page: 1),
    Word(en: 'good night', zh: '晚安', page: 1),
    Word(en: 'name', zh: '名字', page: 2),
  ];
  final items = wordsToItems(words);

  test('条目映射：英文为主文本，短释义为副文本', () {
    final k = toKitItem(items[0]);
    expect(k.id, 'hello');
    expect(k.prompt, 'hello');
    expect(k.hint, '你好');
    final m = toKitMeaningItem(items[0]);
    expect(m.id, 'hello');
    expect(m.prompt, '你好');
  });

  test('配对：全部配对成功，英语侧连击计分', () {
    final scorer = EnglishKitScorer();
    final engine = MatchEngine(random: Random(1))
      ..start(buildMatchConfig(items, scorer.call));
    for (final item in items) {
      final a = engine.cards.indexWhere((c) => c.pairId == item.id);
      final b = engine.cards.lastIndexWhere((c) => c.pairId == item.id);
      expect(engine.select(a), isNull);
      expect(engine.select(b), isTrue);
    }
    expect(engine.finished, isTrue);
    expect(scorer.correctIds.length, items.length);
    expect(scorer.bestStreak, items.length);
    expect(
      scorer.score,
      [1, 2, 3, 4, 5].map(pointsForStreak).reduce((a, b) => a + b),
    );
  });

  test('配对：配错清零连击并记录错词', () {
    final scorer = EnglishKitScorer();
    final engine = MatchEngine(random: Random(2))
      ..start(buildMatchConfig(items, scorer.call));
    final other = engine.cards.indexWhere(
      (c) => c.pairId != engine.cards[0].pairId,
    );
    engine.select(0);
    expect(engine.select(other), isFalse);
    expect(scorer.streak, 0);
    expect(scorer.wrongIds.length, 1);
    expect(scorer.score, 0);
  });

  test('下落：接住目标得分，误接扣生命，干扰词与目标重复会报错', () {
    final scorer = EnglishKitScorer();
    final cfg = buildFallingConfig(
      targets: items.sublist(0, 2),
      distractors: items.sublist(2, 4),
      onAnswer: scorer.call,
      lives: 2,
    );
    final engine = FallingChoiceEngine()..start(cfg);
    expect(engine.catchItem(cfg.targets[0]), isTrue);
    expect(engine.catchItem(cfg.distractors[0]), isFalse);
    expect(engine.lives, 1);
    expect(engine.catchItem(cfg.targets[1]), isTrue);
    expect(engine.won, isTrue);
    expect(scorer.score, pointsForStreak(1) + pointsForStreak(1));
    expect(
      () => buildFallingConfig(
        targets: items.sublist(0, 2),
        distractors: items.sublist(1, 3),
        onAnswer: scorer.call,
      ),
      throwsArgumentError,
    );
  });

  test('下落：目标漏接扣生命并记为错', () {
    final scorer = EnglishKitScorer();
    final cfg = buildFallingConfig(
      targets: items.sublist(0, 1),
      distractors: items.sublist(1, 3),
      onAnswer: scorer.call,
      lives: 1,
    );
    final engine = FallingChoiceEngine()..start(cfg);
    engine.miss(cfg.targets[0]);
    expect(engine.lost, isTrue);
    expect(scorer.wrongIds, ['hello']);
  });

  test('出牌：同色可出、异色不可出', () {
    final scorer = EnglishKitScorer();
    final cfg = buildCardPlayConfig(
      hand: items.sublist(0, 4),
      start: items[4],
      onAnswer: scorer.call,
    );
    final engine = CardPlayEngine()..start(cfg);
    // 起始牌 color0；手牌 0 号 color0 可出，1 号 color1 不可出。
    expect(engine.play(1), isFalse);
    expect(engine.play(0), isTrue);
    expect(engine.topCard.item.id, 'hello');
    expect(scorer.correctIds, ['hello']);
    expect(scorer.wrongIds, ['hi']);
  });

  test('猜测：英语的是/否问题收窄候选，猜中获胜', () {
    final scorer = EnglishKitScorer();
    final q = YesNoQuestion('是词组吗？', (w) => w.text.contains(' '));
    final cfg = buildGuessConfig(
      candidates: items,
      questions: [q],
      onAnswer: scorer.call,
    );
    final engine = GuessEngine(random: _Fixed(3))..start(cfg); // good night
    expect(engine.ask('q0'), isTrue);
    expect(engine.remaining.map((c) => c.id), ['good night']);
    expect(engine.guess('good night'), isTrue);
    expect(engine.won, isTrue);
    expect(scorer.correctIds.length, 2);
  });
}
