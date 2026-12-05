// 第一章 P1 的题目（原创，共 5 题，用于 1★ 判定）。
//
// 停表题已移除：「停表小表盘读分钟、大表盘读秒」在教材原页未找到依据，
// 按 #5 总监决定（2026-11-24）不进入题库、不上线。
import 'core/readings.dart';

sealed class SliceQuestion {
  const SliceQuestion(this.prompt);
  final String prompt;
}

/// 刻度尺题：学生在 0–10 cm 刻度尺上点选物体左右两端，读出长度。
class RulerQuestion extends SliceQuestion {
  const RulerQuestion(
    super.prompt, {
    required this.startCm,
    required this.endCm,
  });
  final double startCm;
  final double endCm;
  double get trueLengthCm => endCm - startCm;
}

/// 判定一题的作答是否正确。
bool judgeQuestion(SliceQuestion q, {double? answerCm}) {
  if (q is RulerQuestion) {
    return answerCm != null && isCorrectRulerLength(answerCm, q.trueLengthCm);
  }
  return false;
}
