import 'dart:math';

import 'unit.dart';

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

/// 课内首轮减量（EN-T-806）：本课的项全取，前面课的项最多补 [maxPrior] 个；
/// 本课项太少时再多补几个，凑到至少 [minTotal] 个（不拿后面课的项凑数）。
/// 第 1 课没有「前面课」时行为与 [scopeByLesson] 相同。
List<T> scopeByLessonCapped<T>(
  List<T> items,
  int? lesson,
  int? Function(T) lessonOf, {
  int seed = 0,
  int maxPrior = 3,
  int minTotal = 4,
}) {
  final all = scopeByLesson<T>(items, lesson, lessonOf, seed: seed);
  if (lesson == null) return all;
  final cur = [
    for (final it in all)
      if ((lessonOf(it) ?? 0) == lesson) it,
  ];
  final prior = [
    for (final it in all)
      if ((lessonOf(it) ?? 0) != lesson) it,
  ];
  final room = maxPrior > minTotal - cur.length
      ? maxPrior
      : minTotal - cur.length;
  return [...cur, ...prior.take(room < 0 ? 0 : room)];
}

/// 读数据里的 `lesson` 字段；缺失或不是正整数返回 null。
int? lessonTagOf(Object? raw) {
  final v = raw is Map ? raw['lesson'] : null;
  return v is int && v >= 1 ? v : null;
}

/// 课内词表按课过滤（EN-T-473）：碎片拼词、交叉填字等直接读单元词表的玩法用它。
/// [lesson] 为课号（从 1 起）：只取本课和已学过各课的词，本课在前；词不属于本课及前面各课的一律不取。
/// [lesson] 为空或超出课数时取整个单元词表（原行为）。
List<({String en, String zh})> unitWordsForLesson(Unit unit, int? lesson) {
  final all = [for (final w in unit.words) (en: w.en, zh: w.zh)];
  if (lesson == null || lesson < 1 || lesson > unit.lessons.length) return all;
  int? lessonOf(({String en, String zh}) w) {
    for (var i = lesson - 1; i >= 0; i--) {
      if (unit.lessons[i].words.contains(w.en)) return i + 1;
    }
    return null;
  }

  final scoped = [
    for (final w in all)
      if (lessonOf(w) != null) w,
  ];
  // 本课词在前，其后是越近的前面课；同一课内保持词表原顺序（轮转由玩法自己做）。
  final order = {for (final w in scoped) w.en: lessonOf(w)!};
  final sorted = [...scoped]
    ..sort((a, b) => order[b.en]!.compareTo(order[a.en]!));
  return sorted;
}
