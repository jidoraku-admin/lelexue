/// 考试开放判定（S-82-a）。
///
/// 开放条件：范围内各课达到 2★（先用「课完成」判定接上，「掌握」统一函数落地后只换这一处）。
/// 没到条件不锁死：入口显示还有几课，并允许「先试试」。
library exam_gate;

import 'exam_spec.dart';

class ExamReadiness {
  const ExamReadiness({required this.pendingLessonIds, required this.unlockAll});

  /// 范围内尚未完成的课。
  final List<String> pendingLessonIds;

  /// LELEXUE_UNLOCK_ALL 开启。
  final bool unlockAll;

  /// 满足开考条件。
  bool get ready => unlockAll || pendingLessonIds.isEmpty;

  /// 任何时候都能进入（「先试试」），故恒为 true；入口页据 [ready] 决定是否显示提示。
  bool get canEnter => true;
}

abstract class ExamGate {
  const ExamGate();

  ExamReadiness evaluate(ExamScope scope);

  bool isReady(ExamScope scope) => evaluate(scope).ready;
}

/// 用「课是否完成」回调实现（各科传入 LessonLampState.allDone 的结果）。
class LessonDoneExamGate extends ExamGate {
  const LessonDoneExamGate({required this.spec, required this.isLessonDone, this.unlockAll = false});

  final ExamSpec spec;
  final bool Function(String lessonId) isLessonDone;
  final bool unlockAll;

  @override
  ExamReadiness evaluate(ExamScope scope) {
    final pending = <String>[];
    for (final u in spec.unitsIn(scope)) {
      for (final k in u.kps) {
        if (!pending.contains(k.lessonId) && !isLessonDone(k.lessonId)) pending.add(k.lessonId);
      }
    }
    return ExamReadiness(pendingLessonIds: pending, unlockAll: unlockAll);
  }
}
