import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/badges.dart';

void main() {
  DateTime d(int n) => DateTime(2026, 12, n, 9);

  test('一次通过 Boss 授予徽章，已有则不重复', () {
    const f = BossPassFacts(
      unit: 'u1',
      attemptsUsed: 1,
      weaknessCleared: false,
    );
    expect(badgesForBossPass(f, <String>{}), [badgeBossFirstTry]);
    expect(badgesForBossPass(f, {badgeBossFirstTry}), isEmpty);
  });

  test('多次挑战不授予一次通过；补救后通过授予逆袭', () {
    const f = BossPassFacts(unit: 'u1', attemptsUsed: 2, weaknessCleared: true);
    expect(badgesForBossPass(f, <String>{}), [badgeRemedialComeback]);
    expect(badgesForBossPass(f, {badgeRemedialComeback}), isEmpty);
  });

  test('连续三天判定：乱序、同日重复、断档', () {
    expect(hasStreakOfThree([d(3), d(1), d(2), d(2)]), isTrue);
    expect(hasStreakOfThree([d(1), d(2), d(4)]), isFalse);
    expect(hasStreakOfThree([d(1), d(2), d(4), d(5), d(6)]), isTrue);
    expect(hasStreakOfThree(<DateTime>[]), isFalse);
  });

  test('连续三天徽章只授予一次', () {
    final days = [d(1), d(2), d(3)];
    expect(streakBadge(days, <String>{}), badgeStreak3Days);
    expect(streakBadge(days, {badgeStreak3Days}), isNull);
  });
}
