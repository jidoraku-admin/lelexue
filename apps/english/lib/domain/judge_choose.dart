/// 选择判题（WBS 9.4，英语-43）。
///
/// 依据 docs/product/english-question-templates-g3.md §3：
/// choose 答案 kind 为 choice，每题 1 分，适用星级 1、2、3。
library;

import 'judge_listen_choose.dart' show JudgeVerdict;

class ChooseJudgement {
  const ChooseJudgement(this.verdict, this.score);
  final JudgeVerdict verdict;
  final int score;
}

/// 判一道选择题。[answerIndex] 为标准答案索引，[chosen] 为学生所选（null 表示未选），
/// [optionCount] 为选项数。
/// 题目本身不合格（选项数不在 2–6、答案索引越界）返回 invalid，得 0 分。
/// 学生所选为空或越界同样返回 invalid，不当作答错。
ChooseJudgement judgeChoose({
  required int answerIndex,
  required int? chosen,
  required int optionCount,
}) {
  const invalid = ChooseJudgement(JudgeVerdict.invalid, 0);
  if (optionCount < 2 || optionCount > 6) return invalid;
  if (answerIndex < 0 || answerIndex >= optionCount) return invalid;
  if (chosen == null || chosen < 0 || chosen >= optionCount) return invalid;
  return chosen == answerIndex
      ? const ChooseJudgement(JudgeVerdict.correct, 1)
      : const ChooseJudgement(JudgeVerdict.wrong, 0);
}
