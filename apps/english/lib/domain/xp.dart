/// 英语经验与等级（v0.16.1 §经验与等级，#7）。
///
/// 规则：每个知识点首次达到 2★ 时给予一次经验（由 Progress.applyMastery 保证只发一次）。
/// 经验数值与等级曲线是英语的学科参数（小事），后续可由后台配置替换。
library;

/// 首次达到 2★ 的经验值。
const xpPerMastery = 20;

/// 发放经验的星级：只在首次 2★ 发放（WBS 14.1）。
const xpMasteryLevel = 2;

/// 每升一级所需掌握（2★）的知识点数。
const masteredPerLevel = 5;

/// 每级所需经验：第 n 级需要的累计经验为 (n - 1) * xpPerLevel。
const xpPerLevel = xpPerMastery * masteredPerLevel;

/// 等级由掌握（2★）的知识点数决定（从 1 开始）。
int levelForMastered(int masteredCount) =>
    masteredCount < 0 ? 1 : masteredCount ~/ masteredPerLevel + 1;

/// 距离下一级还需要掌握的知识点数。
int masteredToNextLevel(int masteredCount) {
  final c = masteredCount < 0 ? 0 : masteredCount;
  return levelForMastered(c) * masteredPerLevel - c;
}

/// 当前等级（从 1 开始）；经验恒等于 2★ 知识点数 × [xpPerMastery]。
int levelForXp(int xp) => levelForMastered(xp < 0 ? 0 : xp ~/ xpPerMastery);

/// 距离下一级还需要的经验。
int xpToNextLevel(int xp) {
  final x = xp < 0 ? 0 : xp;
  return levelForXp(x) * xpPerLevel - x;
}
