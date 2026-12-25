/// 应用内通知接口定义（S-30-a）。
///
/// 依据 决定 0033 第 5 条、0038 第 1 条（真人 2026-12-03 已确认）、英语 17.3。
/// 本文件只定义接口、规则常量与纯判定函数，不含存储与展示实现（S-30-b）。
/// 第一版只做应用内通知，不做系统推送。上线前须法务复核。
library notification;

import '../core/core.dart';

/// 不推送时段：本地时间 22:00（含）至次日 08:00（不含）。
const int quietStartMinute = 22 * 60;
const int quietEndMinute = 8 * 60;

/// 每个用户每个本地日最多送达的通知条数。
const int maxNotificationsPerDay = 1;

/// 判断本地时间 [localTime] 是否处于不推送时段。
bool isQuietHours(DateTime localTime) {
  final minute = localTime.hour * 60 + localTime.minute;
  return minute >= quietStartMinute || minute < quietEndMinute;
}

/// 通知开关的修改者。学生端不可自行开启（英语 17.3）。
enum NotificationActor { guardian, student }

/// 通知设置。默认关闭；开启必须有家长同意记录。
class NotificationSettings {
  NotificationSettings({
    required this.userId,
    this.enabled = false,
    this.guardianConsentAt,
  }) {
    if (guardianConsentAt != null && !guardianConsentAt!.isUtc) {
      throw ArgumentError.value(
          guardianConsentAt, 'guardianConsentAt', 'must be UTC');
    }
    if (enabled && guardianConsentAt == null) {
      throw ArgumentError('enabled requires guardian consent');
    }
  }

  final UserId userId;
  final bool enabled;

  /// 家长同意时间（UTC）；未同意为空。
  final DateTime? guardianConsentAt;
}

/// 一条应用内通知。
class AppNotification {
  AppNotification({
    required this.id,
    required this.userId,
    required this.title,
    required this.body,
    required this.createdAt,
    this.readAt,
  }) {
    if (id.trim().isEmpty) {
      throw ArgumentError.value(id, 'id', 'must not be empty');
    }
    if (title.trim().isEmpty) {
      throw ArgumentError.value(title, 'title', 'must not be empty');
    }
    if (!createdAt.isUtc || (readAt != null && !readAt!.isUtc)) {
      throw ArgumentError('timestamps must be UTC');
    }
  }

  final String id;
  final UserId userId;
  final String title;
  final String body;
  final DateTime createdAt;
  final DateTime? readAt;

  bool get isRead => readAt != null;
}

/// 投递判定结果。
enum DeliveryDecision {
  /// 可以送达。
  deliver,

  /// 用户未开启（默认关闭或无家长同意）。
  rejectedDisabled,

  /// 处于 22:00–08:00。
  rejectedQuietHours,

  /// 当日已达上限。
  rejectedDailyLimit,

  /// 监护人已撤回 push 同意（S-74-d），一律不送达。
  rejectedWithdrawn,
}

/// 纯判定：按设置、本地时间与当日已送达条数决定是否送达。
DeliveryDecision decideDelivery({
  required NotificationSettings settings,
  required DateTime localTime,
  required int deliveredToday,
  bool pushWithdrawn = false,
}) {
  if (pushWithdrawn) return DeliveryDecision.rejectedWithdrawn;
  if (!settings.enabled) return DeliveryDecision.rejectedDisabled;
  if (isQuietHours(localTime)) return DeliveryDecision.rejectedQuietHours;
  if (deliveredToday >= maxNotificationsPerDay) {
    return DeliveryDecision.rejectedDailyLimit;
  }
  return DeliveryDecision.deliver;
}

/// 应用内通知异常。
class NotificationException implements Exception {
  NotificationException(this.message);
  final String message;
  @override
  String toString() => 'NotificationException: $message';
}

/// 应用内通知服务接口。
abstract class NotificationService {
  /// 读取设置；从未设置过时返回默认关闭的设置。
  Future<NotificationSettings> getSettings(UserId userId);

  /// 修改开关。[actor] 为学生时开启必须抛 [NotificationException]；
  /// 家长开启时记录同意时间；任何人都可以关闭。
  Future<NotificationSettings> setEnabled(
    UserId userId,
    bool enabled, {
    required NotificationActor actor,
  });

  /// 提交一条通知，按 [decideDelivery] 判定；[now] 为 UTC，
  /// [utcOffset] 为用户本地时区偏移，用于判定不推送时段与「每天」。
  Future<DeliveryDecision> submit(
    UserId userId, {
    required String title,
    required String body,
    required DateTime now,
    Duration utcOffset = const Duration(hours: 8),
    bool pushWithdrawn = false,
  });

  /// 列出已送达的通知，新的在前。
  Future<List<AppNotification>> list(UserId userId);

  /// 标记已读。
  Future<void> markRead(UserId userId, String notificationId, DateTime at);
}
