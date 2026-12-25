// 第二章章 Boss 与补救的判定逻辑（纯 Dart，无界面依赖）。
//
// 参数依据：docs/product/physics-ch2-new-gameplay-design.md 第 4 节（PH-204）。
// 8 题正式题、生命值 8、通过门槛 6 点伤害（正确率 ≥ 75%）；不设时限与连击加成。
// 题目为原创，见 assets/data/ch02-boss.json。
import 'dart:math' as math;

import 'core/lessons.dart';

/// 知识点（对应第二章第 1–4 节）。
enum Ch02BossPoint { s1, s2, s3, s4 }

extension Ch02BossPointTitle on Ch02BossPoint {
  /// 课名来自目录（core/catalog.dart），代码不写死课名。
  String get title => lessonTitle(2, index + 1);
}

/// Boss 生命值：每答对一题造成 1 点伤害。
const int ch02BossMaxHp = 8;

/// 通过门槛：累计造成不少于 6 点伤害（正确率 ≥ 75%）。
const int ch02BossPassDamage = 6;

class Ch02BossQuestion {
  const Ch02BossQuestion(
    this.prompt, {
    required this.point,
    required this.options,
    required this.correctIndex,
    required this.explanation,
  });

  final String prompt;
  final Ch02BossPoint point;
  final List<String> options;
  final int correctIndex;

  /// 答错时给出的原理解释。
  final String explanation;

  bool judge(int chosenIndex) => chosenIndex == correctIndex;
}

/// 一次 Boss 挑战的记录。
class Ch02BossAttempt {
  Ch02BossAttempt(this.questions);

  final List<Ch02BossQuestion> questions;
  final List<bool> _results = [];

  /// 每题作答是否答对（统一结算页用）。
  List<bool> get results => List.unmodifiable(_results);

  int get answered => _results.length;

  int get damage => _results.where((r) => r).length;

  int get hp => math.max(0, ch02BossMaxHp - damage);

  bool get finished => answered >= questions.length;

  bool get passed => finished && damage >= ch02BossPassDamage;

  bool answer(int chosenIndex) {
    if (finished) {
      throw StateError('boss attempt already finished');
    }
    final correct = questions[answered].judge(chosenIndex);
    _results.add(correct);
    return correct;
  }

  /// 出现错误的知识点，错题多的在前，次数相同按节序。
  List<Ch02BossPoint> get weakPoints {
    final wrong = <Ch02BossPoint, int>{};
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
List<Ch02BossQuestion> ch02RemediationFor(
  List<Ch02BossPoint> weak,
  Map<Ch02BossPoint, Ch02BossQuestion> reserve,
) =>
    [for (final point in weak) reserve[point]!];

/// 题干引用「波形图」时配的示意图：每条曲线给出名称、振动次数与振幅比例。
class Ch02WaveTrace {
  const Ch02WaveTrace(this.label, {required this.cycles, required this.amp});

  final String label;
  final int cycles;
  final double amp;
}

/// 按题干得到示意波形；题干没有引用波形图时返回 null。
/// 约定：「甲的波形比乙更密」→ 甲 6 次、乙 3 次，振幅相同；
/// 「丙与丁疏密相同，丙的波峰更高」→ 次数相同，丙振幅大。
List<Ch02WaveTrace>? ch02WaveFigureFor(String prompt) {
  if (!prompt.contains('波形图')) return null;
  final names = RegExp('[甲乙丙丁]')
      .allMatches(prompt)
      .map((m) => m.group(0)!)
      .toSet()
      .toList();
  if (names.length < 2) return null;
  final a = names[0];
  final b = names[1];
  if (prompt.contains('更密')) {
    return [
      Ch02WaveTrace(a, cycles: 6, amp: 0.8),
      Ch02WaveTrace(b, cycles: 3, amp: 0.8),
    ];
  }
  if (prompt.contains('更高')) {
    return [
      Ch02WaveTrace(a, cycles: 4, amp: 1.0),
      Ch02WaveTrace(b, cycles: 4, amp: 0.45),
    ];
  }
  return null;
}
