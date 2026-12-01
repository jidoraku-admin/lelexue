// 第一章闯关进度（纯 Dart）：P1 → P2 → P3 → P4 顺序解锁，全部通过后显示徽章预览。
//
// 设计依据：docs/product/physics.md v0.12 第 7 节（闯关 P1→P2→P3→P4，通关解锁「机械运动观测区」徽章）。
// 通关标准沿用 1★ 规则（正确率 ≥80% 且不少于 5 题）。
// 徽章只在本地预览，不发布掌握度事件；徽章判定接入共通游戏化后再替换（见 #5 F7）。

enum SliceLevel { p1, p2, p3, p4 }

/// 通关规则：不少于 5 题，且正确率 ≥80%。
bool passesSliceLevel({required int correct, required int total}) =>
    total >= 5 && correct / total >= 0.8;

class SliceProgress {
  const SliceProgress([this.passed = const {}]);

  final Set<SliceLevel> passed;

  /// 第一关始终可进入；其余关需要前一关已通关。
  bool isUnlocked(SliceLevel level) {
    if (level == SliceLevel.p1) return true;
    final previous = SliceLevel.values[level.index - 1];
    return passed.contains(previous);
  }

  bool isPassed(SliceLevel level) => passed.contains(level);

  bool get badgeEarned => passed.length == SliceLevel.values.length;

  SliceProgress markPassed(SliceLevel level) =>
      SliceProgress({...passed, level});
}
