// 第四章章 Boss 与补救的判定逻辑（纯 Dart，无界面依赖）。
//
// 参数依据：docs/product/physics-ch4-new-gameplay-design.md 第 6.2 节（PH-406）。
// 9 题正式题（第 1–4 节各 2 题，第 5 节 1 题）、生命值 9、通过门槛 7 点伤害（正确率 ≥ 75%）；
// 不设时限与连击加成。题目为原创，见 assets/data/ch04-boss.json。
import 'dart:math' as math;

/// 知识点（对应第四章第 1–5 节）。
enum Ch04BossPoint { s1, s2, s3, s4, s5 }

extension Ch04BossPointTitle on Ch04BossPoint {
  String get title => switch (this) {
        Ch04BossPoint.s1 => '第 1 节 光的直线传播',
        Ch04BossPoint.s2 => '第 2 节 光的反射',
        Ch04BossPoint.s3 => '第 3 节 平面镜成像',
        Ch04BossPoint.s4 => '第 4 节 光的折射',
        Ch04BossPoint.s5 => '第 5 节 光的色散',
      };
}

/// Boss 生命值：每答对一题造成 1 点伤害。
const int ch04BossMaxHp = 9;

/// 通过门槛：累计造成不少于 7 点伤害（正确率 ≥ 75%）。
const int ch04BossPassDamage = 7;

class Ch04BossQuestion {
  const Ch04BossQuestion(
    this.prompt, {
    required this.point,
    required this.options,
    required this.correctIndex,
    required this.explanation,
  });

  final String prompt;
  final Ch04BossPoint point;
  final List<String> options;
  final int correctIndex;

  /// 答错时给出的原理解释。
  final String explanation;

  bool judge(int chosenIndex) => chosenIndex == correctIndex;
}

/// 一次 Boss 挑战的记录。
class Ch04BossAttempt {
  Ch04BossAttempt(this.questions);

  final List<Ch04BossQuestion> questions;
  final List<bool> _results = [];

  int get answered => _results.length;

  int get damage => _results.where((r) => r).length;

  int get hp => math.max(0, ch04BossMaxHp - damage);

  bool get finished => answered >= questions.length;

  bool get passed => finished && damage >= ch04BossPassDamage;

  bool answer(int chosenIndex) {
    if (finished) {
      throw StateError('boss attempt already finished');
    }
    final correct = questions[answered].judge(chosenIndex);
    _results.add(correct);
    return correct;
  }

  /// 出现错误的知识点，错题多的在前，次数相同按节序。
  List<Ch04BossPoint> get weakPoints {
    final wrong = <Ch04BossPoint, int>{};
    for (var i = 0; i < _results.length; i++) {
      if (!_results[i]) {
        final point = questions[i].point;
        wrong[point] = (wrong[point] ?? 0) + 1;
      }
    }
    return wrong.keys.toList()
      ..sort((a, b) {
        final byCount = wrong[b]!.compareTo(wrong[a]!);
        return byCount != 0 ? byCount : a.index.compareTo(b.index);
      });
  }
}

/// 补救关：每个薄弱知识点取一道备用题，须全部答对后才能再次挑战。
List<Ch04BossQuestion> ch04RemediationFor(
  List<Ch04BossPoint> weak,
  Map<Ch04BossPoint, Ch04BossQuestion> reserve,
) =>
    [for (final point in weak) reserve[point]!];
