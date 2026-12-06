// S-37-b：本地累计与提醒测试（数值均为测试用，非线上配置）。
import 'package:flutter_test/flutter_test.dart';
import 'package:shared/core/core.dart';
import 'package:shared/playtime/local_playtime_tracker.dart';
import 'package:shared/playtime/playtime.dart';

void main() {
  final u = UserId('u1');
  final t0 = DateTime(2026, 12, 10, 10, 0, 0); // 本地时间
  final cfg = PlaytimeConfig(dailyLimitMinutes: 10, reminderLeadMinutes: 2);
  late LocalPlaytimeTracker tr;
  setUp(() => tr = LocalPlaytimeTracker(InMemoryPlaytimeStore()));

  test('start/stop 累计，进行中也计入', () async {
    await tr.start(u, t0);
    expect(await tr.usedSeconds(u, t0.add(const Duration(seconds: 30))), 30);
    await tr.stop(u, t0.add(const Duration(seconds: 60)));
    expect(await tr.usedSeconds(u, t0.add(const Duration(hours: 1))), 60);
  });

  test('重复 start 与未开始 stop 无副作用', () async {
    await tr.stop(u, t0);
    await tr.start(u, t0);
    await tr.start(u, t0.add(const Duration(seconds: 20)));
    await tr.stop(u, t0.add(const Duration(seconds: 40)));
    expect(await tr.usedSeconds(u, t0.add(const Duration(seconds: 40))), 40);
  });

  test('多段累计', () async {
    await tr.start(u, t0);
    await tr.stop(u, t0.add(const Duration(seconds: 10)));
    await tr.start(u, t0.add(const Duration(seconds: 100)));
    await tr.stop(u, t0.add(const Duration(seconds: 125)));
    expect(await tr.usedSeconds(u, t0.add(const Duration(seconds: 200))), 35);
  });

  test('跨本地日清零', () async {
    await tr.start(u, t0);
    await tr.stop(u, t0.add(const Duration(minutes: 5)));
    expect(await tr.usedSeconds(u, DateTime(2026, 12, 11, 0, 0, 1)), 0);
  });

  test('进行中分段跨午夜按日拆分', () async {
    await tr.start(u, DateTime(2026, 12, 10, 23, 59, 50));
    final after = DateTime(2026, 12, 11, 0, 0, 20);
    expect(await tr.usedSeconds(u, after), 20);
    await tr.stop(u, after);
    expect(await tr.usedSeconds(u, after), 20);
  });

  test('按用户隔离', () async {
    await tr.start(u, t0);
    await tr.stop(u, t0.add(const Duration(seconds: 50)));
    expect(
      await tr.usedSeconds(UserId('u2'), t0.add(const Duration(minutes: 1))),
      0,
    );
  });

  test('提醒级别与无配置', () async {
    await tr.start(u, t0);
    expect(
      await tr.reminder(u, t0.add(const Duration(minutes: 7)), cfg),
      PlaytimeReminder.none,
    );
    expect(
      await tr.reminder(u, t0.add(const Duration(minutes: 8)), cfg),
      PlaytimeReminder.approaching,
    );
    expect(
      await tr.reminder(u, t0.add(const Duration(minutes: 10)), cfg),
      PlaytimeReminder.reached,
    );
    expect(
      await tr.reminder(u, t0.add(const Duration(minutes: 10)), null),
      PlaytimeReminder.none,
    );
  });

  test('时钟回拨不计负时长', () async {
    await tr.start(u, t0);
    expect(await tr.usedSeconds(u, t0.subtract(const Duration(minutes: 5))), 0);
  });

  test('存储损坏按无记录处理', () async {
    final store = InMemoryPlaytimeStore();
    await store.write('playtime.v1.u1', 'garbage');
    expect(await LocalPlaytimeTracker(store).usedSeconds(u, t0), 0);
  });
}
