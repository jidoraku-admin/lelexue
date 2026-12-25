import 'dart:math';

/// 按课过滤（EN-T-469）：课内玩法只出「本课和已学过各课」的内容，不提前出现后面课的内容。
/// 数据里每项可带 `lesson`（课号，从 1 起）；没写的项视为早就学过（任何课都能出）。
/// 排序：本课的项在前，不够再用前面课的项补，越近的课越靠前；同组内按 [seed] 确定性打乱。
List<T> scopeByLesson<T>(
  List<T> items,
  int? lesson,
  int? Function(T) lessonOf, {
  int seed = 0,
}) {
  if (lesson == null) return List.of(items);
  final rnd = Random(seed);
  final groups = <int, List<T>>{};
  for (final it in items) {
    final l = lessonOf(it) ?? 0;
    if (l > lesson) continue;
    groups.putIfAbsent(l, () => []).add(it);
  }
  final keys = groups.keys.toList()..sort((a, b) => b.compareTo(a));
  return [for (final k in keys) ...(groups[k]!..shuffle(rnd))];
}

/// 读数据里的 `lesson` 字段；缺失或不是正整数返回 null。
int? lessonTagOf(Object? raw) {
  final v = raw is Map ? raw['lesson'] : null;
  return v is int && v >= 1 ? v : null;
}
