// 单元页 → 单元测试的启动信息（MA-201）。
import 'package:shared/exam.dart';

class MathExamLaunch {
  const MathExamLaunch({required this.unitNo, required this.readiness, required this.openLesson});
  final int unitNo;
  final ExamReadiness readiness;

  /// 考完「回去补学」：打开该课的学习页（课编号同学习数据）。
  final void Function(String lessonId) openLesson;
}
