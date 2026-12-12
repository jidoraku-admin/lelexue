/// 看图选词（WBS 8.2，英语-25）：由单元词表生成题目，供游戏大厅入口使用。
library;

import 'dart:math';

import 'choose_question.dart';
import 'unit.dart';

/// 每个词出一题：图为该词图标，候选为该词加 2–3 个同单元干扰词（共 3–4 个）。
/// 词少于 3 个无法出题，返回空列表。[random] 便于测试固定顺序。
List<ChooseQuestion> recognizeQuestionsFromWords(
  List<Word> words, {
  Random? random,
}) {
  final rnd = random ?? Random();
  final unique = <String, Word>{for (final w in words) w.en: w}.values.toList();
  if (unique.length < 3) return const [];
  final order = [...unique]..shuffle(rnd);
  final optionCount = unique.length >= 4 ? 4 : 3;
  final result = <ChooseQuestion>[];
  for (final w in order) {
    final distractors = [...unique]
      ..remove(w)
      ..shuffle(rnd);
    final options = [
      w.en,
      ...distractors.take(optionCount - 1).map((d) => d.en),
    ]..shuffle(rnd);
    result.add(
      ChooseQuestion(
        id: 'rec-${w.en}',
        stem: w.zh,
        options: options,
        answerIndex: options.indexOf(w.en),
        explanation: '${w.en}：${w.zh}',
      ),
    );
  }
  return result;
}
