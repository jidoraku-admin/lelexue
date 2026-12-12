/// 难度升降（WBS 10.1，英语-48）。
///
/// 依据 docs/product/english-features.md 难度规则：
/// - 同一知识点连续答对 3 题，难度上调一级；
/// - 连续答错 2 题，难度下调一级，并附加讲解；
/// - 难度范围 1–5（见 english-question-templates-g3.md），不跨学段，调整后连续计数清零。
library;

const int minDifficulty = 1;
const int maxDifficulty = 5;
const int correctStreakToRaise = 3;
const int wrongStreakToLower = 2;

/// 一个知识点上的难度状态，不可变。
class DifficultyState {
  const DifficultyState({
    required this.difficulty,
    this.correctStreak = 0,
    this.wrongStreak = 0,
  });

  final int difficulty;
  final int correctStreak;
  final int wrongStreak;
}

/// 一次作答后的结果。[explain] 为 true 时须向学生附加讲解。
class DifficultyOutcome {
  const DifficultyOutcome(this.state, {this.explain = false});
  final DifficultyState state;
  final bool explain;
}

DifficultyOutcome adjustDifficulty(DifficultyState s, {required bool correct}) {
  if (correct) {
    final streak = s.correctStreak + 1;
    if (streak >= correctStreakToRaise) {
      final d = s.difficulty < maxDifficulty ? s.difficulty + 1 : s.difficulty;
      return DifficultyOutcome(DifficultyState(difficulty: d));
    }
    return DifficultyOutcome(
      DifficultyState(difficulty: s.difficulty, correctStreak: streak),
    );
  }
  final streak = s.wrongStreak + 1;
  if (streak >= wrongStreakToLower) {
    final d = s.difficulty > minDifficulty ? s.difficulty - 1 : s.difficulty;
    return DifficultyOutcome(DifficultyState(difficulty: d), explain: true);
  }
  return DifficultyOutcome(
    DifficultyState(difficulty: s.difficulty, wrongStreak: streak),
  );
}
