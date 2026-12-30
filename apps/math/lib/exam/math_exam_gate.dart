// 数学单元测试开放条件（MA-201）：本单元各课（有题的非拓展课）都达到 2★。
// 「掌握」统一判定落地后，只需把 [starsOf] 换成新判定。
import 'package:shared/exam.dart';

import '../units/lesson_manifest.dart';

/// 返回开放状态。[starsOf] 给 [LessonSpec] 的当前星级（与单元页同口径）。
ExamReadiness mathUnitExamReadiness(
  int unitNo,
  int Function(LessonSpec) starsOf, {
  bool unlockAll = false,
  bool Function(LessonSpec)? hasItems,
}) {
  final lessons = [
    for (final l in lessonsOfUnit(unitNo))
      if (!l.extension && (hasItems?.call(l) ?? true)) l,
  ];
  final remaining = lessons.where((l) => starsOf(l) < 2).length;
  return ExamReadiness(
    ready: unlockAll || remaining == 0,
    remainingLessons: unlockAll ? 0 : remaining,
    unlockAll: unlockAll,
  );
}


/// 期中、期末：范围内各单元的各课都达到 2★ 才算就绪（没到不锁死，只提示还差几课）。
/// [starsOfUnit] 给某单元的星级函数（调用方按单元读取目录后给出）。
ExamReadiness mathScopeExamReadiness(
  Iterable<int> unitNos,
  int Function(LessonSpec) Function(int unitNo) starsOfUnit, {
  bool unlockAll = false,
  bool Function(LessonSpec)? Function(int unitNo)? hasItemsOfUnit,
}) {
  var remaining = 0;
  for (final n in unitNos) {
    final stars = starsOfUnit(n);
    final r = mathUnitExamReadiness(n, stars, hasItems: hasItemsOfUnit?.call(n));
    remaining += r.remainingLessons;
  }
  return ExamReadiness(
    ready: unlockAll || remaining == 0,
    remainingLessons: unlockAll ? 0 : remaining,
    unlockAll: unlockAll,
  );
}
