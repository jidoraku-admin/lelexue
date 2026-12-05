// S-30-c：通知规则测试（夜间不推送、每天上限、默认关闭）。
// 依据 决定 0033 第 5 条、英语 17.3。与 notification_impl_test 互补，覆盖组合与边界。
import 'package:flutter_test/flutter_test.dart';
import 'package:shared/core/core.dart';
import 'package:shared/notification/notification.dart';
import 'package:shared/notification/notification_impl.dart';

void main() {
  final a = UserId('a');
  final b = UserId('b');
  // 北京时间 12:00 = UTC 04:00
  final noon = DateTime.utc(2026, 12, 5, 4);

  Future<InMemoryNotificationService> on(List<UserId> users) async {
    final s = InMemoryNotificationService();
    for (final u in users) {
      await s.setEnabled(u, true, actor: NotificationActor.guardian);
    }
    return s;
  }

  test('默认关闭优先于夜间与上限判定', () {
    final d = decideDelivery(
      settings: NotificationSettings(userId: a),
      localTime: DateTime(2026, 12, 5, 23),
      deliveredToday: 5,
    );
    expect(d, DeliveryDecision.rejectedDisabled);
  });

  test('夜间优先于每日上限', () {
    final d = decideDelivery(
      settings: NotificationSettings(
        userId: a,
        enabled: true,
        guardianConsentAt: DateTime.utc(2026),
      ),
      localTime: DateTime(2026, 12, 5, 3),
      deliveredToday: 1,
    );
    expect(d, DeliveryDecision.rejectedQuietHours);
  });

  test('夜间被拒的提交不占用当日名额', () async {
    final s = await on([a]);
    // 本地 23:00 被拒
    expect(
      await s.submit(
        a,
        title: 't',
        body: '',
        now: DateTime.utc(2026, 12, 5, 15),
      ),
      DeliveryDecision.rejectedQuietHours,
    );
    expect(await s.list(a), isEmpty);
    // 同一本地日 12:00 仍可送达
    expect(
      await s.submit(a, title: 't', body: '', now: noon),
      DeliveryDecision.deliver,
    );
  });

  test('上限被拒的提交不入库', () async {
    final s = await on([a]);
    await s.submit(a, title: '1', body: '', now: noon);
    expect(
      await s.submit(
        a,
        title: '2',
        body: '',
        now: noon.add(const Duration(hours: 1)),
      ),
      DeliveryDecision.rejectedDailyLimit,
    );
    expect((await s.list(a)).length, 1);
  });

  test('用户之间互不影响：开关与上限按用户', () async {
    final s = await on([a]);
    expect(
      await s.submit(a, title: 't', body: '', now: noon),
      DeliveryDecision.deliver,
    );
    expect(
      await s.submit(b, title: 't', body: '', now: noon),
      DeliveryDecision.rejectedDisabled,
    );
    await s.setEnabled(b, true, actor: NotificationActor.guardian);
    expect(
      await s.submit(b, title: 't', body: '', now: noon),
      DeliveryDecision.deliver,
    );
    expect(await s.list(a), hasLength(1));
    expect(await s.list(b), hasLength(1));
  });

  test('关闭后立即停止送达；再次开启保留首次同意时间', () async {
    final s = await on([a]);
    final first = (await s.getSettings(a)).guardianConsentAt;
    await s.setEnabled(a, false, actor: NotificationActor.student);
    expect(
      await s.submit(a, title: 't', body: '', now: noon),
      DeliveryDecision.rejectedDisabled,
    );
    final again = await s.setEnabled(
      a,
      true,
      actor: NotificationActor.guardian,
    );
    expect(again.guardianConsentAt, first);
  });

  test('学生开启失败后设置仍为默认关闭', () async {
    final s = InMemoryNotificationService();
    await expectLater(
      s.setEnabled(a, true, actor: NotificationActor.student),
      throwsA(isA<NotificationException>()),
    );
    final st = await s.getSettings(a);
    expect(st.enabled, isFalse);
    expect(st.guardianConsentAt, isNull);
  });

  test('「每天」按用户时区：UTC-5 下跨本地日各送 1 条', () async {
    final s = await on([a]);
    const west = Duration(hours: -5);
    final t1 = DateTime.utc(2026, 12, 5, 15, 30); // 本地 12-05 10:30
    final t2 = DateTime.utc(2026, 12, 6, 14, 0); // 本地 12-06 09:00
    expect(
      await s.submit(a, title: '1', body: '', now: t1, utcOffset: west),
      DeliveryDecision.deliver,
    );
    expect(
      await s.submit(a, title: '2', body: '', now: t2, utcOffset: west),
      DeliveryDecision.deliver,
    );
    expect(await s.list(a), hasLength(2));
  });

  test('非 UTC 时间提交抛 ArgumentError', () async {
    final s = await on([a]);
    expect(
      () => s.submit(a, title: 't', body: '', now: DateTime(2026, 12, 5, 12)),
      throwsArgumentError,
    );
  });
}
