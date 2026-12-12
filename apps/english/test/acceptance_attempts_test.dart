import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/progress.dart';
import 'package:lelexue_english/domain/unit_acceptance.dart';

void main() {
  test('验收尝试时间随进度保存并可读回', () {
    final at = DateTime.utc(2026, 11, 30, 2, 15);
    final p = Progress()..recordAcceptance(at);
    final back = Progress.fromJson(p.toJson());
    expect(back.acceptanceAttempts, [at]);
  });

  test('旧进度（无验收字段）读取为空列表', () {
    final back = Progress.fromJson({'stars': {}, 'xp': 0});
    expect(back.acceptanceAttempts, isEmpty);
  });

  test('同日已验收 2 次后不可再次开始，两次间隔不足 2 小时不可开始', () {
    const gate = UnitAcceptance();
    final now = DateTime.utc(2026, 11, 30, 12);
    expect(
      gate.canAttempt(
        attemptsToday: 2,
        lastAttemptAt: now.subtract(const Duration(hours: 3)),
        now: now,
      ),
      isFalse,
    );
    expect(
      gate.canAttempt(
        attemptsToday: 1,
        lastAttemptAt: now.subtract(const Duration(hours: 1)),
        now: now,
      ),
      isFalse,
    );
    expect(
      gate.canAttempt(
        attemptsToday: 1,
        lastAttemptAt: now.subtract(const Duration(hours: 2)),
        now: now,
      ),
      isTrue,
    );
  });
}
