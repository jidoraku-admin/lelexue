import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/progress.dart';
import 'package:lelexue_english/domain/unit_acceptance.dart';

void main() {
  test('未通过安排补救后锁定验收，补救完成后解除', () {
    final p = Progress();
    expect(p.remediationPending, isFalse);

    p.startAcceptanceRemediation(['q1', 'q2']);
    expect(p.remediationPending, isTrue);
    expect(
      const UnitAcceptance().canAttempt(
        attemptsToday: 0,
        remediationPending: p.remediationPending,
        lastAttemptAt: null,
        now: DateTime(2026, 11, 30, 12),
      ),
      isFalse,
    );

    p.finishAcceptanceRemediation();
    expect(p.remediationPending, isFalse);
    expect(p.acceptanceRemediation, isEmpty);
  });

  test('补救安排随进度保存与读取', () {
    final p = Progress()..startAcceptanceRemediation(['q1']);
    final restored = Progress.fromJson(p.toJson());
    expect(restored.acceptanceRemediation, ['q1']);
    expect(restored.remediationPending, isTrue);
  });

  test('重新安排补救会覆盖之前的安排', () {
    final p = Progress()..startAcceptanceRemediation(['q1', 'q2']);
    p.startAcceptanceRemediation(['q3']);
    expect(p.acceptanceRemediation, ['q3']);
  });
}
