/// 开放条件（S-82-a）：本单元各课达到 2★；没到条件不锁死。依据 unit-exam.md 第 2 节。
/// 「掌握」统一函数落地后只替换 [LessonStarsGate] 的 starsOf，入口接口不变。
library exam_gate;

import 'exam_models.dart';

abstract interface class ExamGate {
  ExamReadiness readiness(ExamScope scope);
}

class LessonStarsGate implements ExamGate {
  LessonStarsGate({
    required this.spec,
    required this.starsOf,
    this.requiredStars = 2,
    this.unlockAll = false,
  });

  final ExamSpec spec;

  /// 课编号 → 当前星级（各科用自己的进度读出）。
  final int Function(String lessonId) starsOf;
  final int requiredStars;

  /// 对应 `--dart-define=LELEXUE_UNLOCK_ALL=true`，由各科入口传入。
  final bool unlockAll;

  @override
  ExamReadiness readiness(ExamScope scope) {
    final lessons = {for (final u in spec.unitsIn(scope)) for (final p in u.points) p.lessonId};
    final remaining = lessons.where((l) => starsOf(l) < requiredStars).length;
    return ExamReadiness(ready: unlockAll || remaining == 0, remainingLessons: unlockAll ? 0 : remaining, unlockAll: unlockAll);
  }
}
