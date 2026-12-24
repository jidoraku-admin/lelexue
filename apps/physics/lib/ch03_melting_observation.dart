// 第三章「熔化和凝固」观测关纯逻辑（原创）：先预测，再对照曲线；答案由曲线数据推出。
import 'dart:convert';

import 'package:lelexue_physics/data/option_shuffle.dart';

enum MeltTrend { rising, plateau, fallThenRise }

extension MeltTrendLabel on MeltTrend {
  /// 文案键（文字在 ch03-melting-observation.json 的 ui 中，PH-IN-24）。
  String get textKey => switch (this) {
    MeltTrend.rising => 'trendRising',
    MeltTrend.plateau => 'trendPlateau',
    MeltTrend.fallThenRise => 'trendFallThenRise',
  };
}

class MeltCurve {
  const MeltCurve({
    required this.substance,
    required this.kind,
    required this.points,
  });

  factory MeltCurve.fromJson(Map<String, dynamic> j) => MeltCurve(
    substance: j['substance'] as String,
    kind: j['kind'] as String,
    points: [
      for (final p in j['points'] as List)
        (p as List).map((e) => (e as num).toInt()).toList(),
    ],
  );

  final String substance;
  final String kind; // crystal | amorphous
  final List<List<int>> points; // [分钟, 温度]

  List<int> get temps => [for (final p in points) p[1]];

  /// 平台段：相邻点温度相等的连续段，返回 [起, 止] 分钟；无则 null。
  List<int>? get plateau {
    int? start;
    int? end;
    for (var i = 1; i < points.length; i++) {
      if (points[i][1] == points[i - 1][1]) {
        start ??= points[i - 1][0];
        end = points[i][0];
      } else if (start != null) {
        break;
      }
    }
    return start == null ? null : [start, end!];
  }

  /// 趋势由数据推出，不写死。
  MeltTrend get trend {
    if (plateau != null) return MeltTrend.plateau;
    final t = temps;
    for (var i = 1; i < t.length; i++) {
      if (t[i] < t[i - 1]) return MeltTrend.fallThenRise;
    }
    return MeltTrend.rising;
  }

  int? get meltingPoint => plateau == null ? null : temps[plateau![0]];
}

List<MeltCurve> parseMeltCurves(String source) => [
  for (final c
      in (jsonDecode(source) as Map<String, dynamic>)['curves'] as List)
    MeltCurve.fromJson(c as Map<String, dynamic>),
];

bool isMeltPredictionCorrect(MeltTrend prediction, MeltCurve curve) =>
    prediction == curve.trend;

/// 当前时间轴（分钟）对应的状态标签；无平台的非晶体不分固液共存。文字取自数据 ui 块。
String stateLabel(MeltCurve curve, int minute, Map<String, dynamic> ui) {
  String t(String k) => ui[k] as String;
  final p = curve.plateau;
  if (p == null) return t('stateSoftening');
  final cooling = curve.temps.first > curve.temps.last; // 凝固：先液后固
  if (minute < p[0]) return cooling ? t('stateLiquid') : t('stateSolid');
  if (minute <= p[1]) return t('stateMixed');
  return cooling ? t('stateSolid') : t('stateLiquid');
}

String meltConclusion(
  MeltTrend prediction,
  MeltCurve curve,
  Map<String, dynamic> ui,
) {
  String t(String k) => ui[k] as String;
  final p = curve.plateau;
  final fact = p == null
      ? t('factAmorphous')
      : t('factCrystal')
            .replaceAll('{from}', '${p[0]}')
            .replaceAll('{to}', '${p[1]}')
            .replaceAll('{point}', '${curve.meltingPoint}');
  return (isMeltPredictionCorrect(prediction, curve)
          ? t('conclusionRight')
          : t('conclusionWrong'))
      .replaceAll('{fact}', fact);
}

/// 熔点判读、晶体与非晶体判别两道选择小题（数据文件 questions）。
class MeltQuestion {
  const MeltQuestion({
    required this.id,
    required this.prompt,
    required this.options,
    required this.correctIndex,
    required this.curveIndex,
  });

  factory MeltQuestion.fromJson(Map<String, dynamic> j, [int slot = 0]) {
    // 选项排布（PH-IN-67）：按题 id 固定种子洗牌。
    final sh = shuffleOptions(
      j['id'] as String,
      List<String>.from(j['options'] as List),
      j['correctIndex'] as int,
      slot: slot, // PH-IN-69：按序号轮换答案位置，按文件校平
    );
    return MeltQuestion(
      id: j['id'] as String,
      prompt: j['prompt'] as String,
      options: sh.options,
      correctIndex: sh.answer,
      curveIndex: j['curveIndex'] as int,
    );
  }

  final String id;
  final String prompt;
  final List<String> options;
  final int correctIndex;
  final int curveIndex; // 依据的曲线下标，用于与数据核对

  bool judge(int index) => index == correctIndex;
}

List<MeltQuestion> parseMeltQuestions(String source) => [
  for (final (i, q)
      in ((jsonDecode(source) as Map<String, dynamic>)['questions'] as List)
          .indexed)
    MeltQuestion.fromJson(q as Map<String, dynamic>, i),
];

/// 5 题应用正确率 ≥80%（设计 2.4）得 2★。
int meltStars(int correct, int total) =>
    total >= 5 && correct / total >= 0.8 ? 2 : (correct > 0 ? 1 : 0);
