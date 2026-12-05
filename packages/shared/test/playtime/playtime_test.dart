// S-37-a：防沉迷时长接口的配置校验与纯判定函数测试（数值均为测试用，非线上配置）。
import 'package:flutter_test/flutter_test.dart';
import 'package:shared/playtime/playtime.dart';

void main() {
  final cfg = PlaytimeConfig(dailyLimitMinutes: 10, reminderLeadMinutes: 2);

  test('未到提前量：none', () {
    expect(evaluatePlaytime(0, cfg), PlaytimeReminder.none);
    expect(evaluatePlaytime(8 * 60 - 1, cfg), PlaytimeReminder.none);
  });

  test('进入提前量：approaching，边界含等于', () {
    expect(evaluatePlaytime(8 * 60, cfg), PlaytimeReminder.approaching);
    expect(evaluatePlaytime(10 * 60 - 1, cfg), PlaytimeReminder.approaching);
  });

  test('达到上限：reached，边界含等于', () {
    expect(evaluatePlaytime(10 * 60, cfg), PlaytimeReminder.reached);
    expect(evaluatePlaytime(99999, cfg), PlaytimeReminder.reached);
  });

  test('提前量为 0：none 直接到 reached', () {
    final c = PlaytimeConfig(dailyLimitMinutes: 5, reminderLeadMinutes: 0);
    expect(evaluatePlaytime(5 * 60 - 1, c), PlaytimeReminder.none);
    expect(evaluatePlaytime(5 * 60, c), PlaytimeReminder.reached);
  });

  test('非法输入抛 ArgumentError', () {
    expect(() => evaluatePlaytime(-1, cfg), throwsArgumentError);
    expect(() => PlaytimeConfig(dailyLimitMinutes: 0, reminderLeadMinutes: 0),
        throwsArgumentError);
    expect(() => PlaytimeConfig(dailyLimitMinutes: 5, reminderLeadMinutes: 5),
        throwsArgumentError);
    expect(() => PlaytimeConfig(dailyLimitMinutes: 5, reminderLeadMinutes: -1),
        throwsArgumentError);
  });
}
