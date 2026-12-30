/// 课内「下一步」统一解析：学→练→闯→下一课。
/// 只给标签与回调，不读存储；各科把自己的步骤序传进来。
library lesson_flow;

import 'dart:ui' show VoidCallback;

import '../widgets/ux_labels.dart';

/// 课内步骤。
enum FlowStep {
  learn('学'),
  practice('练'),
  dare('闯');

  const FlowStep(this.name_);
  final String name_;
}

/// 解析结果：主按钮文案与点击回调（回调可空＝不可点）。
class LessonFlowNext {
  const LessonFlowNext({required this.label, this.go});
  final String label;
  final VoidCallback? go;
}

/// [steps] 为本课存在的步骤顺序；[current] 为当前步骤。
/// - 后面还有步骤：「下一步：练」，go=openStep(下一步)；
/// - 末步且有 [openNextLesson]：「下一课」；
/// - 否则「完成，回到课」，go=[back]。
/// [current] 不在 [steps] 中时按末步处理。
LessonFlowNext resolveNext({
  required List<FlowStep> steps,
  required FlowStep current,
  void Function(FlowStep step)? openStep,
  VoidCallback? openNextLesson,
  VoidCallback? back,
}) {
  final i = steps.indexOf(current);
  if (i >= 0 && i + 1 < steps.length) {
    final n = steps[i + 1];
    return LessonFlowNext(
      label: UxLabels.nextActivity(n.name_),
      go: openStep == null ? null : () => openStep(n),
    );
  }
  if (openNextLesson != null) {
    return LessonFlowNext(label: UxLabels.nextLesson(), go: openNextLesson);
  }
  return LessonFlowNext(label: UxLabels.finishBackToLesson, go: back);
}
