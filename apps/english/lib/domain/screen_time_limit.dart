/// 防沉迷时长提醒（WBS 17.8，英语-113）：领域逻辑。
///
/// 依据：0006 A1、0030 第 10 条、0030 第 7 条（D-24）：
/// - 每日时长上限与提醒，数值由后台配置，本仓库不写具体数值；
/// - 时长只在本地累计，只用于提醒，不上报；
/// - 提醒不改变学习内容与分数。
/// 界面接入与法务确认范围（17.7/17.8）待后续。
library;

import 'package:shared/playtime/playtime.dart';

/// 把共通下发的 [PlaytimeConfig]（分钟）转成英语领域配置；null 表示未取得配置，不提醒。
ScreenTimeConfig screenTimeConfigFromPlaytime(PlaytimeConfig? c) {
  if (c == null) return const ScreenTimeConfig();
  return ScreenTimeConfig(
    dailyLimit: Duration(minutes: c.dailyLimitMinutes),
    warnBefore: Duration(minutes: c.reminderLeadMinutes),
  );
}

/// 后台下发的配置。[dailyLimit] 为 null 表示未配置，此时不提醒。
class ScreenTimeConfig {
  const ScreenTimeConfig({this.dailyLimit, this.warnBefore});

  /// 每日时长上限。
  final Duration? dailyLimit;

  /// 达到上限前多久给出预告；null 表示不预告。
  final Duration? warnBefore;
}

enum ScreenTimeStatus { ok, nearLimit, overLimit }

/// 单日本地累计。跨日由调用方按本地日期换新实例。
class DailyScreenTime {
  DailyScreenTime(this.day, {this.config = const ScreenTimeConfig()});

  /// 本地日期。
  final DateTime day;
  ScreenTimeConfig config;
  Duration _total = Duration.zero;

  Duration get total => _total;

  /// 累计学习时长；负值忽略。
  void add(Duration d) {
    if (d.isNegative) return;
    _total += d;
  }

  /// 后台配置更新后立即生效，不清零已累计。
  void updateConfig(ScreenTimeConfig c) => config = c;

  ScreenTimeStatus get status {
    final limit = config.dailyLimit;
    if (limit == null) return ScreenTimeStatus.ok;
    if (_total >= limit) return ScreenTimeStatus.overLimit;
    final warn = config.warnBefore;
    if (warn != null && _total >= limit - warn) {
      return ScreenTimeStatus.nearLimit;
    }
    return ScreenTimeStatus.ok;
  }

  /// 距上限剩余时长；未配置返回 null，已超过返回 0。
  Duration? get remaining {
    final limit = config.dailyLimit;
    if (limit == null) return null;
    final r = limit - _total;
    return r.isNegative ? Duration.zero : r;
  }
}

/// 是否同一本地日历日。
bool isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;
