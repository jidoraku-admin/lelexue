// 第五章章 Boss 与补救的判定逻辑（纯 Dart，无界面依赖）。
//
// 参数依据：docs/product/physics-ch5-new-gameplay-design.md 第 3.1 节（PH-504）。
// 9 题正式题、生命值 9、通过门槛 7 点伤害（正确率 ≥ 75%）；不设时限与连击加成。
// 题目为原创，见 assets/data/ch05-boss.json。
import 'dart:math' as math;

/// 知识点（对应第五章第 1–4 节）。
enum Ch05BossPoint { s1, s2, s3, s4 }

extension Ch05BossPointTitle on Ch05BossPoint {
  String get title => switch (this) {
        Ch05BossPoint.s1 => '第 1 节 透镜',
        Ch05BossPoint.s2 => '第 2 节 生活中的透镜',
        Ch05BossPoint.s3 => '第 3 节 凸透镜成像的规律',
        Ch05BossPoint.s4 => '第 4 节 眼睛和眼镜',
      };
}

/// Boss 生命值：每答对一题造成 1 点伤害。
const int ch05BossMaxHp = 9;

/// 通过门槛：累计造成不少于 7 点伤害（正确率 ≥ 75%）。
const int ch05BossPassDamage = 7;

class Ch05BossQuestion {
  const Ch05BossQuestion(
    this.prompt, {
    required this.point,
    required this.options,
    required this.correctIndex,
    required this.explanation,
  });

  final String prompt;
  final Ch05BossPoint point;
  final List<String> options;
  final int correctIndex;

  /// 答错时给出的原理解释。
  final String explanation;

  bool judge(int chosenIndex) => chosenIndex == correctIndex;
}

/// 一次 Boss 挑战的记录。
class Ch05BossAttempt {
  Ch05BossAttempt(this.questions);

  final List<Ch05BossQuestion> questions;
  final List<bool> _results = [];

  int get answered => _results.length;

  int get damage => _results.where((r) => r).length;

  int get hp => math.max(0, ch05BossMaxHp - damage);

  bool get finished => answered >= questions.length;

  bool get passed => finished && damage >= ch05BossPassDamage;

  bool answer(int chosenIndex) {
    if (finished) {
      throw StateError('boss attempt already finished');
    }
    final correct = questions[answered].judge(chosenIndex);
    _results.add(correct);
    return correct;
  }

  /// 出现错误的知识点，错题多的在前，次数相同按节序。
  List<Ch05BossPoint> get weakPoints {
    final wrong = <Ch05BossPoint, int>{};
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
List<Ch05BossQuestion> ch05RemediationFor(
  List<Ch05BossPoint> weak,
  Map<Ch05BossPoint, Ch05BossQuestion> reserve,
) =>
    [for (final point in weak) reserve[point]!];
