// 第一章章 Boss 与补救的判定逻辑（纯 Dart，无界面依赖）。
//
// 规则依据：docs/product/physics.md 第 2.2、2.3 节（章 Boss、失败与再挑战）。
// 生命值与通过门槛由物理学科自定，不共享（#23 裁定）。
// 题目为原创，见 ch01_boss_questions.dart。
import 'dart:math' as math;

/// 知识点（对应第一章四个关卡）。
enum BossPoint { p1, p2, p3, p4 }

extension BossPointTitle on BossPoint {
  String get title => switch (this) {
        BossPoint.p1 => 'P1 刻度尺读数',
        BossPoint.p2 => 'P2 平均速度计算',
        BossPoint.p3 => 'P3 匀速与变速',
        BossPoint.p4 => 'P4 选择参照物',
      };
}

/// 每个知识点对应的一句「道理」，游戏结束时告诉学生刚才用到了什么（PH-IN-18）。
extension BossPointPrinciple on BossPoint {
  String get principle => switch (this) {
        BossPoint.p1 => '读刻度尺要估读到分度值的下一位，并带上单位。',
        BossPoint.p2 => '平均速度等于总路程除以总时间，不是速度的简单平均。',
        BossPoint.p3 => '相等时间内通过的路程都相等，才是匀速直线运动。',
        BossPoint.p4 => '运动与静止是相对的，取决于选哪个物体作参照物。',
      };
}

/// Boss 生命值：每答对一题造成 1 点伤害。
const int bossMaxHp = 8;

/// 通过门槛：累计造成不少于 6 点伤害（即正确率 ≥ 75%）。
const int bossPassDamage = 6;

class BossQuestion {
  const BossQuestion(
    this.prompt, {
    required this.point,
    required this.options,
    required this.correctIndex,
    required this.explanation,
  });

  final String prompt;
  final BossPoint point;
  final List<String> options;
  final int correctIndex;

  /// 答错时给出的原理解释（不直接显示答案之外的内容）。
  final String explanation;

  bool judge(int chosenIndex) => chosenIndex == correctIndex;
}

/// 一次 Boss 挑战的记录。
class BossAttempt {
  BossAttempt(this.questions);

  final List<BossQuestion> questions;
  final List<bool> _results = [];

  int get answered => _results.length;

  /// 已造成的伤害（答对的题数）。
  int get damage => _results.where((r) => r).length;

  /// 剩余生命值。
  int get hp => math.max(0, bossMaxHp - damage);

  bool get finished => answered >= questions.length;

  bool get passed => finished && damage >= bossPassDamage;

  /// 记录第 [answered] 题的作答，返回是否答对。
  bool answer(int chosenIndex) {
    if (finished) {
      throw StateError('boss attempt already finished');
    }
    final correct = questions[answered].judge(chosenIndex);
    _results.add(correct);
    return correct;
  }

  /// 本次挑战中至少答对一题的知识点，按关卡顺序。
  List<BossPoint> get usedPoints {
    final used = <BossPoint>{};
    for (var i = 0; i < _results.length; i++) {
      if (_results[i]) used.add(questions[i].point);
    }
    return used.toList()..sort((a, b) => a.index.compareTo(b.index));
  }

  /// 本次挑战中出现错误的知识点，错题多的在前，次数相同按关卡顺序。
  List<BossPoint> get weakPoints {
    final wrong = <BossPoint, int>{};
    for (var i = 0; i < _results.length; i++) {
      if (!_results[i]) {
        final point = questions[i].point;
        wrong[point] = (wrong[point] ?? 0) + 1;
      }
    }
    final points = wrong.keys.toList()
      ..sort((a, b) {
        final byCount = wrong[b]!.compareTo(wrong[a]!);
        return byCount != 0 ? byCount : a.index.compareTo(b.index);
      });
    return points;
  }
}

/// 补救关：每个薄弱知识点取一道备用题，须全部答对后才能再次挑战。
List<BossQuestion> remediationFor(
  List<BossPoint> weak,
  Map<BossPoint, BossQuestion> reserve,
) =>
    [for (final point in weak) reserve[point]!];
