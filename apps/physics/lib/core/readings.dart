// 第一章 P1：刻度尺读数的判定（纯 Dart，无界面依赖）。
//
// 教材依据：人教版八年级上册第一章第 1 节（长度和时间的测量）：零刻线、量程、分度值、放置、视线、记单位；不要求估读（PH-IN-46，0085）。
// 题目与数值为原创，不入库教材原文。

/// 刻度尺的分度值（cm）。1 mm。
const double rulerDivisionCm = 0.1;

/// 读数容差（cm）：读数取整格（分度值的整数倍），容差 0.02 cm 只吸收浮点与手误，不当作估读。
/// 数值由物理学科自定（#16 v0.11 决定：数值学科自定）。
const double rulerToleranceCm = 0.02;

/// 判定刻度尺的长度读数是否正确。
///
/// [answerCm] 为学生读出的长度，[trueCm] 为物体真实长度（cm）。
bool isCorrectRulerLength(double answerCm, double trueCm) {
  return (answerCm - trueCm).abs() <= rulerToleranceCm + 1e-9;
}
