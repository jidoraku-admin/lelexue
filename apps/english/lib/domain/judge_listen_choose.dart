/// 听选判题（WBS 9.4，英语-42）。
///
/// 依据 docs/product/english-question-templates-g3.md §3：
/// listen_choose 答案 kind 为 choice，每题 1 分；必须有 stem.audio。
library;

enum JudgeVerdict { correct, wrong, invalid }

class ListenChooseJudgement {
  const ListenChooseJudgement(this.verdict, this.score);
  final JudgeVerdict verdict;
  final int score;
}

/// 判一道听选题。[answerIndex] 为标准答案索引，[chosen] 为学生所选（null 表示未选），
/// [optionCount] 为选项数，[hasAudio] 为题干是否带音频。
/// 题目本身不合格（无音频、索引越界、选项数不在 2–6）返回 invalid，得 0 分。
/// 学生所选为空或越界同样返回 invalid，不当作答错。
ListenChooseJudgement judgeListenChoose({
  required int answerIndex,
  required int? chosen,
  required int optionCount,
  required bool hasAudio,
}) {
  const invalid = ListenChooseJudgement(JudgeVerdict.invalid, 0);
  if (!hasAudio) return invalid;
  if (optionCount < 2 || optionCount > 6) return invalid;
  if (answerIndex < 0 || answerIndex >= optionCount) return invalid;
  if (chosen == null || chosen < 0 || chosen >= optionCount) return invalid;
  return chosen == answerIndex
      ? const ListenChooseJudgement(JudgeVerdict.correct, 1)
      : const ListenChooseJudgement(JudgeVerdict.wrong, 0);
}
