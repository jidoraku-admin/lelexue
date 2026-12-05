import 'package:flutter_test/flutter_test.dart';
import 'package:shared/core/core.dart';
import 'package:shared/notification/notification.dart';

void main() {
  final uid = UserId('u1');
  final consent = DateTime.utc(2026, 12, 1);
  final noon = DateTime(2026, 12, 5, 12);

  test('不推送时段边界：22:00 起，08:00 解除', () {
    expect(isQuietHours(DateTime(2026, 12, 5, 21, 59)), isFalse);
    expect(isQuietHours(DateTime(2026, 12, 5, 22, 0)), isTrue);
    expect(isQuietHours(DateTime(2026, 12, 5, 0, 0)), isTrue);
    expect(isQuietHours(DateTime(2026, 12, 5, 7, 59)), isTrue);
    expect(isQuietHours(DateTime(2026, 12, 5, 8, 0)), isFalse);
  });

  test('默认关闭；开启需家长同意', () {
    expect(NotificationSettings(userId: uid).enabled, isFalse);
    expect(() => NotificationSettings(userId: uid, enabled: true),
        throwsArgumentError);
  });

  test('判定顺序与每日上限', () {
    final on = NotificationSettings(
        userId: uid, enabled: true, guardianConsentAt: consent);
    expect(
        decideDelivery(
            settings: NotificationSettings(userId: uid),
            localTime: noon,
            deliveredToday: 0),
        DeliveryDecision.rejectedDisabled);
    expect(
        decideDelivery(
            settings: on,
            localTime: DateTime(2026, 12, 5, 23),
            deliveredToday: 0),
        DeliveryDecision.rejectedQuietHours);
    expect(decideDelivery(settings: on, localTime: noon, deliveredToday: 1),
        DeliveryDecision.rejectedDailyLimit);
    expect(decideDelivery(settings: on, localTime: noon, deliveredToday: 0),
        DeliveryDecision.deliver);
  });

  test('通知数据校验', () {
    expect(
        () => AppNotification(
            id: '', userId: uid, title: 't', body: 'b', createdAt: consent),
        throwsArgumentError);
    expect(
        () => AppNotification(
            id: 'n',
            userId: uid,
            title: 't',
            body: 'b',
            createdAt: DateTime(2026)),
        throwsArgumentError);
    expect(
        AppNotification(
                id: 'n', userId: uid, title: 't', body: 'b', createdAt: consent)
            .isRead,
        isFalse);
  });
}
