/// 全站唯一的「正确率 → 星数」口径（S-76-j）。
/// 结算页只调 [starsForAccuracy]；各科新接入统一用它，不再自设阈值。
library star_rating;

/// 三星阈值：正确率 ≥90%。
const double kStarsThree = 0.9;

/// 两星阈值：正确率 ≥60%。
const double kStarsTwo = 0.6;

/// 一星阈值：正确率 ≥30%。
const double kStarsOne = 0.3;

/// 正确率换星数（0～3）。口径：≥90%→3，≥60%→2，≥30%→1，其余 0。
/// 0 星不保底：total ≤ 0 或正确率 <30% 如实给 0 星，是否「至少 1 星」由调用方的
/// 进度写入规则决定，不在本函数内 clamp。correct 会被限制在 0～total。
int starsForAccuracy(int correct, int total) {
  if (total <= 0) return 0;
  final r = correct.clamp(0, total) / total;
  if (r >= kStarsThree) return 3;
  if (r >= kStarsTwo) return 2;
  if (r >= kStarsOne) return 1;
  return 0;
}
