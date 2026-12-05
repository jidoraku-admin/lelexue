/// 徽章与称号判定（WBS 14.3，英语-62）。
///
/// 依据 docs/product/english-reward-design.md §2、§3：
/// - 徽章只对应掌握表现：一次通过 Boss、补救后逆袭（弱点关通过后首次通过 Boss）、连续三天；
/// - 同一徽章只授予一次（授予键为徽章编码）；
/// - 不付费、不随机；纯逻辑，不读时钟，同输入同输出。
library;

/// 徽章编码，格式 `english.<snake_case>`，与共通徽章框架的授予键一致。
const badgeBossFirstTry = 'english.boss_first_try';
const badgeRemedialComeback = 'english.remedial_comeback';
const badgeStreak3Days = 'english.streak_3days';

/// 一次 Boss 通过的结果。
class BossPassFacts {
  const BossPassFacts({
    required this.unit,
    required this.attemptsUsed,
    required this.weaknessCleared,
  });

  final String unit;

  /// 本单元 Boss 到通过为止共挑战的次数（含通过那次，至少 1）。
  final int attemptsUsed;

  /// 通过前本单元是否有过弱点关，且已通过。
  final bool weaknessCleared;
}

/// 通过 Boss 时应授予的徽章（不含已拥有的）。
List<String> badgesForBossPass(BossPassFacts facts, Set<String> owned) {
  final out = <String>[];
  if (facts.attemptsUsed == 1 && !owned.contains(badgeBossFirstTry)) {
    out.add(badgeBossFirstTry);
  }
  if (facts.weaknessCleared && !owned.contains(badgeRemedialComeback)) {
    out.add(badgeRemedialComeback);
  }
  return out;
}

/// 学习日（只保留年月日）按连续天数判定「连续三天」。
/// [studyDays] 为有学习记录的日期，重复与乱序均可。
bool hasStreakOfThree(Iterable<DateTime> studyDays) {
  final days = <DateTime>{
    for (final d in studyDays) DateTime.utc(d.year, d.month, d.day),
  }.toList()
    ..sort();
  var run = 0;
  DateTime? prev;
  for (final d in days) {
    run = (prev != null && d.difference(prev).inDays == 1) ? run + 1 : 1;
    if (run >= 3) return true;
    prev = d;
  }
  return false;
}

/// 连续三天徽章：满足且未拥有时授予。
String? streakBadge(Iterable<DateTime> studyDays, Set<String> owned) =>
    !owned.contains(badgeStreak3Days) && hasStreakOfThree(studyDays)
        ? badgeStreak3Days
        : null;
