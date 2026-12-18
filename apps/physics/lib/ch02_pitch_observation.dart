// 第二章第 2 节「声音的特性」观测关的纯逻辑（PH-202，原创，不入库教材原文）。
//
// 玩法：先预测（学科内「预测」玩法），再调节档位，对照示意波形，最后判定预测是否正确。
// 教材依据：人教版八年级上册第二章第 2 节（频率决定音调）。情境与文字均为原创表述。
// 题目数据在 assets/data/ch02-pitch-observation.json；正确答案不写死，由各档位振动次数推出。

import 'dart:convert';
import 'dart:math' as math;

/// 学生对「调节条件后音调如何变化」的预测。
enum PitchPrediction { higher, lower, same }

extension PitchPredictionLabel on PitchPrediction {
  /// 文案键（文字在 ch02-pitch-observation.json 的 ui 中，PH-IN-24）。
  String get textKey => switch (this) {
    PitchPrediction.higher => 'predHigher',
    PitchPrediction.lower => 'predLower',
    PitchPrediction.same => 'predSame',
  };
}

/// 数据格式错误。
class PitchObservationFormatException implements Exception {
  const PitchObservationFormatException(this.message);
  final String message;
  @override
  String toString() => 'PitchObservationFormatException: $message';
}

/// 某一档位下的一次观测：同一时间窗内振动 [cycles] 次（示意值，不对应真实单位）。
class PitchTrial {
  const PitchTrial({required this.level, required this.cycles});
  final int level;
  final int cycles;
}

/// 一道观测题：档位由低到高排列，至少两档。
class PitchScenario {
  PitchScenario({
    required this.id,
    required this.prompt,
    required this.conditionLabel,
    required this.followUp,
    required List<PitchTrial> trials,
  }) : trials = List.unmodifiable(trials) {
    if (id.isEmpty || prompt.isEmpty || conditionLabel.isEmpty) {
      throw PitchObservationFormatException(
        '$id：id、prompt、conditionLabel 不能为空',
      );
    }
    if (followUp.isEmpty) {
      throw PitchObservationFormatException('$id：followUp 不能为空');
    }
    if (this.trials.length < 2) {
      throw PitchObservationFormatException('$id：至少需要两个档位');
    }
    for (var i = 0; i < this.trials.length; i++) {
      if (this.trials[i].cycles < 1) {
        throw PitchObservationFormatException('$id：振动次数至少为 1');
      }
      if (i > 0 && this.trials[i].level <= this.trials[i - 1].level) {
        throw PitchObservationFormatException('$id：档位必须严格递增');
      }
    }
    final trend = _trend(this.trials.first, this.trials.last);
    for (var i = 1; i < this.trials.length; i++) {
      if (_trend(this.trials[i - 1], this.trials[i]) != trend) {
        throw PitchObservationFormatException('$id：振动次数随档位不单调，无法判定预测');
      }
    }
  }

  final String id;
  final String prompt;
  final String conditionLabel;

  /// 答错时的原理追问（不直接给答案）。
  final String followUp;
  final List<PitchTrial> trials;

  int get minLevel => trials.first.level;
  int get maxLevel => trials.last.level;

  /// 音调随档位升高的变化：振动越多音调越高，由数据推出。
  PitchPrediction get correctPrediction => _trend(trials.first, trials.last);

  bool isPredictionCorrect(PitchPrediction p) => p == correctPrediction;

  /// 档位对应的示意振动次数。
  int cyclesForLevel(int level) {
    for (final t in trials) {
      if (t.level == level) return t.cycles;
    }
    throw RangeError.range(level, minLevel, maxLevel, 'level');
  }

  /// 结论文案模板来自数据 ui 块（键 conclusionRight / conclusionWrong / conclusionFacts 与 pred*）。
  String conclusion(PitchPrediction p, Map<String, dynamic> ui) {
    final lo = trials.first;
    final hi = trials.last;
    String t(String k) => ui[k] as String;
    final facts = t('conclusionFacts')
        .replaceAll('{condition}', conditionLabel)
        .replaceAll('{lo}', '${lo.level}')
        .replaceAll('{hi}', '${hi.level}')
        .replaceAll('{loCycles}', '${lo.cycles}')
        .replaceAll('{hiCycles}', '${hi.cycles}')
        .replaceAll('{trend}', t(correctPrediction.textKey));
    return (isPredictionCorrect(p)
            ? t('conclusionRight')
            : t('conclusionWrong'))
        .replaceAll('{facts}', facts);
  }

  factory PitchScenario.fromJson(Map<String, dynamic> json) {
    final raw = json['trials'];
    if (raw is! List) {
      throw const PitchObservationFormatException('缺少 trials 列表');
    }
    return PitchScenario(
      id: _string(json, 'id'),
      prompt: _string(json, 'prompt'),
      conditionLabel: _string(json, 'conditionLabel'),
      followUp: _string(json, 'followUp'),
      trials: [
        for (final t in raw)
          if (t is Map<String, dynamic>)
            PitchTrial(level: _int(t, 'level'), cycles: _int(t, 'cycles'))
          else
            throw const PitchObservationFormatException('trials 元素必须是对象'),
      ],
    );
  }
}

/// 解析观测关数据文件：根节点含 `scenarios` 列表。
List<PitchScenario> parsePitchScenarios(String source) {
  final decoded = jsonDecode(source);
  if (decoded is! Map<String, dynamic>) {
    throw const PitchObservationFormatException('根节点必须是对象');
  }
  final raw = decoded['scenarios'];
  if (raw is! List || raw.isEmpty) {
    throw const PitchObservationFormatException('缺少 scenarios 列表');
  }
  final list = [
    for (final e in raw)
      if (e is Map<String, dynamic>)
        PitchScenario.fromJson(e)
      else
        throw const PitchObservationFormatException('scenarios 元素必须是对象'),
  ];
  if (list.map((s) => s.id).toSet().length != list.length) {
    throw const PitchObservationFormatException('scenario id 重复');
  }
  return list;
}

/// 一段示意波形的采样点，取值在 [-1, 1]。档位越高（振动次数越多）波形越密。
List<double> wavePoints({required int cycles, int samples = 120}) {
  if (cycles < 1) {
    throw ArgumentError.value(cycles, 'cycles', '振动次数至少为 1');
  }
  if (samples < 2) {
    throw ArgumentError.value(samples, 'samples', '采样点至少为 2');
  }
  return List<double>.generate(
    samples,
    (i) => math.sin(2 * math.pi * cycles * i / samples),
  );
}

PitchPrediction _trend(PitchTrial a, PitchTrial b) {
  if (b.cycles == a.cycles) return PitchPrediction.same;
  return b.cycles > a.cycles ? PitchPrediction.higher : PitchPrediction.lower;
}

String _string(Map<String, dynamic> m, String key) {
  final v = m[key];
  if (v is! String) throw PitchObservationFormatException('$key 必须是字符串');
  return v;
}

int _int(Map<String, dynamic> m, String key) {
  final v = m[key];
  if (v is! int) throw PitchObservationFormatException('$key 必须是整数');
  return v;
}
