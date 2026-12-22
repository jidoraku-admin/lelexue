// R3 赛道测速场：纯逻辑（无界面依赖，PH-IN-39）。原创内容。
import '../../core/speed_answer.dart';

/// 小车以匀速 [speed]（m/s）运动，到达距起点 [s] 米处的时间（停表读数，s）。
double stopwatchTime(double s, double speed) {
  if (speed <= 0) throw ArgumentError('speed 须大于 0');
  return s <= 0 ? 0 : s / speed;
}

/// 学生填的数值 [value] 与单位 [unit] 是否等于真值 [trueMps]（m/s），容差同旧 P2 判题。
SpeedJudgement judgeSpeedValue(double value, SpeedUnit unit, double trueMps) {
  final mps = value * unit.toMetersPerSecond;
  final allowed = trueMps.abs() * speedRelativeTolerance + 1e-9;
  return (mps - trueMps).abs() <= allowed
      ? SpeedJudgement.correct
      : SpeedJudgement.wrongValue;
}
