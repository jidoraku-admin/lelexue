// S-10-b：英语第一单元迁移回归（共通侧）。
// 用英语映射口径（docs/architecture/shared/game-kit-english-migration.md 第 2 节）
// 构造配置，整局跑通四个引擎，确认 kit 只上报对错与用时、不计分、不认识学科，
// 且英语侧可在回调里自行计分。英语界面切换由英语 8.8 承接。
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared/game_kit/engines.dart';
import 'package:shared/game_kit/game_kit.dart';

const words = [
  ('w1', 'apple', '苹果', 'fruit'),
  ('w2', 'banana', '香蕉', 'fruit'),
  ('w3', 'cat', '猫', 'animal'),
  ('w4', 'dog', '狗', 'animal'),
  ('w5', 'red', '红色', 'color'),
];

GameItem en(int i) =>
    GameItem(id: words[i].$1, prompt: words[i].$2, hint: words[i].$3);
GameItem zh(int i) =>
    GameItem(id: words[i].$1, prompt: words[i].$3, hint: words[i].$2);

/// 英语侧计分示意：kit 回调里按连击自行计分（计分不进框架，0010 第 3 条）。
class Scorer {
  int score = 0;
  int streak = 0;
  final List<GameAnswer> log = [];
  void call(GameAnswer a) {
    log.add(a);
    if (a.correct) {
      streak++;
      score += streak;
    } else {
      streak = 0;
    }
  }
}

void main() {
  late Scorer s;
  late int clock;
  setUp(() {
    s = Scorer();
    clock = 0;
  });
  int now() => clock;

  test('配对：英文与中文义共用 id，全对后结束，kit 不计分', () {
    final e = MatchEngine(random: Random(7), nowMs: now);
    e.start(MatchConfig(
      onAnswer: s.call,
      pairs: [for (var i = 0; i < 3; i++) (en(i), zh(i))],
    ));
    expect(e.cards.length, 6);
    while (!e.finished) {
      final first = List.generate(6, (k) => k).firstWhere((k) => !e.isMatched(k));
      final second = List.generate(6, (k) => k).firstWhere((k) =>
          k != first &&
          !e.isMatched(k) &&
          e.cards[k].pairId == e.cards[first].pairId);
      clock += 100;
      e.select(first);
      expect(e.select(second), isTrue);
    }
    expect(s.log.length, 3);
    expect(s.log.every((a) => a.correct), isTrue);
    expect(s.score, 6); // 1+2+3，由英语侧计分
    expect(e.bestStreak, 3);
  });

  test('下落：目标全接住获胜；误接、漏接扣生命；干扰词落地不算漏接', () {
    final targets = [en(0), en(1)];
    final distractors = [en(2), en(3)];
    final e = FallingChoiceEngine(nowMs: now);
    e.start(FallingChoiceConfig(
      onAnswer: s.call,
      targets: targets,
      distractors: distractors,
      lives: 3,
    ));
    e.miss(distractors[0]);
    expect(e.lives, 3);
    expect(e.catchItem(distractors[1]), isFalse);
    expect(e.lives, 2);
    expect(e.catchItem(targets[0]), isTrue);
    expect(e.catchItem(targets[0]), isFalse); // 重复目标算误接
    expect(e.lives, 1);
    expect(e.catchItem(targets[1]), isTrue);
    expect(e.won, isTrue);
    expect(s.log.map((a) => a.correct), [false, true, false, true]);
  });

  test('下落：生命耗尽即输，之后不再上报', () {
    final e = FallingChoiceEngine(nowMs: now);
    e.start(FallingChoiceConfig(
      onAnswer: s.call,
      targets: [en(0)],
      distractors: [en(2)],
      lives: 1,
    ));
    e.miss(en(0));
    expect(e.lost, isTrue);
    e.catchItem(en(0));
    expect(s.log.length, 1);
  });

  test('出牌：颜色循环分配，同色可出，异色被拒且手牌不变', () {
    GameCard card(int i) => GameCard(item: en(i), attribute: 'color${i % 2}');
    final e = CardPlayEngine(nowMs: now);
    e.start(CardPlayConfig(
      onAnswer: s.call,
      hand: [card(1), card(2), card(4)],
      startCard: card(0),
    ));
    expect(e.play(0), isFalse); // color1 对 color0
    expect(e.hand.length, 3);
    expect(e.play(1), isTrue); // w3 color0
    expect(e.topCard.item.id, 'w3');
    expect(e.play(1), isTrue); // w5 color0
    expect(e.hasPlayable, isFalse);
    expect(s.log.map((a) => a.correct), [false, true, true]);
  });

  test('猜测：英语是/否问题收窄候选，猜中获胜', () {
    final cands = [for (var i = 0; i < 4; i++) en(i)];
    final category = {for (final w in words) w.$1: w.$4};
    final e = GuessEngine(random: Random(3), nowMs: now);
    e.start(GuessConfig(
      onAnswer: s.call,
      candidates: cands,
      questions: [
        GuessQuestion(
          id: 'q0',
          text: '它是水果吗？',
          matches: (c) => category[c.id] == 'fruit',
        ),
      ],
    ));
    final yes = e.ask('q0');
    expect(e.remaining.every((c) => (category[c.id] == 'fruit') == yes), isTrue);
    expect(e.remaining.length, 2);
    e.ask('q0'); // 重复提问不重复上报
    expect(s.log.length, 1);
    expect(() => e.ask('nope'), throwsArgumentError);
    expect(e.guess(e.answer.id), isTrue);
    expect(e.won, isTrue);
    expect(() => e.guess('w1'), throwsStateError);
  });

  test('配置类型不匹配时拒绝启动，dispose 后需重新 start', () {
    final e = MatchEngine(nowMs: now);
    expect(
      () => e.start(GuessConfig(
          onAnswer: s.call, candidates: [en(0)], questions: const [])),
      throwsArgumentError,
    );
    e.start(MatchConfig(onAnswer: s.call, pairs: [(en(0), zh(0))]));
    e.dispose();
    expect(() => e.select(0), throwsStateError);
  });
}
