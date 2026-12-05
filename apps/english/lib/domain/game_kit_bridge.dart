import 'package:shared/game_kit/game_kit.dart' as kit;

import 'english_game_adapter.dart' show pointsForStreak;
import 'game_item.dart';
import 'twenty_questions.dart' show YesNoQuestion;

/// 英语到共通 game kit 的映射层（WBS 8.8，决定 0010 第 6 条）。
/// game kit 只上报对错与用时、不计分；计分规则（pointsForStreak）留在英语层。

/// 英语题目单位 → kit 条目：主文本放英文，副文本放短释义。
kit.GameItem toKitItem(GameItem item) =>
    kit.GameItem(id: item.id, prompt: item.text, hint: item.label);

/// 配对的中文一侧：同一个 id，主文本为短释义，副文本为英文。
kit.GameItem toKitMeaningItem(GameItem item) =>
    kit.GameItem(id: item.id, prompt: item.label, hint: item.text);

/// 配对：英文与中文义共用同一个 id。
kit.MatchConfig buildMatchConfig(
  List<GameItem> items,
  kit.AnswerReporter onAnswer,
) => kit.MatchConfig(
  onAnswer: onAnswer,
  pairs: [for (final i in items) (toKitItem(i), toKitMeaningItem(i))],
);

/// 下落选择：目标词与干扰词；生命数由英语配置（默认 3）。
kit.FallingChoiceConfig buildFallingConfig({
  required List<GameItem> targets,
  required List<GameItem> distractors,
  required kit.AnswerReporter onAnswer,
  int lives = 3,
}) {
  final targetIds = targets.map((t) => t.id).toSet();
  if (distractors.any((d) => targetIds.contains(d.id))) {
    throw ArgumentError('干扰词不能与目标词重复');
  }
  return kit.FallingChoiceConfig(
    onAnswer: onAnswer,
    targets: targets.map(toKitItem).toList(),
    distractors: distractors.map(toKitItem).toList(),
    lives: lives,
  );
}

/// 出牌：属性为颜色，按词的顺序循环分配；顶牌取自起始词。
kit.CardPlayConfig buildCardPlayConfig({
  required List<GameItem> hand,
  required GameItem start,
  required kit.AnswerReporter onAnswer,
  int colors = 4,
}) {
  kit.GameCard card(GameItem item, int index) => kit.GameCard(
    item: toKitItem(item),
    attribute: 'color${index % colors}',
  );
  return kit.CardPlayConfig(
    onAnswer: onAnswer,
    hand: [for (var i = 0; i < hand.length; i++) card(hand[i], i)],
    startCard: card(start, 0),
  );
}

/// 猜测：英语的是/否问题映射为 kit 的可问特征，问题 id 按顺序编号（q0、q1…）。
kit.GuessConfig buildGuessConfig({
  required List<GameItem> candidates,
  required List<YesNoQuestion> questions,
  required kit.AnswerReporter onAnswer,
}) {
  final byId = {for (final c in candidates) c.id: c};
  return kit.GuessConfig(
    onAnswer: onAnswer,
    candidates: candidates.map(toKitItem).toList(),
    questions: [
      for (var i = 0; i < questions.length; i++)
        kit.GuessQuestion(
          id: 'q$i',
          text: questions[i].text,
          matches: (c) => questions[i].test(byId[c.id]!),
        ),
    ],
  );
}

/// 英语侧的计分与记录：接收 kit 上报的作答，按英语规则（连击加分）计分。
class EnglishKitScorer {
  int score = 0;
  int streak = 0;
  int bestStreak = 0;
  final List<String> correctIds = [];
  final List<String> wrongIds = [];

  /// 作为 [kit.AnswerReporter] 传给 kit 配置。
  void call(kit.GameAnswer a) {
    if (a.correct) {
      streak++;
      if (streak > bestStreak) bestStreak = streak;
      score += pointsForStreak(streak);
      correctIds.add(a.itemId);
    } else {
      streak = 0;
      wrongIds.add(a.itemId);
    }
  }
}
