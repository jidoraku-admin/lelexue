// 语文第 1 单元：偏旁选字的学科适配层（§6B 第 1 步「字义与词义」）。
//
// 题目取自 chinese-unit1.json 的词语接龙卡片（stepB_cardplay），每张卡的偏旁即题干偏旁。
// 干扰项取自偏旁不同的其他字，保证每题只有一个正确答案。
// 学科规则留在本文件，框架（game kit）不认识偏旁。

import 'dart:math';

import 'package:shared/game_kit/game_kit.dart';

import 'unit_data.dart';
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
  bool sound = true,
  Map<String, ({String meaning, List<String> words})> clues = const {},
}) {
  final rnd = random ?? Random();
  final pool = <({String id, String char, String radical})>[];
  final seen = <String>{};
  for (final c in [data.cardStart, ...data.cardHand]) {
    if (seen.add(c.id)) pool.add(c);
  }

  final questions = <RadicalQuestion>[];
  for (final c in pool) {
    // 按课出题（CH-63-c）：题目只取该课的字，干扰项仍取本单元其他偏旁的字。
    if (lesson != null && data.lessons[c.id] != lesson) continue;
    // [sound] 为 false 时只出偏旁题（汉字工坊用，入口已下线）。
    final py = sound ? data.cardPinyin[c.id] : null;
    // CH-94：教材没有偏旁讲法的字改出字音辨认题；有拼音的卡出字音题，其余保留偏旁题。
    final distractors = py != null
        ? pool
              .where((o) {
                final op = data.cardPinyin[o.id];
                return op != null && op != py;
              })
              .take(radicalPickDistractorCount)
              .toList()
        : pool
              .where(
                (o) =>
                    (!sound || data.cardPinyin[o.id] == null) &&
                    o.radical != c.radical,
              )
              .take(radicalPickDistractorCount)
              .toList();
    if (distractors.isEmpty) continue;

    final answer = GameItem(id: c.id, prompt: c.char, hint: py ?? c.radical);
    final options = [
      answer,
      for (final d in distractors)
        GameItem(
          id: d.id,
          prompt: d.char,
          hint: (py != null ? data.cardPinyin[d.id] : null) ?? d.radical,
        ),
    ]..shuffle(rnd);

    questions.add(
      RadicalQuestion(
        radical: py ?? c.radical,
        options: options,
        answer: answer,
        sound: py != null,
        clue: _clueFor(c.char, clues[c.char]),
      ),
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
  bool sound = true,
  Map<String, ({String meaning, List<String> words})> clues = const {},
}) {
  return RadicalPickConfig(
    questions: buildRadicalPickQuestions(
      data,
      random: random,
      lesson: lesson,
      sound: sound,
      clues: clues,
    ),
    onAnswer: onAnswer,
  );
}

/// 答案字的提示：本课词语里把这个字挖空（不直接给出字），再带字义。没有数据返回 null。
String? _clueFor(String char, ({String meaning, List<String> words})? c) {
  if (c == null) return null;
  final word = c.words.where((w) => w.contains(char) && w.length > 1);
  final parts = <String>[
    if (word.isNotEmpty) '「${word.first.replaceFirst(char, '（ ）')}」',
    if (c.meaning.trim().isNotEmpty) '意思：${c.meaning.trim()}',
  ];
  return parts.isEmpty ? null : parts.join('，');
}
