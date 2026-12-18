// 第一章第 4 节「平均速度」观测关的纯逻辑（PH-111-a，原创，不入库教材原文）。
//
// 玩法：先预测（学科内「预测」玩法，不占框架，见 physics.md 第 6.4.1 节），再调节斜面档位，
// 对照小车通过固定路程所用时间与算得的平均速度，最后判定预测是否正确。
// 教材依据：人教版八年级上册第一章第 4 节（平均速度 v = s / t）。
//
// 题目数据由 PH-111-c 以 JSON 提供；本文件只定义数据模型、解析校验与判定，不含任何题目常量。
// 正确答案不写死，而是由数据中各档位的平均速度推出，避免答案与数据不一致。

import 'dart:convert';

/// 学生对「调节条件后平均速度如何变化」的预测。
enum SpeedTrend { faster, slower, same }

extension SpeedTrendLabel on SpeedTrend {
  /// 文案来自数据 ui 块（trendFaster / trendSlower / trendSame，PH-IN-24）。
  String label(Map<String, dynamic> ui) => switch (this) {
    SpeedTrend.faster => ui['trendFaster'] as String,
    SpeedTrend.slower => ui['trendSlower'] as String,
    SpeedTrend.same => ui['trendSame'] as String,
  };
}

/// 平均速度的比较容差（m/s）。小于该值的差异视为「不变」。
const double kSpeedEpsilon = 1e-9;

/// 数据格式错误。
class ObservationFormatException implements Exception {
  const ObservationFormatException(this.message);
  final String message;
  @override
  String toString() => 'ObservationFormatException: $message';
}

/// 某一档位下的一次观测：小车通过 [distanceM] 米用时 [timeS] 秒。
class ObservationTrial {
  const ObservationTrial({
    required this.level,
    required this.distanceM,
    required this.timeS,
  });

  final int level;
  final double distanceM;
  final double timeS;

  /// 平均速度 v = s / t（m/s）。
  double get speedMps => distanceM / timeS;
}

/// 一道观测题：条件档位由低到高排列，至少两档。
class ObservationScenario {
  ObservationScenario({
    required this.id,
    required this.prompt,
    required this.conditionLabel,
    required List<ObservationTrial> trials,
  }) : trials = List.unmodifiable(trials) {
    if (id.isEmpty) {
      throw const ObservationFormatException('id 不能为空');
    }
    if (prompt.isEmpty || conditionLabel.isEmpty) {
      throw ObservationFormatException('$id：prompt 与 conditionLabel 不能为空');
    }
    if (this.trials.length < 2) {
      throw ObservationFormatException('$id：至少需要两个档位');
    }
    for (var i = 0; i < this.trials.length; i++) {
      final t = this.trials[i];
      if (!(t.distanceM > 0) || !(t.timeS > 0)) {
        throw ObservationFormatException('$id：路程与时间必须大于 0');
      }
      if (i > 0 && t.level <= this.trials[i - 1].level) {
        throw ObservationFormatException('$id：档位必须严格递增');
      }
    }
    // 要求数据对「升高档位」单调：一路变大、一路变小或一路相等，否则预测无唯一答案。
    final trend = _trendBetween(this.trials.first, this.trials.last);
    for (var i = 1; i < this.trials.length; i++) {
      if (_trendBetween(this.trials[i - 1], this.trials[i]) != trend) {
        throw ObservationFormatException('$id：平均速度随档位不单调，无法判定预测');
      }
    }
  }

  final String id;
  final String prompt;

  /// 被调节条件的名称，如「斜面坡度」。
  final String conditionLabel;
  final List<ObservationTrial> trials;

  /// 档位升高时平均速度的变化，由数据推出。
  SpeedTrend get correctTrend => _trendBetween(trials.first, trials.last);

  bool isPredictionCorrect(SpeedTrend prediction) => prediction == correctTrend;

  ObservationTrial trialAt(int index) => trials[index];

