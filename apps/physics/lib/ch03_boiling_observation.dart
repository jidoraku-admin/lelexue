// 第三章第 3 节「汽化和液化」观测关的纯逻辑（PH-304，原创）。
//
// 玩法：先预测水沸腾时的温度变化，再逐分钟对照曲线。答案由数据 points 推出，不写死。
// 仅界面模拟，不给出真实加热操作（未成年人保护）。

import 'dart:convert';

import 'package:lelexue_physics/data/option_shuffle.dart';

/// 页面文案键（PH-IN-24：文案在数据文件 texts 中，缺键解析即报错）。
const boilingTextKeys = [
  'title',
  'predictRising',
  'predictConstant',
  'predictFalling',
  'yourPrediction',
  'predictionNoted',
  'feedbackRight',
  'feedbackWrong',
  'minuteLine',
  'plateauNote',
  'forward',
  'compare',
  'quizIntro',
  'boilPointPrompt',
  'answerRight',
  'answerWrong',
  'conclusionRight',
  'conclusionWrong',
];

/// 对「沸腾时温度」的预测。
enum BoilingPrediction { rising, constant, falling }

/// 一道选择小题（来自数据文件）。
class BoilingQuestion {
  const BoilingQuestion({
    required this.id,
    required this.prompt,
    required this.options,
    required this.correctIndex,
  });

  final String id;
  final String prompt;
  final List<String> options;
  final int correctIndex;

  bool judge(int index) => index == correctIndex;
}

/// 曲线上的一个点：分钟与温度（℃）。
typedef BoilingPoint = ({int minute, double temp});

class BoilingObservation {
  BoilingObservation({
    required this.prompt,
    required this.points,
    required this.bubbleBefore,
    required this.bubbleBoiling,
    required this.pressureHint,
    required this.questions,
    required this.texts,
  }) {
    if (points.length < 3) {
      throw const FormatException('曲线至少需要 3 个点');
    }
  }

  factory BoilingObservation.parse(String source) {
    final m = jsonDecode(source) as Map<String, dynamic>;
    final bubble = m['bubbleStage'] as Map<String, dynamic>;
    final texts = {
      for (final e in (m['texts'] as Map<String, dynamic>).entries)
        e.key: e.value as String,
    };
    for (final k in boilingTextKeys) {
      if (!texts.containsKey(k)) throw FormatException('texts 缺少 $k');
    }
    return BoilingObservation(
      texts: texts,
      prompt: m['prompt'] as String,
      points: [
        for (final p in m['points'] as List<dynamic>)
          (
            minute: (p as List<dynamic>)[0] as int,
            temp: (p[1] as num).toDouble(),
          ),
      ],
      bubbleBefore: bubble['before'] as String,
      bubbleBoiling: bubble['boiling'] as String,
      pressureHint: m['pressureHint'] as String,
      questions: [
        for (final (i, q) in (m['questions'] as List<dynamic>).indexed)
          _shuffledBoiling(q as Map<String, dynamic>, i),
      ],
    );
  }

  final String prompt;
  final List<BoilingPoint> points;
  final String bubbleBefore;
  final String bubbleBoiling;
  final String pressureHint;
  final List<BoilingQuestion> questions;

  /// 页面文案（键见 [boilingTextKeys]；占位符写成花括号包名字）。
  final Map<String, String> texts;

  /// 取文案并代入占位符。
  String text(String key, [Map<String, Object> args = const {}]) {
    var t = texts[key]!;
    args.forEach((k, v) => t = t.replaceAll('{$k}', '$v'));
    return t;
  }

  /// 预测选项的文案。
  String predictionLabel(BoilingPrediction p) => switch (p) {
    BoilingPrediction.rising => text('predictRising'),
    BoilingPrediction.constant => text('predictConstant'),
    BoilingPrediction.falling => text('predictFalling'),
  };

  /// 末段平台起点下标（温度与最后一点相等的连续段）；无平台返回 null。
  int? get plateauStart {
    final last = points.last.temp;
    var i = points.length - 1;
    while (i > 0 && points[i - 1].temp == last) {
      i--;
    }
    return i == points.length - 1 ? null : i;
  }

  /// 沸腾时温度趋势：由数据推出（有平台为保持不变，否则看末段升降）。
  BoilingPrediction get trend {
    if (plateauStart != null) return BoilingPrediction.constant;
    final d = points.last.temp - points[points.length - 2].temp;
    return d > 0 ? BoilingPrediction.rising : BoilingPrediction.falling;
  }

  /// 沸点：平台温度；无平台为 null。
  double? get boilingPoint => plateauStart == null ? null : points.last.temp;

  bool isPredictionCorrect(BoilingPrediction p) => p == trend;

  /// 沸点判读题：选项与正确项下标，正确项由数据推出。
  ({List<String> options, int correctIndex}) boilingPointQuestion() {
    final bp = boilingPoint;
    if (bp == null) throw StateError('曲线没有平台，无法出沸点题');
    final values = <double>[bp, bp - 8, bp - 16, bp + 8];
    return (
      options: [for (final v in values) '${v.round()} ℃'],
      correctIndex: 0,
    );
  }

  /// 已画出的点（第 0 分钟到第 [revealed] 分钟）。
  List<BoilingPoint> revealedPoints(int revealed) {
    if (revealed < 0 || revealed >= points.length) {
      throw RangeError.range(revealed, 0, points.length - 1, 'revealed');
    }
    return points.sublist(0, revealed + 1);
  }

  /// 该分钟是否已沸腾（进入平台）。
  bool isBoilingAt(int minute) {
    final s = plateauStart;
    return s != null && minute >= s;
  }

  String conclusion(BoilingPrediction p) => isPredictionCorrect(p)
      ? text('conclusionRight')
      : text('conclusionWrong');
}

/// 选项排布（PH-IN-67）：按题 id 固定种子洗牌，答案下标随之重映射。
BoilingQuestion _shuffledBoiling(Map<String, dynamic> q, int slot) {
  final sh = shuffleOptions(
    q['id'] as String,
    List<String>.from(q['options'] as List<dynamic>),
    q['correctIndex'] as int,
    slot: slot, // PH-IN-69：按序号轮换答案位置，按文件校平
  );
  return BoilingQuestion(
    id: q['id'] as String,
    prompt: q['prompt'] as String,
    options: sh.options,
    correctIndex: sh.answer,
  );
}
