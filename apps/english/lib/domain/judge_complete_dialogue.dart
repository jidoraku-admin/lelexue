/// 补全对话判题（WBS 9.4，英语-44）。
///
/// 依据 docs/product/english-question-templates-g3.md §3：
/// complete_dialogue 答案 kind 为 choice，适用星级 2、3，每题 1 分。
/// 判分规则与选择题一致，星级不在 2、3 的题目视为不合格。
library;

import 'judge_choose.dart';
import 'judge_listen_choose.dart' show JudgeVerdict;

/// 判一道补全对话题。[level] 为题目星级（1–3）。
/// 星级不是 2、3，或选项数不在 2–6、答案索引越界，返回 invalid（0 分）；
/// 学生未选或所选越界同样 invalid，不当作答错。
ChooseJudgement judgeCompleteDialogue({
  required int answerIndex,
  required int? chosen,
  required int optionCount,
  required int level,
}) {
  if (level != 2 && level != 3) {
    return const ChooseJudgement(JudgeVerdict.invalid, 0);
  }
  return judgeChoose(
    answerIndex: answerIndex,
    chosen: chosen,
    optionCount: optionCount,
  );
}
