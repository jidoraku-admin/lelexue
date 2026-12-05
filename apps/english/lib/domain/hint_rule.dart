/// 提示规则（WBS 10.2，英语-49）。
///
/// 依据 docs/product/english-game-design.md §9.2：
/// - 允许使用提示，但使用提示的题目最多计 1★；
/// - 使用提示的题目不计入 2★、3★ 的判定；
/// - 提示内容指向规则，不直接给答案（由内容侧保证，本文件只管计星）。
library;

const int hintStarCap = 1;

/// 一道题作答后的星级贡献。[correct] 为是否答对，[hintUsed] 为是否用过提示，
/// [earnedStar] 为该题按题型本应计入的星级（1–3）。答错返回 0。
int starForAnswer({
  required bool correct,
  required bool hintUsed,
  required int earnedStar,
}) {
  if (!correct) return 0;
  final star = earnedStar.clamp(1, 3);
  return hintUsed && star > hintStarCap ? hintStarCap : star;
}

/// 该题是否计入 [targetStar]（2 或 3）的判定。用过提示一律不计入。
bool countsTowardStar({
  required bool correct,
  required bool hintUsed,
  required int targetStar,
}) {
  if (!correct || hintUsed) return false;
  return targetStar >= 2;
}
