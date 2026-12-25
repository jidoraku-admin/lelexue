import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/notification/notification.dart';
import 'package:shared/notification/notification_impl.dart';
import 'package:shared/widgets/widgets.dart';

void main() {
  final uid = UserId('u1');
  // 北京时间 12:00 = UTC 04:00
  final noon = DateTime.utc(2026, 12, 5, 4);

  Future<InMemoryNotificationService> enabled() async {
    final s = InMemoryNotificationService();
    await s.setEnabled(uid, true, actor: NotificationActor.guardian);
    return s;
  }

  test('默认关闭，拒绝送达', () async {
    final s = InMemoryNotificationService();
    expect(await s.submit(uid, title: 't', body: 'b', now: noon),
        DeliveryDecision.rejectedDisabled);
    expect(await s.list(uid), isEmpty);
  });

  test('撤回 push 同意后不送达（S-74-d），即使已开启', () async {
    final s = await enabled();
    expect(
        await s.submit(uid,
            title: 't', body: 'b', now: noon, pushWithdrawn: true),
        DeliveryDecision.rejectedWithdrawn);
    expect(await s.list(uid), isEmpty);
    expect(await s.submit(uid, title: 't', body: 'b', now: noon),
        DeliveryDecision.deliver);
  });

  test('学生不可开启，家长可开启并记录同意，任何人可关闭', () async {
    final s = InMemoryNotificationService();
    expect(() => s.setEnabled(uid, true, actor: NotificationActor.student),
        throwsA(isA<NotificationException>()));
    final on = await s.setEnabled(uid, true, actor: NotificationActor.guardian);
    expect(on.enabled, isTrue);
    expect(on.guardianConsentAt, isNotNull);
    final off =
        await s.setEnabled(uid, false, actor: NotificationActor.student);
    expect(off.enabled, isFalse);
  });

  test('夜间不送达（本地 22:00 与 07:59），08:00 恢复', () async {
    final s = await enabled();
    expect(
        await s.submit(uid,
            title: 't', body: 'b', now: DateTime.utc(2026, 12, 5, 14)),
        DeliveryDecision.rejectedQuietHours);
    expect(
        await s.submit(uid,
            title: 't', body: 'b', now: DateTime.utc(2026, 12, 4, 23, 59)),
        DeliveryDecision.rejectedQuietHours);
    expect(
        await s.submit(uid,
            title: 't', body: 'b', now: DateTime.utc(2026, 12, 5, 0)),
        DeliveryDecision.deliver);
  });

  test('每天最多 1 条，按本地日；次日恢复', () async {
    final s = await enabled();
    expect(await s.submit(uid, title: 'a', body: '', now: noon),
        DeliveryDecision.deliver);
    expect(
        await s.submit(uid,
            title: 'b', body: '', now: noon.add(const Duration(hours: 1))),
        DeliveryDecision.rejectedDailyLimit);
    expect(
        await s.submit(uid,
            title: 'c', body: '', now: noon.add(const Duration(days: 1))),
        DeliveryDecision.deliver);
    final l = await s.list(uid);
    expect(l.map((n) => n.title), ['c', 'a']);
  });

  test('标记已读；未知 id 抛异常', () async {
    final s = await enabled();
    await s.submit(uid, title: 'a', body: '', now: noon);
    final id = (await s.list(uid)).single.id;
    await s.markRead(uid, id, noon);
    expect((await s.list(uid)).single.isRead, isTrue);
    expect(() => s.markRead(uid, 'zzz', noon),
        throwsA(isA<NotificationException>()));
  });

  testWidgets('NotificationList 展示与空态', (tester) async {
    await tester.pumpWidget(const MaterialApp(
        home: Scaffold(body: NotificationList(items: []))));
    expect(find.text('暂无通知'), findsOneWidget);
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: NotificationList(items: [
      AppNotification(
          id: 'n1', userId: uid, title: '标题', body: '内容', createdAt: noon)
    ]))));
    expect(find.text('标题'), findsOneWidget);
    expect(find.text('内容'), findsOneWidget);
  });
}
