/// 连击与暴击（WBS 15.2，英语-109）。
///
/// 依据 docs/product/english-game-design.md §7.2：
/// 连击与暴击只影响视听表现与小乐台词，不加 XP，不影响分数率；
/// 暴击只在 3★ 迁移题答对时触发，结算时提示「你用上了新的知识」。
/// 本类不产生任何分数，调用方不得用它改动判分。
library;

/// 一次作答后的视听反馈。
class ComboFeedback {
  const ComboFeedback({
    required this.streak,
    required this.isCrit,
    required this.showCombo,
  });

  /// 当前连击数（答错归零）。
  final int streak;

  /// 本题是否触发暴击动画。
  final bool isCrit;

  /// 是否显示跳动的连击数字（连击达 2 次起）。
  final bool showCombo;
}

class ComboCritTracker {
  int _streak = 0;
  int _best = 0;
  int _crits = 0;

  int get streak => _streak;

  /// 本场最高连击，对应埋点 combo_max，仅用于评估刺激感。
  int get bestStreak => _best;

  /// 本场暴击次数，结算与徽章统计用。
  int get critCount => _crits;

  /// 结算时是否显示「你用上了新的知识」。
  bool get showKnowledgeUsed => _crits > 0;

  /// 记录一次作答。[isTransfer] 表示本题为 3★ 迁移题。
  ComboFeedback record({required bool correct, bool isTransfer = false}) {
    if (!correct) {
      _streak = 0;
      return const ComboFeedback(streak: 0, isCrit: false, showCombo: false);
    }
    _streak++;
    if (_streak > _best) _best = _streak;
    if (isTransfer) _crits++;
    return ComboFeedback(
      streak: _streak,
      isCrit: isTransfer,
      showCombo: _streak >= 2,
    );
  }

  void reset() {
    _streak = 0;
    _best = 0;
    _crits = 0;
  }
}
