// 语文第 1 单元：偏旁选字的学科适配层（§6B 第 1 步「字义与词义」）。
//
// 题目取自 chinese-unit1.json 的词语接龙卡片（stepB_cardplay），每张卡的偏旁即题干偏旁。
// 干扰项取自偏旁不同的其他字，保证每题只有一个正确答案。
// 学科规则留在本文件，框架（game kit）不认识偏旁。

import 'dart:math';

import 'package:shared/game_kit/game_kit.dart';

import 'chinese_unit1_adapter.dart';
import 'radical_pick_session.dart';

/// 每题的干扰项数量上限。
const int radicalPickDistractorCount = 2;

/// 从第 1 单元卡片生成偏旁选字题。
///
/// 同一个字只出一题；干扰项为偏旁不同的字，取前 [radicalPickDistractorCount] 个。
/// 候选顺序用 [random] 打乱（测试时传入固定种子）。
/// 无法凑出至少 2 个候选字的卡片会被跳过。
List<RadicalQuestion> buildRadicalPickQuestions(
  ChineseUnitData data, {
  Random? random,
  int? lesson,
}) {
  final rnd = random ?? Random();
  final pool = <({String id, String char, String radical})>[];
  final seen = <String>{};
  for (final c in [data.cardStart, ...data.cardHand]) {
    if (seen.add(c.id)) pool.add(c);
  }

  // 按课出题时，答案取本课的字，干扰项仍取本单元全部字（CH-63-c）。
  final asks = lesson == null
      ? pool
      : pool.where((c) => data.lessonOf[c.id] == lesson).toList();
  final questions = <RadicalQuestion>[];
  for (final c in asks) {
    final distractors = pool
        .where((o) => o.radical != c.radical)
        .take(radicalPickDistractorCount)
        .toList();
    if (distractors.isEmpty) continue;

    final answer = GameItem(id: c.id, prompt: c.char, hint: c.radical);
    final options = [
      answer,
      for (final d in distractors)
        GameItem(id: d.id, prompt: d.char, hint: d.radical),
    ]..shuffle(rnd);

    questions.add(
      RadicalQuestion(radical: c.radical, options: options, answer: answer),
    );
  }
  return questions;
}

/// 偏旁选字的完整配置。
RadicalPickConfig buildRadicalPickConfig(
  ChineseUnitData data,
  AnswerReporter onAnswer, {
  Random? random,
  int? lesson,
}) {
  return RadicalPickConfig(
    questions: buildRadicalPickQuestions(data, random: random, lesson: lesson),
    onAnswer: onAnswer,
  );
}
