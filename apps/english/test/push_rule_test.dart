import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/push_rule.dart';

void main() {
  const on = PushSettings(enabled: true, parentConsent: true);
  final noon = DateTime(2026, 12, 5, 12);

  test('默认关闭', () {
    expect(
      canPush(settings: const PushSettings(), now: noon, sentToday: 0),
      isFalse,
    );
  });

  test('未获家长同意无法开启', () {
    expect(const PushSettings().withEnabled(true).enabled, isFalse);
    expect(
      const PushSettings(parentConsent: true).withEnabled(true).enabled,
      isTrue,
    );
  });

  test('撤回同意同时关闭', () {
    final s = on.withConsent(false);
    expect(s.enabled, isFalse);
    expect(s.parentConsent, isFalse);
  });

  test('22:00–8:00 静默，边界正确', () {
    DateTime h(int hour, [int m = 0]) => DateTime(2026, 12, 5, hour, m);
    expect(isQuietHour(h(21, 59)), isFalse);
    expect(isQuietHour(h(22)), isTrue);
    expect(isQuietHour(h(0)), isTrue);
    expect(isQuietHour(h(7, 59)), isTrue);
    expect(isQuietHour(h(8)), isFalse);
  });

  test('每天最多 1 条，夜间不发', () {
    expect(canPush(settings: on, now: noon, sentToday: 0), isTrue);
    expect(canPush(settings: on, now: noon, sentToday: 1), isFalse);
    expect(
      canPush(settings: on, now: DateTime(2026, 12, 5, 23), sentToday: 0),
      isFalse,
    );
  });
}
