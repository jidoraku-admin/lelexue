import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/challenge_limit.dart';

void main() {
  final d = DateTime(2026, 12, 5);
  Duration h(int x, [int m = 0]) => Duration(hours: x, minutes: m);

  test('无历史可挑战', () {
    expect(checkChallenge(history: [], now: d.add(h(9))).allowed, isTrue);
  });
  test('间隔不足 2 小时被拦，给出最早时间', () {
    final r = checkChallenge(history: [d.add(h(9))], now: d.add(h(10, 59)));
    expect(r.block, ChallengeBlock.tooSoon);
    expect(r.nextAllowedAt, d.add(h(11)));
  });
  test('恰好 2 小时可挑战', () {
    expect(
      checkChallenge(history: [d.add(h(9))], now: d.add(h(11))).allowed,
      isTrue,
    );
  });
  test('当天两次后达上限，次日 0 点解除', () {
    final r = checkChallenge(
      history: [d.add(h(8)), d.add(h(11))],
      now: d.add(h(20)),
    );
    expect(r.block, ChallengeBlock.dailyLimit);
    expect(r.nextAllowedAt, DateTime(2026, 12, 6));
  });
  test('昨天的次数不计入今天，且跨日间隔仍生效', () {
    final late = DateTime(2026, 12, 4, 23, 30);
    final r1 = checkChallenge(
      history: [late],
      now: DateTime(2026, 12, 5, 0, 10),
    );
    expect(r1.block, ChallengeBlock.tooSoon);
    final r2 = checkChallenge(
      history: [late],
      now: DateTime(2026, 12, 5, 1, 30),
    );
    expect(r2.allowed, isTrue);
  });
}
