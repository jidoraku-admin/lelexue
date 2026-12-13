import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/screen_time_limit.dart';
import 'package:shared/playtime/playtime.dart';

void main() {
  test('null 配置：不设上限，不提醒', () {
    final c = screenTimeConfigFromPlaytime(null);
    expect(c.dailyLimit, isNull);
    expect(c.warnBefore, isNull);
  });

  test('分钟转 Duration（测试用数值）', () {
    final c = screenTimeConfigFromPlaytime(
      PlaytimeConfig(dailyLimitMinutes: 10, reminderLeadMinutes: 2),
    );
    expect(c.dailyLimit, const Duration(minutes: 10));
    expect(c.warnBefore, const Duration(minutes: 2));
  });
}
