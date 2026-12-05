/// 验收挑战次数与间隔（WBS 12.5，英语-59）。
///
/// 依据 docs/product/english-features.md §3：每天最多验收 2 次；
/// 两次验收之间至少间隔 2 小时。「每天」按传入时间的本地日历日计。
/// 纯逻辑：时间由调用方传入，便于测试，不读取系统时钟。
library;

const int maxChallengesPerDay = 2;
const Duration challengeMinGap = Duration(hours: 2);

enum ChallengeBlock { none, dailyLimit, tooSoon }

class ChallengeCheck {
  const ChallengeCheck(this.block, [this.nextAllowedAt]);

  final ChallengeBlock block;

  /// 最早可再次挑战的时间（block 为 none 时为 null）。
  final DateTime? nextAllowedAt;

  bool get allowed => block == ChallengeBlock.none;
}

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// [history] 为过往验收开始时间（无需排序）；[now] 为当前时间。
ChallengeCheck checkChallenge({
  required List<DateTime> history,
  required DateTime now,
}) {
  final today = history.where((t) => _sameDay(t, now)).toList();
  if (today.length >= maxChallengesPerDay) {
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    return ChallengeCheck(ChallengeBlock.dailyLimit, tomorrow);
  }
  final past = history.where((t) => !t.isAfter(now)).toList()..sort();
  if (past.isNotEmpty) {
    final next = past.last.add(challengeMinGap);
    if (now.isBefore(next)) return ChallengeCheck(ChallengeBlock.tooSoon, next);
  }
  return const ChallengeCheck(ChallengeBlock.none);
}
