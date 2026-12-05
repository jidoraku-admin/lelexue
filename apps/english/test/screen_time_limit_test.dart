import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/screen_time_limit.dart';

void main() {
  final day = DateTime(2026, 12, 5);

  test('未配置上限不提醒', () {
    final t = DailyScreenTime(day)..add(const Duration(hours: 5));
    expect(t.status, ScreenTimeStatus.ok);
    expect(t.remaining, isNull);
  });

  test('预告与超限', () {
    final t = DailyScreenTime(
      day,
      config: const ScreenTimeConfig(
        dailyLimit: Duration(minutes: 60),
        warnBefore: Duration(minutes: 10),
      ),
    );
    t.add(const Duration(minutes: 49));
    expect(t.status, ScreenTimeStatus.ok);
    t.add(const Duration(minutes: 1));
    expect(t.status, ScreenTimeStatus.nearLimit);
    expect(t.remaining, const Duration(minutes: 10));
    t.add(const Duration(minutes: 10));
    expect(t.status, ScreenTimeStatus.overLimit);
    expect(t.remaining, Duration.zero);
  });

  test('负值忽略，配置更新不清零', () {
    final t = DailyScreenTime(day)
      ..add(const Duration(minutes: 30))
      ..add(const Duration(minutes: -5));
    expect(t.total, const Duration(minutes: 30));
    t.updateConfig(const ScreenTimeConfig(dailyLimit: Duration(minutes: 20)));
    expect(t.status, ScreenTimeStatus.overLimit);
  });

  test('同日判定', () {
    expect(
      isSameDay(DateTime(2026, 12, 5, 1), DateTime(2026, 12, 5, 23)),
      isTrue,
    );
    expect(isSameDay(DateTime(2026, 12, 5), DateTime(2026, 12, 6)), isFalse);
  });
}
