// 应用挑战分局（总监中事决定，2026-12-30）：一局最多 10 题，每个知识点一局最多 3 题；
// 超出的分到后面的局，各局轮流覆盖，本课每个知识点都能练到。
// 纯数据函数：同一份题永远得到同一种分法，续做按「全部局拼起来的序号」恢复。

import 'judge.dart';

/// 一局最多题数。
const int applyRoundMaxItems = 10;

/// 一局里每个知识点最多题数。
const int applyRoundMaxPerPoint = 3;

/// 把本课应用题分成若干局。
///
/// - 每局 ≤ [perRound] 题，每个知识点每局 ≤ [perPoint] 题；
/// - 每个知识点的题保持原顺序，并且全部用上（不删题）；
/// - 知识点轮流排队：本局没排进的知识点排在下一局最前，保证各局轮流覆盖；
/// - 局内按题库原顺序排，学生看到的次序稳定。
List<List<Unit01Item>> planApplyRounds(
  List<Unit01Item> items, {
  int perRound = applyRoundMaxItems,
  int perPoint = applyRoundMaxPerPoint,
}) {
  if (items.isEmpty) return const [];
  final order = <String>[];
  final queues = <String, List<int>>{};
  for (var i = 0; i < items.length; i++) {
    final kp = items[i].kpId;
    (queues[kp] ??= []).add(i);
    if (!order.contains(kp)) order.add(kp);
  }
  final rounds = <List<Unit01Item>>[];
  var cursor = 0;
  while (queues.values.any((q) => q.isNotEmpty)) {
    final picked = <int>[];
    var seen = 0;
    var firstUnserved = -1;
    final active = [
      for (var k = 0; k < order.length; k++) order[(cursor + k) % order.length],
    ];
    for (final kp in active) {
      final q = queues[kp]!;
      if (q.isEmpty) {
        seen++;
        continue;
      }
      final room = perRound - picked.length;
      if (room <= 0) {
        if (firstUnserved < 0) firstUnserved = (cursor + seen) % order.length;
        seen++;
        continue;
      }
      final take = q.length < perPoint ? q.length : perPoint;
      final n = take < room ? take : room;
      picked.addAll(q.sublist(0, n));
      q.removeRange(0, n);
      seen++;
    }
    picked.sort();
    rounds.add([for (final i in picked) items[i]]);
    cursor = firstUnserved >= 0 ? firstUnserved : cursor;
  }
  return rounds;
}
