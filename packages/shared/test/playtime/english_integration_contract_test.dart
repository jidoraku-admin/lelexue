// S-37-c：与英语 17.8（apps/english/lib/domain/screen_time_limit.dart）联调的契约测试。
// 英语侧 ScreenTimeConfig/DailyScreenTime 的判定阈值在此以等价的本地参照实现复现，
// 逐秒比对共通 evaluatePlaytime 与 LocalPlaytimeTracker 的结果，保证两侧语义一致。
// 数值均为测试用，非线上配置。
import 'package:flutter_test/flutter_test.dart';
import 'package:shared/core/core.dart';
import 'package:shared/playtime/local_playtime_tracker.dart';
import 'package:shared/playtime/playtime.dart';

/// 英语 DailyScreenTime.status 的等价参照：>= 上限 为 over；>= 上限-预告 为 near。
PlaytimeReminder englishStatus(int usedSec, int limitMin, int warnMin) {
  final limit = Duration(minutes: limitMin);
  final total = Duration(seconds: usedSec);
  if (total >= limit) return PlaytimeReminder.reached;
  if (total >= limit - Duration(minutes: warnMin)) {
    return PlaytimeReminder.approaching;
  }
  return PlaytimeReminder.none;
}

void main() {
  final u = UserId('u1');

  test('配置映射逐秒一致（limit→dailyLimitMinutes，warn→reminderLeadMinutes）', () {
    final cfg = PlaytimeConfig(dailyLimitMinutes: 10, reminderLeadMinutes: 2);
    for (var s = 0; s <= 11 * 60; s++) {
      expect(evaluatePlaytime(s, cfg), englishStatus(s, 10, 2), reason: 's=$s');
    }
  });

  test('提前量为 0：只有 none 与 reached', () {
    final cfg = PlaytimeConfig(dailyLimitMinutes: 5, reminderLeadMinutes: 0);
    for (var s = 0; s <= 6 * 60; s++) {
      expect(evaluatePlaytime(s, cfg), englishStatus(s, 5, 0), reason: 's=$s');
    }
  });

  test('未配置（config 为 null）不提醒，对应英语 dailyLimit 为 null', () async {
    final tr = LocalPlaytimeTracker(InMemoryPlaytimeStore());
    final t0 = DateTime(2026, 12, 11, 9);
    await tr.start(u, t0);
    expect(
      await tr.reminder(u, t0.add(const Duration(hours: 5)), null),
      PlaytimeReminder.none,
    );
  });

  test('追踪器累计经提醒判定，与英语按累计时长判定的级别一致', () async {
    final tr = LocalPlaytimeTracker(InMemoryPlaytimeStore());
    final cfg = PlaytimeConfig(dailyLimitMinutes: 10, reminderLeadMinutes: 2);
    final t0 = DateTime(2026, 12, 11, 9);
    await tr.start(u, t0);
    for (final s in [0, 479, 480, 599, 600, 900]) {
      final now = t0.add(Duration(seconds: s));
      expect(
        await tr.reminder(u, now, cfg),
        englishStatus(s, 10, 2),
        reason: 's=$s',
      );
    }
  });

  test('配置更新后立即生效且不清零已累计', () async {
    final tr = LocalPlaytimeTracker(InMemoryPlaytimeStore());
    final t0 = DateTime(2026, 12, 11, 9);
    await tr.start(u, t0);
    final now = t0.add(const Duration(minutes: 6));
    expect(
      await tr.reminder(
        u,
        now,
        PlaytimeConfig(dailyLimitMinutes: 10, reminderLeadMinutes: 2),
      ),
      PlaytimeReminder.none,
    );
    expect(
      await tr.reminder(
        u,
        now,
        PlaytimeConfig(dailyLimitMinutes: 8, reminderLeadMinutes: 2),
      ),
      PlaytimeReminder.approaching,
    );
    expect(await tr.usedSeconds(u, now), 360);
  });

  test('跨日换日：新一天从 0 起算（对应英语按本地日换新实例）', () async {
    final tr = LocalPlaytimeTracker(InMemoryPlaytimeStore());
    final cfg = PlaytimeConfig(dailyLimitMinutes: 10, reminderLeadMinutes: 2);
    final t0 = DateTime(2026, 12, 11, 23, 55);
    await tr.start(u, t0);
    await tr.stop(u, t0.add(const Duration(minutes: 4)));
    expect(
      await tr.reminder(u, DateTime(2026, 12, 12, 8), cfg),
      PlaytimeReminder.none,
    );
  });
}
