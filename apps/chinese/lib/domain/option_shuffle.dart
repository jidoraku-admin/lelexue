// CH-121、CH-125：学习关小检查、阅读选择题的选项按固定种子洗牌，并重映射答案下标。
// 洗牌由共通件 shuffleChoiceOptions 完成（只用 32 位整数运算，Web 与 VM 序列一致）。
import 'package:shared/question/choice_shuffle.dart';

/// 按 [seed] 固定洗牌 [options]，返回新顺序及原答案在新顺序中的下标。同一 seed 每次结果一致。
({List<String> options, int answerIndex}) shuffleOptions(
  String seed,
  List<String> options,
  int answerIndex,
) {
  // 共通件要求 2～6 项；超出时保持原序。
  if (options.length < 2 ||
      options.length > 6 ||
      answerIndex < 0 ||
      answerIndex >= options.length) {
    return (options: options, answerIndex: answerIndex);
  }
  final r = shuffleChoiceOptions(
    questionId: seed,
    options: options,
    answerIndexes: [answerIndex],
  );
  return (options: r.options, answerIndex: r.answerIndex);
}
