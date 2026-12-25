/// 应用内通知内存实现（S-30-b）。
///
/// 依据 决定 0033 第 5 条、英语 17.3。只做应用内展示，不做系统推送。
/// 判定委托给 [decideDelivery]；「每天」按用户本地日计算。上线前须法务复核。
library notification_impl;

import '../core/core.dart';
import 'notification.dart';

class InMemoryNotificationService implements NotificationService {
  final Map<UserId, NotificationSettings> _settings = {};
  final Map<UserId, List<AppNotification>> _items = {};
  int _seq = 0;

  @override
  Future<NotificationSettings> getSettings(UserId userId) async =>
      _settings[userId] ?? NotificationSettings(userId: userId);

  @override
  Future<NotificationSettings> setEnabled(
    UserId userId,
    bool enabled, {
    required NotificationActor actor,
  }) async {
    if (enabled && actor != NotificationActor.guardian) {
      throw NotificationException('only guardian can enable notifications');
    }
    final current = await getSettings(userId);
    final next = enabled
        ? NotificationSettings(
            userId: userId,
            enabled: true,
            guardianConsentAt:
                current.guardianConsentAt ?? DateTime.now().toUtc(),
          )
        : NotificationSettings(
            userId: userId,
            enabled: false,
            guardianConsentAt: current.guardianConsentAt,
          );
    _settings[userId] = next;
    return next;
  }

  DateTime _local(DateTime utc, Duration offset) => utc.add(offset);

  @override
  Future<DeliveryDecision> submit(
    UserId userId, {
    required String title,
    required String body,
    required DateTime now,
    Duration utcOffset = const Duration(hours: 8),
    bool pushWithdrawn = false,
  }) async {
    if (!now.isUtc) throw ArgumentError.value(now, 'now', 'must be UTC');
    final local = _local(now, utcOffset);
    final list = _items[userId] ?? const <AppNotification>[];
    final deliveredToday = list.where((n) {
      final l = _local(n.createdAt, utcOffset);
      return l.year == local.year &&
          l.month == local.month &&
          l.day == local.day;
    }).length;
    final decision = decideDelivery(
      settings: await getSettings(userId),
      localTime: local,
      deliveredToday: deliveredToday,
      pushWithdrawn: pushWithdrawn,
    );
    if (decision == DeliveryDecision.deliver) {
      _seq++;
      (_items[userId] ??= []).add(AppNotification(
        id: 'n$_seq',
        userId: userId,
        title: title,
        body: body,
        createdAt: now,
      ));
    }
    return decision;
  }

  @override
  Future<List<AppNotification>> list(UserId userId) async {
    final l = List<AppNotification>.of(_items[userId] ?? const []);
    l.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return l;
  }

  @override
  Future<void> markRead(
      UserId userId, String notificationId, DateTime at) async {
    final l = _items[userId];
    final i = l?.indexWhere((n) => n.id == notificationId) ?? -1;
    if (l == null || i < 0) {
      throw NotificationException('notification not found: $notificationId');
    }
    if (l[i].isRead) return;
    final n = l[i];
    l[i] = AppNotification(
      id: n.id,
      userId: n.userId,
      title: n.title,
      body: n.body,
      createdAt: n.createdAt,
      readAt: at,
    );
  }
}
