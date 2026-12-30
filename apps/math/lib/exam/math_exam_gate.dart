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

