// 第一章 P3「判断匀速与变速」题目（原创，共 5 题，用于 1★ 判定）。
//
// 教材依据：人教版八年级上册第一章第 3 节 p.27–p.29（匀速与变速按相同时间内路程判断）。
// 数据与情境为原创，不入库教材原文。
import 'core/uniform_motion.dart';

class UniformQuestion {
  const UniformQuestion(
    this.prompt, {
    required this.intervalS,
    required this.cumulativeM,
    this.explanation = '',
  });

  final String prompt;

  /// 相邻记录之间的时间间隔（s）。
  final double intervalS;

  /// 每个时间点的累计路程（m），第一个数据点为起点。
  final List<double> cumulativeM;

  /// 本题讲解（题库 explanation）：答对、答错后都按本题数据说明，不用通用句。
  final String explanation;

  /// 第 i 个时间点对应的时间（s）。
  double timeAt(int i) => intervalS * i;

  /// 标准答案。
  MotionKind get answer => classifyMotion(cumulativeM);

  bool judge(MotionKind chosen) => chosen == answer;
}
