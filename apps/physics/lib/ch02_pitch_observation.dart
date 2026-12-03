// 第二章第 2 节「声音的特性」观测关的纯逻辑（原创，不入库教材原文）。
//
// 玩法：先预测（学科内「预测」玩法），再调节频率档位，对照模拟波形，最后判定预测是否正确。
// 教材依据：人教版八年级上册第二章第 2 节（频率决定音调）。情境与文字均为原创表述。

import 'dart:math' as math;

/// 学生对「频率升高时音调如何变化」的预测。
enum PitchPrediction { higher, lower, same }

/// 频率档位范围（模拟器的示意档位，不对应真实单位）。
const int kPitchLevelMin = 1;
const int kPitchLevelMax = 5;

/// 正确的预测：频率越高，音调越高。
const PitchPrediction kCorrectPitchPrediction = PitchPrediction.higher;

extension PitchPredictionLabel on PitchPrediction {
  String get label => switch (this) {
    PitchPrediction.higher => '变高',
    PitchPrediction.lower => '变低',
    PitchPrediction.same => '不变',
  };
}

/// 档位对应的示意振动次数：档位越高，同一时间内振动越多。
int cyclesForLevel(int level) {
  if (level < kPitchLevelMin || level > kPitchLevelMax) {
    throw RangeError.range(level, kPitchLevelMin, kPitchLevelMax, 'level');
  }
  return level;
}

/// 一段示意波形的采样点，取值在 [-1, 1]。
///
/// 采样覆盖固定的时间窗口，振动次数为 [cycles]，因此档位越高波形越密。
List<double> wavePoints({required int cycles, int samples = 120}) {
  if (cycles < 1) {
    throw ArgumentError.value(cycles, 'cycles', '振动次数至少为 1');
  }
  if (samples < 2) {
    throw ArgumentError.value(samples, 'samples', '采样点至少为 2');
  }
  return List<double>.generate(samples, (i) {
    return math.sin(2 * math.pi * cycles * i / samples);
  });
}

/// 预测是否与规律一致。
bool isPredictionCorrect(PitchPrediction prediction) =>
    prediction == kCorrectPitchPrediction;

/// 对照结论文字，供结算区显示。
String observationConclusion(PitchPrediction prediction) =>
    isPredictionCorrect(prediction)
    ? '预测正确。频率越高，相同时间内振动越多，音调越高。'
    : '预测与观测不一致。观察波形：档位越高，振动越多，音调越高。';
