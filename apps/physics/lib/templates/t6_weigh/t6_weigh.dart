// T6 称量与鉴宝：纯逻辑（无界面依赖）。PH-IN-39 R12，依 round2/briefs/r12-weigh-appraise.md。
// 数值取教材通用范围，原创。
import 'dart:math' as math;

/// 右盘质量 = 砝码之和 + 游码读数（g）。
double balanceMass(List<double> weightsG, double riderG) =>
    weightsG.fold<double>(0, (a, b) => a + b) + riderG;

/// 横梁倾角（度）。正：右盘重（右端下沉）；负：左盘重；平衡为 0。
double beamTilt(double leftG, double rightG, {double maxDeg = 12}) =>
    ((rightG - leftG) / 5).clamp(-1.0, 1.0) * maxDeg;

bool balanced(double leftG, double rightG, {double tolG = 0.2}) =>
    (leftG - rightG).abs() <= tolG + 1e-9;

/// 量筒水面差值法体积（cm³，1 mL = 1 cm³）。
double cylinderRise(double v0Ml, double v1Ml) => v1Ml - v0Ml;

/// 密度 g/cm³；体积不大于 0 抛 [ArgumentError]。
double density(double massG, double volCm3) {
  if (volCm3 <= 0) throw ArgumentError.value(volCm3, 'volCm3', '体积须大于 0');
  return massG / volCm3;
}

/// 查物质密度表：返回落在容差内、距离最近的物质名；没有则 null。
String? matchSubstance(
  double rho,
  Map<String, double> table, {
  double tol = 0.15,
}) {
  String? best;
  var bestD = double.infinity;
  table.forEach((name, r) {
    final d = (rho - r).abs();
    if (d <= tol + 1e-9 && d < bestD) {
      best = name;
      bestD = d;
    }
  });
  return best;
}

/// 学生填的密度是否可接受（容差 0.1 g/cm³，对应「保留一位小数」）。
bool densityAnswerOk(double answer, double truth, {double tol = 0.1}) =>
    (answer - truth).abs() <= tol + 1e-9;

/// 用给定砝码（每个至多用一次）加游码 [0, riderMaxG]（步长 [riderStepG]）能否称出 [massG]。
bool canBalance(
  List<double> weightSet,
  double riderMaxG,
  double riderStepG,
  double massG, {
  double tolG = 0.2,
}) {
  final n = weightSet.length;
  for (var mask = 0; mask < (1 << n); mask++) {
    var sum = 0.0;
    for (var i = 0; i < n; i++) {
      if (mask & (1 << i) != 0) sum += weightSet[i];
    }
    final need = massG - sum;
    if (need < -tolG - 1e-9 || need > riderMaxG + tolG + 1e-9) continue;
    final steps = math.max(0, (need / riderStepG).round());
    final rider = math.min(riderMaxG, steps * riderStepG);
    if ((sum + rider - massG).abs() <= tolG + 1e-9) return true;
  }
  return false;
}

/// 解析物质密度表 `{"substances": {"铝": 2.7, ...}}`；每项须大于 0。
Map<String, double> parseSubstanceTable(Object? root) {
  final raw = root is Map ? root['substances'] : null;
  if (raw is! Map || raw.isEmpty) {
    throw const FormatException('substance_table：缺少 substances');
  }
  final out = <String, double>{};
  raw.forEach((k, v) {
    if (k is! String || v is! num || v <= 0) {
      throw FormatException('substance_table：$k 的密度不合法');
    }
    out[k] = v.toDouble();
  });
  return out;
}
