// 语文第 1 单元：句中选词填空的学科适配层（§6B 第 2 步「句中运用」，《花的学校》）。
//
// 题目来自 chinese-unit1.json 的 stepSentenceFill，句子为原创，不含课文原文（0003）。
// 候选词的 id 取「题目 id + 序号」，保证同一题内不重复。
// 学科规则留在本文件，框架（game kit）不认识句子与词语。

import 'package:shared/game_kit/game_kit.dart';

import 'textbook_point_adapter.dart' show shuffledById;

import 'unit_data.dart';
import 'sentence_fill_session.dart';

/// 句中选词填空的完整配置。
SentenceFillConfig buildSentenceFillConfig(
  ChineseUnitData data,
  AnswerReporter onAnswer,
) => _configFrom(data.sentenceFills, onAnswer);

/// 举一反三（§6B 第 3 步）的变体选词题配置。与句中选词填空共用会话与界面。
SentenceFillConfig buildTransferConfig(
  ChineseUnitData data,
  AnswerReporter onAnswer,
) => _configFrom(data.transferFills, onAnswer);

SentenceFillConfig _configFrom(
  List<({String id, String sentence, List<String> options, int answerIndex})>
  items,
  AnswerReporter onAnswer,
) {
  final questions = items.map((s) {
    final raw = [
      for (var i = 0; i < s.options.length; i++)
        GameItem(id: '${s.id}-$i', prompt: s.options[i]),
    ];
    final answerId = raw[s.answerIndex].id;
    final options = shuffledById(s.id, raw);
    return SentenceFillQuestion(
      id: s.id,
      sentence: s.sentence,
      options: options,
      answer: options.firstWhere((o) => o.id == answerId),
    );
  }).toList();
  return SentenceFillConfig(questions: questions, onAnswer: onAnswer);
}
