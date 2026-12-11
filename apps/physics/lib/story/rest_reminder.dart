// 休息提示（PH-206，决定 0043 第 5 条）：连续学习约 20 分钟提示远眺休息，提示可关闭但不得隐藏。
// 纯逻辑，不依赖界面；时间由调用方传入，便于测试。
const Duration physicsRestAfter = Duration(minutes: 20);
const Duration physicsRestGap = Duration(minutes: 5);

class PhysicsRestReminder {
  Duration _elapsed = Duration.zero;

  /// 累计学习时间；[gap] 为与上次操作的间隔，超过 5 分钟视为已休息并清零。
  void addStudyTime(Duration d, {Duration gap = Duration.zero}) {
    if (gap > physicsRestGap) _elapsed = Duration.zero;
    _elapsed += d;
  }

  bool get shouldShow => _elapsed >= physicsRestAfter;

  /// 关闭本次提示；再累计满 20 分钟后才会再次提示。
  void dismiss() => _elapsed = Duration.zero;
}
