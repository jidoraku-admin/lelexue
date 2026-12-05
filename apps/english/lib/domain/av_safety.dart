/// 视听安全与防过度检查（WBS 15.3，英语-65）。
///
/// 依据：english-game-design.md §7.6、§10；english-reward-design.md §5；
/// 决定 0043（闪烁每秒不超过 3 次，约 20 分钟休息提示可关闭但不得隐藏）。
/// 本文件只提供纯逻辑检查，不产生分数。
library;

/// 闪烁上限（0043 第 1 条）。
const int maxFlashesPerSecond = 3;

/// 连续学习约 20 分钟提示休息（0043 第 5 条）。
const Duration restReminderAfter = Duration(minutes: 20);

/// 每天奖励弹窗上限（reward §5）。
const int maxRewardPopupsPerDay = 5;

/// 默认音量，适中。
const double defaultVolume = 0.6;

/// 动效规格，用于资产验收与运行时检查。
class EffectSpec {
  const EffectSpec({required this.name, required this.flashesPerSecond});
  final String name;
  final double flashesPerSecond;
}

/// 返回超过闪烁上限的动效名称；空列表表示通过。
List<String> findFlashViolations(Iterable<EffectSpec> effects) => [
      for (final e in effects)
        if (e.flashesPerSecond > maxFlashesPerSecond) e.name,
    ];

/// 运行时限频：返回允许使用的闪烁频率。
/// 未成年人模式默认降低动效强度（0043 第 6 条），上限减半。
double allowedFlashRate(double requested, {bool minorMode = false}) {
  final cap = minorMode ? maxFlashesPerSecond / 2 : maxFlashesPerSecond * 1.0;
  if (requested < 0) return 0;
  return requested > cap ? cap : requested;
}

/// 休息提示：累计连续学习时长，达到 20 分钟提示。
/// 提示可关闭，但本类不提供「隐藏」选项（0043 第 5 条）。
class RestReminder {
  Duration _elapsed = Duration.zero;

  /// 累计学习时间；[gap] 为与上次作答的间隔，超过 5 分钟视为已休息并清零。
  void addStudyTime(Duration d, {Duration gap = Duration.zero}) {
    if (gap > const Duration(minutes: 5)) _elapsed = Duration.zero;
    _elapsed += d;
  }

  bool get shouldShow => _elapsed >= restReminderAfter;

  /// 关闭本次提示；再累计满 20 分钟后会再次提示。
  void dismiss() => _elapsed = Duration.zero;
}

/// 奖励弹窗限流：每天最多 5 个，超出进入收藏箱，不打断。
class RewardPopupLimiter {
  int _shown = 0;
  final List<String> collectionBox = [];

  /// 返回 true 表示可弹窗；false 表示已放入收藏箱。
  bool offer(String rewardId) {
    if (_shown < maxRewardPopupsPerDay) {
      _shown++;
      return true;
    }
    collectionBox.add(rewardId);
    return false;
  }

  int get shownToday => _shown;

  /// 跨天重置弹窗计数；收藏箱内容保留（中断不失去奖励）。
  void newDay() => _shown = 0;
}

/// 音轨优先级：讲解语音播放时背景音乐压低（§7.6）。
double musicVolumeFor({required double base, required bool voicePlaying}) {
  final v = voicePlaying ? base * 0.3 : base;
  return v.clamp(0.0, 1.0);
}