  /// 对照结论文字，数值取自数据。
  /// 模板来自数据 ui 块（conclusionFacts / conclusionRight / conclusionWrong）。
  String conclusion(SpeedTrend prediction, Map<String, dynamic> ui) {
    final lo = trials.first;
    final hi = trials.last;
    String t(String k) => ui[k] as String;
    final facts = t('conclusionFacts')
        .replaceAll('{condition}', conditionLabel)
        .replaceAll('{lo}', '${lo.level}')
        .replaceAll('{hi}', '${hi.level}')
        .replaceAll('{loSpeed}', _fmt(lo.speedMps))
        .replaceAll('{hiSpeed}', _fmt(hi.speedMps))
        .replaceAll('{trend}', correctTrend.label(ui));
    return (isPredictionCorrect(prediction)
            ? t('conclusionRight')
            : t('conclusionWrong'))
        .replaceAll('{facts}', facts);
  }

  factory ObservationScenario.fromJson(Map<String, dynamic> json) {
    final rawTrials = json['trials'];
    if (rawTrials is! List) {
      throw const ObservationFormatException('缺少 trials 列表');
    }
    return ObservationScenario(
      id: _string(json, 'id'),
      prompt: _string(json, 'prompt'),
      conditionLabel: _string(json, 'conditionLabel'),
      trials: [
        for (final t in rawTrials)
          if (t is Map<String, dynamic>)
            ObservationTrial(
              level: _int(t, 'level'),
              distanceM: _num(t, 'distanceM'),
              timeS: _num(t, 'timeS'),
            )
          else
            throw const ObservationFormatException('trials 元素必须是对象'),
      ],
    );
  }

  factory ObservationScenario.parse(String source) {
    final decoded = jsonDecode(source);
    if (decoded is! Map<String, dynamic>) {
      throw const ObservationFormatException('根节点必须是对象');
    }
    return ObservationScenario.fromJson(decoded);
  }
}

/// 解析观测关数据文件（`assets/data/ch01_observation.json`）：根节点含 `scenarios` 列表。
List<ObservationScenario> parseObservationScenarios(String source) {
  final decoded = jsonDecode(source);
  if (decoded is! Map<String, dynamic>) {
    throw const ObservationFormatException('根节点必须是对象');
  }
  final raw = decoded['scenarios'];
  if (raw is! List || raw.isEmpty) {
    throw const ObservationFormatException('缺少 scenarios 列表');
  }
  final scenarios = [
    for (final e in raw)
      if (e is Map<String, dynamic>)
        ObservationScenario.fromJson(e)
      else
        throw const ObservationFormatException('scenarios 元素必须是对象'),
  ];
  final ids = scenarios.map((s) => s.id).toSet();
  if (ids.length != scenarios.length) {
    throw const ObservationFormatException('scenario id 重复');
  }
  return scenarios;
}

/// 解析观测关页面固定文案（根节点的 `ui` 块，PH-IN-24）。
Map<String, dynamic> parseObservationUi(String source) {
  final decoded = jsonDecode(source);
  if (decoded is! Map<String, dynamic> ||
      decoded['ui'] is! Map<String, dynamic>) {
    throw const ObservationFormatException('缺少 ui 块');
  }
  return decoded['ui'] as Map<String, dynamic>;
}

SpeedTrend _trendBetween(ObservationTrial a, ObservationTrial b) {
  final d = b.speedMps - a.speedMps;
  if (d.abs() <= kSpeedEpsilon) return SpeedTrend.same;
  return d > 0 ? SpeedTrend.faster : SpeedTrend.slower;
}

String _fmt(double v) => v.toStringAsFixed(2);

String _string(Map<String, dynamic> m, String key) {
  final v = m[key];
  if (v is! String) throw ObservationFormatException('$key 必须是字符串');
  return v;
}

int _int(Map<String, dynamic> m, String key) {
  final v = m[key];
  if (v is! int) throw ObservationFormatException('$key 必须是整数');
  return v;
}

double _num(Map<String, dynamic> m, String key) {
  final v = m[key];
  if (v is! num) throw ObservationFormatException('$key 必须是数字');
  return v.toDouble();
}
