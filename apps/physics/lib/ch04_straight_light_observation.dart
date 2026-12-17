// 第四章「光的直线传播」观测关纯逻辑（原创）：先预测光斑是否出现，再调中间挡板孔位对照；结果由孔位数据推出。
import 'dart:convert';

/// 孔位档位数（0–4，共 5 档）。
const int holeLevels = 5;

enum SpotPrediction { appears, none }

extension SpotPredictionLabel on SpotPrediction {
  /// 选项文案来自关卡数据 ui 块（PH-IN-24）。
  String label(Map<String, dynamic> ui) => switch (this) {
    SpotPrediction.appears => ui['predictAppears'] as String,
    SpotPrediction.none => ui['predictNone'] as String,
  };
}

class LightScenario {
  const LightScenario({required this.name, required this.holes});

  factory LightScenario.fromJson(Map<String, dynamic> j) => LightScenario(
    name: j['name'] as String,
    holes: [for (final h in j['holes'] as List) (h as num).toInt()],
  );

  final String name;
  final List<int> holes; // 三块挡板各自的孔位档位

  /// 孔位共线（档位全相同）时光才能穿过，光斑出现。
  static bool passes(List<int> holes) => holes.every((h) => h == holes.first);

  bool get spotAppears => passes(holes);

  /// 把中间挡板（第 2 块）的孔移到 [level] 档后的结果。
  bool spotAppearsWithMiddleAt(int level) {
    if (level < 0 || level >= holeLevels) {
      throw RangeError.range(level, 0, holeLevels - 1, 'level');
    }
    return passes([holes[0], level, holes[2]]);
  }
}

List<LightScenario> parseLightScenarios(String source) => [
  for (final s
      in (jsonDecode(source) as Map<String, dynamic>)['scenarios'] as List)
    LightScenario.fromJson(s as Map<String, dynamic>),
];

bool isSpotPredictionCorrect(SpotPrediction p, LightScenario s) =>
    (p == SpotPrediction.appears) == s.spotAppears;

/// 至少调节过 2 个不同档位后才可对照。
bool canCompare(Set<int> triedLevels) => triedLevels.length >= 2;

String lightConclusion(
  SpotPrediction p,
  LightScenario s,
  Map<String, dynamic> ui,
) {
  final fact = (s.spotAppears ? ui['factAppears'] : ui['factNone']) as String;
  final head =
      (isSpotPredictionCorrect(p, s)
              ? ui['conclusionRight']
              : ui['conclusionWrong'])
          as String;
  return head.replaceAll('{fact}', fact);
}

/// 5 题正确率 ≥80% 得本关 1★（设计：观测关 1★）。
int lightStars(int correct, int total) =>
    total >= 5 && correct / total >= 0.8 ? 1 : 0;
