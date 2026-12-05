/// 短文判断判题（WBS 9.4，英语-46）。
///
/// 依据 docs/product/english-question-templates-g3.md §3：
/// judge_passage 答案 kind 为 choice，仅适用星级 3，每题 1 分。
/// 判分规则与选择题一致，星级不是 3 的题目视为不合格。
library;

import 'judge_choose.dart';
import 'judge_listen_choose.dart' show JudgeVerdict;

/// 判一道短文判断题。星级不是 3，或选项数不在 2–6、答案索引越界，返回 invalid（0 分）；
/// 学生未选或所选越界同样 invalid，不当作答错。
ChooseJudgement judgeJudgePassage({
  required int answerIndex,
  required int? chosen,
  required int optionCount,
  required int level,
}) {
  if (level != 3) return const ChooseJudgement(JudgeVerdict.invalid, 0);
  return judgeChoose(
    answerIndex: answerIndex,
    chosen: chosen,
    optionCount: optionCount,
  );
}
