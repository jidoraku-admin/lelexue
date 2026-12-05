/// Boss 生命值与阶段（WBS 12.3a，英语-57）。
///
/// 依据 docs/product/english-game-design.md §6：生命值 100；每道正确题造成
/// 100 ÷ 题数 的伤害，伤害总和 ≥ 90 即击败（等价于分数率 ≥ 90%）；
/// 生命值降到 60、30 时进入下一阶段；阶段只由伤害进度决定，与时间无关；
/// 答错不扣玩家任何东西，也不回血（失败不设惩罚）。
library;

const int bossMaxHealth = 100;
const int bossDefeatDamage = 90;
const int bossPhase2Health = 60;
const int bossPhase3Health = 30;

class BossHealth {
  /// [total] 为验收卷题数，[correct] 为已答对题数。
  const BossHealth({required this.total, this.correct = 0})
    : assert(total > 0),
      assert(correct >= 0);

  final int total;
  final int correct;

  int get _hits => correct > total ? total : correct;

  /// 已造成伤害 = 答对数 × 100 ÷ 题数。
  double get damage => _hits * bossMaxHealth / total;

  /// 剩余生命值（0–100）。
  double get health => bossMaxHealth - damage;

  /// 伤害 ≥ 90 即击败（整数比较，与 UnitAcceptance.passed 同口径）。
  bool get defeated => _hits * bossMaxHealth >= bossDefeatDamage * total;

  /// 当前阶段 1–3：生命值 ≤60 进入 2，≤30 进入 3（整数比较避免浮点误差）。
  int get phase {
    final c = _hits * bossMaxHealth;
    if (c >= (bossMaxHealth - bossPhase3Health) * total) return 3;
    if (c >= (bossMaxHealth - bossPhase2Health) * total) return 2;
    return 1;
  }

  /// 答对一题后的新状态；已击败后不再变化。
  BossHealth hit() =>
      defeated ? this : BossHealth(total: total, correct: correct + 1);

  /// 答错：生命值不变（不回血、不惩罚）。
  BossHealth miss() => this;
}
