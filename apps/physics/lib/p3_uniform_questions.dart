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
  });

  final String prompt;

  /// 相邻记录之间的时间间隔（s）。
  final double intervalS;

  /// 每个时间点的累计路程（m），第一个数据点为起点。
  final List<double> cumulativeM;

  /// 第 i 个时间点对应的时间（s）。
  double timeAt(int i) => intervalS * i;

  /// 标准答案。
  MotionKind get answer => classifyMotion(cumulativeM);

  bool judge(MotionKind chosen) => chosen == answer;
}

const List<UniformQuestion> p3UniformQuestions = [
  UniformQuestion(
    '灯灯：赛道计时器每隔 10 s 记录一次小车走过的路程，数据如下。小车做的是匀速还是变速运动？',
    intervalS: 10,
    cumulativeM: [0, 150, 300, 450],
  ),
  UniformQuestion(
    '灯灯：小车每隔 1 s 记录一次路程，数据如下。小车做的是匀速还是变速运动？',
    intervalS: 1,
    cumulativeM: [0, 2, 5, 9, 14],
  ),
  UniformQuestion(
    '灯灯：小车每隔 1 s 记录一次路程，数据如下。小车做的是匀速还是变速运动？',
    intervalS: 1,
    cumulativeM: [0, 0.8, 1.6, 2.4, 3.2],
  ),
  UniformQuestion(
    '灯灯：小车每隔 2 s 记录一次路程，数据如下。小车做的是匀速还是变速运动？',
    intervalS: 2,
    cumulativeM: [0, 3, 6, 9, 15],
  ),
  UniformQuestion(
    '灯灯：小车每隔 5 s 记录一次路程，数据如下。小车做的是匀速还是变速运动？',
    intervalS: 5,
    cumulativeM: [0, 10, 25, 40, 55],
  ),
];
