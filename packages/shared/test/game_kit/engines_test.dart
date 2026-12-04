import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared/game_kit/engines.dart';
import 'package:shared/game_kit/game_kit.dart';

GameItem item(String id) => GameItem(id: id, prompt: id);

void main() {
  late List<GameAnswer> answers;
  late int clock;
  setUp(() {
    answers = [];
    clock = 1000;
  });
  int now() => clock;
  void onAnswer(GameAnswer a) => answers.add(a);

  group('MatchEngine', () {
    MatchEngine make() {
      final e = MatchEngine(random: Random(1), nowMs: now);
      e.start(MatchConfig(onAnswer: onAnswer, pairs: [
        (item('a'), item('a')),
        (item('b'), item('b')),
      ]));
      return e;
    }

    int other(MatchEngine e, int i) => List.generate(e.cards.length, (k) => k)
        .firstWhere((k) => k != i && e.cards[k].pairId == e.cards[i].pairId);

    test('配对成功、连对计数、结束', () {
      final e = make();
      expect(e.cards.length, 4);
      expect(e.select(0), isNull);
      clock += 500;
      expect(e.select(other(e, 0)), isTrue);
      expect(answers.single.correct, isTrue);
      expect(answers.single.durationMs, 500);
      final rest = [
        for (var i = 0; i < 4; i++)
          if (!e.isMatched(i)) i
      ];
      e.select(rest[0]);
      expect(e.select(rest[1]), isTrue);
      expect(e.streak, 2);
      expect(e.finished, isTrue);
    });

    test('配对失败清零连对；再点同一张取消选择', () {
      final e = make();
      e.select(0);
      final wrong = [
        for (var i = 1; i < 4; i++)
          if (e.cards[i].pairId != e.cards[0].pairId) i
      ].first;
      expect(e.select(wrong), isFalse);
      expect(e.streak, 0);
      expect(answers.single.correct, isFalse);
      e.select(0);
      expect(e.select(0), isNull);
      expect(e.selectedIndex, isNull);
    });

    test('未 start 抛错，越界抛错', () {
      expect(() => MatchEngine().select(0), throwsStateError);
      expect(() => make().select(9), throwsRangeError);
    });
  });

  group('FallingChoiceEngine', () {
    FallingChoiceEngine make() {
      final e = FallingChoiceEngine(nowMs: now);
      e.start(FallingChoiceConfig(
        onAnswer: onAnswer,
        targets: [item('t1'), item('t2')],
        distractors: [item('d1')],
        lives: 2,
      ));
      return e;
    }

    test('全部命中获胜', () {
      final e = make();
      expect(e.catchItem(item('t1')), isTrue);
      expect(e.catchItem(item('t2')), isTrue);
      expect(e.won, isTrue);
      expect(e.lives, 2);
    });

    test('误接与漏接扣生命，生命耗尽失败', () {
      final e = make();
      expect(e.catchItem(item('d1')), isFalse);
      expect(e.lives, 1);
      e.miss(item('d1')); // 干扰项落地不扣
      expect(e.lives, 1);
      e.miss(item('t1'));
      expect(e.lost, isTrue);
      expect(answers.map((a) => a.correct), [false, false]);
      expect(e.catchItem(item('t2')), isFalse); // 结束后忽略
      expect(answers.length, 2);
    });

    test('重复接同一目标算误接', () {
      final e = make();
      e.catchItem(item('t1'));
      expect(e.catchItem(item('t1')), isFalse);
      expect(e.lives, 1);
    });
  });

  group('CardPlayEngine', () {
    GameCard card(String id, String attr) =>
        GameCard(item: item(id), attribute: attr);

    test('属性匹配才能出', () {
      final e = CardPlayEngine(nowMs: now);
      e.start(CardPlayConfig(
        onAnswer: onAnswer,
        startCard: card('s', 'red'),
        hand: [card('x', 'blue'), card('y', 'red')],
      ));
      expect(e.hasPlayable, isTrue);
      expect(e.play(0), isFalse);
      expect(e.hand.length, 2);
      expect(e.play(1), isTrue);
      expect(e.topCard.item.id, 'y');
      expect(e.hasPlayable, isFalse);
      expect(answers.map((a) => a.correct), [false, true]);
      expect(e.finished, isFalse);
    });

    test('手牌出完 finished', () {
      final e = CardPlayEngine(nowMs: now);
      e.start(CardPlayConfig(
          onAnswer: onAnswer,
          startCard: card('s', 'r'),
          hand: [card('y', 'r')]));
      e.play(0);
      expect(e.finished, isTrue);
      expect(() => e.play(0), throwsRangeError);
    });
  });

  group('GuessEngine', () {
    GuessEngine make() {
      final e = GuessEngine(random: Random(3), nowMs: now);
      e.start(GuessConfig(
        onAnswer: onAnswer,
        candidates: [item('cat'), item('cow'), item('dog')],
        questions: [
          GuessQuestion(
              id: 'c', text: '以 c 开头', matches: (i) => i.id.startsWith('c')),
        ],
      ));
      return e;
    }

    test('提问收窄候选，重复提问不重复上报', () {
      final e = make();
      final yes = e.ask('c');
      expect(e.remaining.every((i) => i.id.startsWith('c') == yes), isTrue);
      expect(e.remaining.contains(e.answer), isTrue);
      e.ask('c');
      expect(answers.length, 1);
    });

    test('猜中获胜，猜错失败，结束后不能再操作', () {
      final e = make();
      expect(e.guess(e.answer.id), isTrue);
      expect(e.won, isTrue);
      expect(() => e.ask('c'), throwsStateError);
      final e2 = make();
      final wrong =
          ['cat', 'cow', 'dog'].firstWhere((id) => id != e2.answer.id);
      expect(e2.guess(wrong), isFalse);
      expect(e2.won, isFalse);
      expect(e2.finished, isTrue);
    });

    test('未知问题抛错，空候选抛错', () {
      expect(() => make().ask('zzz'), throwsArgumentError);
      expect(
          () => GuessEngine().start(GuessConfig(
              onAnswer: onAnswer, candidates: const [], questions: const [])),
          throwsArgumentError);
    });
  });

  test('配置类型不匹配抛错；dispose 后需重新 start', () {
    final e = MatchEngine();
    expect(
        () => e.start(FallingChoiceConfig(
            onAnswer: onAnswer, targets: const [], distractors: const [])),
        throwsArgumentError);
    e.start(MatchConfig(onAnswer: onAnswer, pairs: [(item('a'), item('a'))]));
    e.dispose();
    expect(e.started, isFalse);
  });
}
