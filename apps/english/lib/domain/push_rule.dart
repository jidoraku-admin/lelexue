/// 夜间不推送与推送规则（WBS 17.3，英语-68）。
///
/// 规则（未成年人条款，上线前须法务复核）：
/// - 22:00–8:00 不推送；
/// - 每天最多 1 条；
/// - 默认关闭，家长同意后才可开启；
/// - 第一版只做应用内通知，系统推送留待下一阶段。
library;

/// 推送设置。默认关闭且未获家长同意。
class PushSettings {
  const PushSettings({this.enabled = false, this.parentConsent = false});

  final bool enabled;
  final bool parentConsent;

  /// 只有家长同意后，开启才生效。
  PushSettings withEnabled(bool value) => PushSettings(
    enabled: value && parentConsent,
    parentConsent: parentConsent,
  );

  /// 家长撤回同意时同时关闭推送。
  PushSettings withConsent(bool value) =>
      PushSettings(enabled: value && enabled, parentConsent: value);
}

/// 是否处于静默时段（22:00 起至次日 8:00 前）。
bool isQuietHour(DateTime t) => t.hour >= 22 || t.hour < 8;

/// 此刻能否发出一条推送。[sentToday] 为当天（本地日期）已发条数。
bool canPush({
  required PushSettings settings,
  required DateTime now,
  required int sentToday,
}) =>
    settings.enabled &&
    settings.parentConsent &&
    !isQuietHour(now) &&
    sentToday < 1;
