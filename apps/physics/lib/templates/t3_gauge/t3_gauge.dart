// T3 量具读数台：纯逻辑（无界面依赖）。第一版只做刻度尺（kind: ruler）。
// 分度值与估读规则为教材通用知识，题目数值原创。
import '../../core/readings.dart';

class GaugeSpec {
  const GaugeSpec({
    required this.kind,
    required this.min,
    required this.max,
    required this.division,
    required this.unit,
  });

  final String kind;
  final double min;
  final double max;
  final double division;
  final String unit;

  /// 估读位一格 = 分度值 / 10。
  double get estimateStep => division / 10;
}

/// 物体位置 → 真实读数：夹到量程内，并按估读位量化。
double gaugeReading(GaugeSpec g, double objPos) {
  final clamped = objPos.clamp(g.min, g.max).toDouble();
  final step = g.estimateStep;
  return ((clamped - g.min) / step).round() * step + g.min;
}

/// 判定读数是否正确。容差 = 分度值的 1/5（分度值 0.1 cm 时恰为 0.02 cm）。
/// 刻度尺且分度值 0.1 cm 时直接复用旧 P1 的 [isCorrectRulerLength]，保证口径一致。
bool gaugeCorrect(GaugeSpec g, double answer, double truth) {
  if (g.kind == 'ruler' && (g.division - rulerDivisionCm).abs() < 1e-9) {
    return isCorrectRulerLength(answer, truth);
  }
  return (answer - truth).abs() <= g.division * 0.2 + 1e-9;
}

/// 起点不在零刻线时：末读数 − 起读数。
double reduceByOffset(double endReading, double startReading) =>
    endReading - startReading;

/// 由「刻线读数 + 估读格数（0–9）」组合读数。
double composeReading(GaugeSpec g, double base, int estimate) =>
    base + estimate.clamp(0, 9) * g.estimateStep;

GaugeSpec parseGaugeSpec(Map<String, dynamic> j) {
  final kind = j['kind'];
  final min = j['min'];
  final max = j['max'];
  final division = j['division'];
  final unit = j['unit'];
  if (kind is! String || unit is! String) {
    throw const FormatException('gauge：缺少 kind 或 unit');
  }
  if (min is! num || max is! num || division is! num) {
    throw const FormatException('gauge：min/max/division 须为数');
  }
  if (division <= 0) throw const FormatException('gauge：division 须大于 0');
  if (min >= max) throw const FormatException('gauge：min 须小于 max');
  return GaugeSpec(
    kind: kind,
    min: min.toDouble(),
    max: max.toDouble(),
    division: division.toDouble(),
    unit: unit,
  );
}
