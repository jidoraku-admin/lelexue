import 'package:shared/question/choice_shuffle.dart';

/// 选项排布（EN-T-362、EN-T-372）：按种子（题 id 或题干）固定洗牌，并重算答案下标。
/// 洗牌由共通件 shuffleChoiceOptions 完成（只用 32 位整数运算，Web 与 VM 序列一致）。
/// 同一题每次加载顺序不变；只改排布，不改题意。
({List<String> options, int answerIndex}) shuffleOptions(
  String seed,
  List<String> options,
  int answerIndex, {
  int salt = 0,
}) {
  // 共通件要求 2～6 项；超出时保持原序（本科题库均为 2～4 项）。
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
    salt: salt,
  );
  return (options: r.options, answerIndex: r.answerIndex);
}
