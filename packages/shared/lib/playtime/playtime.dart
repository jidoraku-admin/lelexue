/// 防沉迷时长接口定义（S-37-a）。
///
/// 依据 决定 0030 第 7、10 条、0006 A1、identity.md §10.3（限制项 playtime_limit）。
/// - 累计在本地完成，只用于提醒，不上报、不经过掌握事件通道（0030 第 7 条）。
/// - 每日上限与提醒提前量由后台配置，具体数值在公司文件中，不写入本仓库：
///   本文件没有任何默认数值，调用方必须传入 [PlaytimeConfig]。
/// - 只对未成年人模式下带 playtime_limit 限制项的用户生效（判定见 getMinorState）。
/// 本文件只定义接口、配置结构与纯判定函数，不含存储与计时实现（S-37-b）。
/// 上线前须法务复核（0030 第 10 条）。
library playtime;

import '../core/core.dart';

/// 后台下发的时长配置。分钟数必须由配置提供，无默认值。
class PlaytimeConfig {
  PlaytimeConfig({
    required this.dailyLimitMinutes,
    required this.reminderLeadMinutes,
  }) {
    if (dailyLimitMinutes <= 0) {
      throw ArgumentError.value(
          dailyLimitMinutes, 'dailyLimitMinutes', 'must be > 0');
    }
    if (reminderLeadMinutes < 0 || reminderLeadMinutes >= dailyLimitMinutes) {
      throw ArgumentError.value(reminderLeadMinutes, 'reminderLeadMinutes',
          'must be >= 0 and < dailyLimitMinutes');
    }
  }

  /// 每个本地日的时长上限（分钟）。
  final int dailyLimitMinutes;

  /// 距上限还剩多少分钟时给出临近提醒。
  final int reminderLeadMinutes;
}

/// 提醒级别。只提醒，不强制中断学习、不扣奖励（英语游戏设计第 7 条）。
enum PlaytimeReminder {
  /// 无需提醒。
  none,

  /// 临近上限：已累计达到「上限 − 提前量」。
  approaching,

  /// 已达上限：提示今天已完成，明天见。
  reached,
}

/// 由已累计秒数判定提醒级别。纯函数，便于测试。
PlaytimeReminder evaluatePlaytime(int usedSeconds, PlaytimeConfig config) {
  if (usedSeconds < 0) {
    throw ArgumentError.value(usedSeconds, 'usedSeconds', 'must be >= 0');
  }
  final limit = config.dailyLimitMinutes * 60;
  if (usedSeconds >= limit) return PlaytimeReminder.reached;
  if (usedSeconds >= limit - config.reminderLeadMinutes * 60) {
    return PlaytimeReminder.approaching;
  }
  return PlaytimeReminder.none;
}

/// 本地累计服务接口。
///
/// - 「本地日」按设备本地时间 00:00 切分；跨日自动清零。
/// - 数据只存本机，不上报；按 [UserId] 隔离，换用户互不串账。
/// - 只有应用在前台、学习界面可见时计时；后台与锁屏不计（实现见 S-37-b）。
abstract class PlaytimeTracker {
  /// 开始计时。已在计时时重复调用无副作用。[now] 为 UTC 时间。
  Future<void> start(UserId userId, DateTime now);

  /// 停止计时并把本段时长计入当日。未开始时调用无副作用。
  Future<void> stop(UserId userId, DateTime now);

  /// [now] 所在本地日已累计秒数（含正在进行的一段）。
  Future<int> usedSeconds(UserId userId, DateTime now);

  /// 当前提醒级别。[config] 为 null（未取得后台配置或用户无 playtime_limit）时返回
  /// [PlaytimeReminder.none]，不自行假设数值。
  Future<PlaytimeReminder> reminder(
      UserId userId, DateTime now, PlaytimeConfig? config);
}
