// 第三章「熔化和凝固」观测关纯逻辑（原创）：先预测，再对照曲线；答案由曲线数据推出。
import 'dart:convert';

enum MeltTrend { rising, plateau, fallThenRise }

extension MeltTrendLabel on MeltTrend {
  String get label => switch (this) {
    MeltTrend.rising => '一直升高',
    MeltTrend.plateau => '中间有一段不变',
    MeltTrend.fallThenRise => '先升后降',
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

/// 当前时间轴（分钟）对应的状态标签；无平台的非晶体不分固液共存。
String stateLabel(MeltCurve curve, int minute) {
  final p = curve.plateau;
  if (p == null) return '逐渐变软';
  if (minute < p[0]) return '固';
  if (minute <= p[1]) return '固液共存';
  return '液';
}

String meltConclusion(MeltTrend prediction, MeltCurve curve) {
  final p = curve.plateau;
  final fact = p == null
      ? '温度一直变化，没有固定熔点（非晶体）。'
      : '第 ${p[0]}–${p[1]} 分钟温度不变，为 ${curve.meltingPoint} ℃（固定熔点，晶体）。';
  return isMeltPredictionCorrect(prediction, curve)
      ? '预测正确。$fact'
      : '预测与曲线不一致。$fact 想一想：吸收的热量用在了哪里？';
}
