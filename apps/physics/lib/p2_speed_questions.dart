// 第一章 P2「测量小车的平均速度」题目（原创，共 5 题，用于 1★ 判定）。
//
// 教材依据：人教版八年级上册第一章第 4 节 p.32「测量小车运动的速度」：
// 用刻度尺测路程、停表测时间，由 v = s / t 求平均速度。
// 题目与数值为原创，不入库教材原文。
import 'core/speed_answer.dart';

/// 平均速度数值题：给出路程与时间，学生输入「数值 + 单位」。
class SpeedQuestion {
  const SpeedQuestion(
    this.prompt, {
    required this.distanceM,
    required this.timeS,
  });
  final String prompt;
  final double distanceM;
  final double timeS;

  /// 标准答案（m/s）：v = s / t。
  double get trueSpeedMps => distanceM / timeS;

  SpeedJudgement judge(String input) => judgeSpeedAnswer(input, trueSpeedMps);
}
