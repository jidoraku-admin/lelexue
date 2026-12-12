// S-37-c：与英语 17.8（EN-T-093 已合并，PR #2873）的真实联调测试。
// 直接引用 apps/english 的纯 Dart 领域类 DailyScreenTime（无 Flutter 依赖），
// 逐秒比对共通 evaluatePlaytime 与英语 status，不再用参照实现。
// 数值均为测试用，非线上配置。
// ignore_for_file: avoid_relative_lib_imports
import 'package:flutter_test/flutter_test.dart';
import 'package:shared/playtime/playtime.dart';

import '../../../../apps/english/lib/domain/screen_time_limit.dart';

PlaytimeReminder mapStatus(ScreenTimeStatus s) {
  switch (s) {
    case ScreenTimeStatus.ok:
      return PlaytimeReminder.none;
    case ScreenTimeStatus.nearLimit:
      return PlaytimeReminder.approaching;
    case ScreenTimeStatus.overLimit:
      return PlaytimeReminder.reached;
  }
}

void main() {
  void sweep(int limitMin, int warnMin) {
    final shared = PlaytimeConfig(
      dailyLimitMinutes: limitMin,
      reminderLeadMinutes: warnMin,
    );
    final en = DailyScreenTime(
      DateTime(2026, 12, 12),
      config: ScreenTimeConfig(
        dailyLimit: Duration(minutes: limitMin),
        warnBefore: Duration(minutes: warnMin),
      ),
    );
    for (var s = 0; s <= (limitMin + 1) * 60; s++) {
      expect(mapStatus(en.status), evaluatePlaytime(s, shared), reason: 's=$s');
      en.add(const Duration(seconds: 1));
    }
  }

  test('真实英语 DailyScreenTime 与共通判定逐秒一致（有预告）', () => sweep(10, 2));
  test('真实英语 DailyScreenTime 与共通判定逐秒一致（预告为 0）', () => sweep(5, 0));

  test('英语未配置上限时不提醒，对应共通 config 为 null', () {
    final en = DailyScreenTime(DateTime(2026, 12, 12));
    en.add(const Duration(hours: 9));
    expect(en.status, ScreenTimeStatus.ok);
    expect(en.remaining, isNull);
  });

  test('英语配置更新后不清零累计，与共通语义一致', () {
    final en = DailyScreenTime(
      DateTime(2026, 12, 12),
      config: const ScreenTimeConfig(
        dailyLimit: Duration(minutes: 10),
        warnBefore: Duration(minutes: 2),
      ),
    )..add(const Duration(minutes: 6));
    expect(en.status, ScreenTimeStatus.ok);
    en.updateConfig(const ScreenTimeConfig(
      dailyLimit: Duration(minutes: 8),
      warnBefore: Duration(minutes: 2),
    ));
    expect(en.status, ScreenTimeStatus.nearLimit);
    expect(en.total, const Duration(minutes: 6));
  });
}
