// 第三章 Boss 与补救的判定逻辑（纯 Dart，无界面依赖）。
//
// 参数依据：docs/product/physics-ch3-new-gameplay-design.md 第 5.1 节（PH-306）。
// 8 题正式题、生命值 8、通过门槛 6 点伤害（正确率 ≥ 75%）；不设时限与连击加成。
// 题目为原创，见 assets/data/ch03-boss.json。
import 'dart:math' as math;

/// 知识点（对应第三章第 1–4 节）。
enum Ch03BossPoint { s1, s2, s3, s4 }

extension Ch03BossPointTitle on Ch03BossPoint {
  String get title => switch (this) {
        Ch03BossPoint.s1 => '第 1 节 温度',
        Ch03BossPoint.s2 => '第 2 节 熔化和凝固',
        Ch03BossPoint.s3 => '第 3 节 汽化和液化',
        Ch03BossPoint.s4 => '第 4 节 升华和凝华',
      };
}

/// Boss 生命值：每答对一题造成 1 点伤害。
const int ch03BossMaxHp = 8;

/// 通过门槛：累计造成不少于 6 点伤害（正确率 ≥ 75%）。
const int ch03BossPassDamage = 6;

class Ch03BossQuestion {
  const Ch03BossQuestion(
    this.prompt, {
    required this.point,
    required this.options,
    required this.correctIndex,
    required this.explanation,
  });

  final String prompt;
  final Ch03BossPoint point;
  final List<String> options;
  final int correctIndex;

  /// 答错时给出的原理解释。
  final String explanation;

  bool judge(int chosenIndex) => chosenIndex == correctIndex;
}

/// 一次 Boss 挑战的记录。
class Ch03BossAttempt {
  Ch03BossAttempt(this.questions);

  final List<Ch03BossQuestion> questions;
  final List<bool> _results = [];

  int get answered => _results.length;

  int get damage => _results.where((r) => r).length;

  int get hp => math.max(0, ch03BossMaxHp - damage);

  bool get finished => answered >= questions.length;

  bool get passed => finished && damage >= ch03BossPassDamage;

  bool answer(int chosenIndex) {
    if (finished) {
      throw StateError('boss attempt already finished');
    }
    final correct = questions[answered].judge(chosenIndex);
    _results.add(correct);
    return correct;
  }

  /// 出现错误的知识点，错题多的在前，次数相同按节序。
  List<Ch03BossPoint> get weakPoints {
    final wrong = <Ch03BossPoint, int>{};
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
List<Ch03BossQuestion> ch03RemediationFor(
  List<Ch03BossPoint> weak,
  Map<Ch03BossPoint, Ch03BossQuestion> reserve,
) =>
    [for (final point in weak) reserve[point]!];
