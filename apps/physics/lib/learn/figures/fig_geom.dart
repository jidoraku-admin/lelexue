// 第 2、4、5 章配图用到的计算（纯数学，不依赖界面）：图上的角度、光路、像距、波形都由这里算出来，
// 测试里再用课本公式核对，避免凭感觉画。
import 'dart:math' as math;

// ───────────── 声 ─────────────

/// 波形：振幅 [amp]，频率 [hz]（每秒振动次数），时刻 [t] 秒的位移。
double waveY(double t, {required double amp, required double hz}) =>
    amp * math.sin(2 * math.pi * hz * t);

/// 窗口 [seconds] 秒内完整振动的次数（频率 × 时间）。
double cyclesIn(double hz, double seconds) => hz * seconds;

/// 回声测距：声音往返 [roundTripSec] 秒，声速 [speed] m/s，单程距离 = 速度 × 时间 ÷ 2。
double echoDistance({required double speed, required double roundTripSec}) =>
    speed * roundTripSec / 2;

/// 空气中声速（约 15℃）与水中声速，课本取整。
const double kSpeedAir = 340;
const double kSpeedSeaWater = 1500;

// ───────────── 光：反射 ─────────────

/// 反射角 = 入射角（都是与法线的夹角，度）。
double reflectionAngle(double incidentDeg) => incidentDeg;

/// 入射方向向量 [d]（单位向量）遇到法线为 [n]（单位向量）的界面，得到反射方向。
({double x, double y}) reflectDir(
  ({double x, double y}) d,
  ({double x, double y}) n,
) {
  final dot = d.x * n.x + d.y * n.y;
  return (x: d.x - 2 * dot * n.x, y: d.y - 2 * dot * n.y);
}

// ───────────── 光：折射 ─────────────

const double kNAir = 1.0;
const double kNWater = 1.33;

/// 折射定律 n1·sinθ1 = n2·sinθ2；全反射时返回 null。角度单位：度。
double? refractAngle(double thetaIDeg, double n1, double n2) {
  final s = n1 * math.sin(thetaIDeg * math.pi / 180) / n2;
  if (s.abs() > 1) return null;
  return math.asin(s) * 180 / math.pi;
}

/// 从正上方看水中的物：视深 = 实深 ÷ n（近轴近似）。
double apparentDepth(double realDepth, double n) => realDepth / n;

// ───────────── 光：色散 ─────────────

/// 玻璃对各色光的折射率（柯西近似 n = A + B/λ²，冕牌玻璃 A=1.5046，B=0.0042 µm²）。
double glassIndex(double wavelengthUm) =>
    1.5046 + 0.0042 / (wavelengthUm * wavelengthUm);

/// 七色光的代表波长（µm），顺序：红 橙 黄 绿 蓝 靛 紫。
const List<double> kRainbowWavelengthUm = [
  0.700,
  0.620,
  0.580,
  0.530,
  0.470,
  0.440,
  0.410,
];

const List<String> kRainbowNames = ['红', '橙', '黄', '绿', '蓝', '靛', '紫'];

/// 光线以入射角 [incDeg]（对第一面法线）射入顶角 [apexDeg] 的三棱镜（折射率 [n]，外面是空气），
/// 返回出射光线对第二面法线的角 [outDeg] 与总偏折角 [deviationDeg]；全反射时返回 null。
({double outDeg, double deviationDeg})? prismPath(
  double incDeg,
  double apexDeg,
  double n,
) {
  final r1 = refractAngle(incDeg, 1.0, n);
  if (r1 == null) return null;
  final r2 = apexDeg - r1;
  final s = n * math.sin(r2 * math.pi / 180);
  if (s.abs() > 1) return null;
  final out = math.asin(s) * 180 / math.pi;
  return (outDeg: out, deviationDeg: incDeg + out - apexDeg);
}

// ───────────── 光：薄透镜 ─────────────

enum LensImageKind {
  /// u > 2f：倒立、缩小、实像（照相机）
  realReduced,

  /// u = 2f：倒立、等大、实像
  realSame,

  /// f < u < 2f：倒立、放大、实像（投影仪）
  realEnlarged,

  /// u = f：不成像（出射平行光）
  none,

  /// u < f：正立、放大、虚像（放大镜）
  virtualEnlarged,
}

/// 物距 [u]、焦距 [f]（同单位，都取正）→ 成像性质。判断用小量容差，避免浮点误差。
LensImageKind lensImageKind(double u, double f, {double eps = 1e-9}) {
  if ((u - f).abs() <= eps) return LensImageKind.none;
  if (u < f) return LensImageKind.virtualEnlarged;
  if ((u - 2 * f).abs() <= eps) return LensImageKind.realSame;
  return u > 2 * f ? LensImageKind.realReduced : LensImageKind.realEnlarged;
}

/// 凸透镜成像公式 1/u + 1/v = 1/f 的像距 v（实像为正，虚像为负，u = f 时为 null）。
double? lensImageDistance(double u, double f) {
  if ((u - f).abs() < 1e-12) return null;
  return u * f / (u - f);
}

/// 像高与物高之比（带符号：倒立为负，正立为正）：m = −v/u。
double? lensMagnification(double u, double f) {
  final v = lensImageDistance(u, f);
  if (v == null) return null;
  return -v / u;
}

/// 薄透镜光线：高度 [y] 的平行光线经凸透镜后，在透镜后 x=f 处过轴；返回出射光线在透镜后 [x] 处的高度。
/// 凹透镜（f<0）则发散，反向延长线过前方虚焦点。
double parallelRayHeightAfter(double y, double f, double x) => y * (1 - x / f);

/// 物点在 (−u, h)，三条特殊光线的交点（像点），按 x 向右为正、y 向上为正。
/// 过光心的光线直线通过，所以像点一定在 (−u,h) 与 (0,0) 的连线上，且满足成像公式。
({double x, double y})? lensImagePoint(double u, double h, double f) {
  final v = lensImageDistance(u, f);
  if (v == null) return null;
  final m = -v / u;
  return (x: v, y: m * h);
}

/// 眼睛：把晶状体当成焦距 [fEye]（mm）的凸透镜，视网膜在其后 [retinaMm] 处。
/// 看远处（平行光）时，像落在透镜后 fEye 处。
enum EyeCondition { normal, myopia, hyperopia }

EyeCondition eyeCondition(double fEye, double retinaMm, {double tol = 0.5}) {
  if (fEye < retinaMm - tol) return EyeCondition.myopia; // 像成在视网膜前
  if (fEye > retinaMm + tol) return EyeCondition.hyperopia; // 像成在视网膜后
  return EyeCondition.normal;
}

/// 两个薄透镜紧贴：1/f = 1/f1 + 1/f2（凹透镜 f 取负）。
double combinedFocal(double f1, double f2) => 1 / (1 / f1 + 1 / f2);

/// 开普勒望远镜：物镜焦距 [fObj]，目镜焦距 [fEye]；两镜相距 fObj+fEye；角放大率 = fObj / fEye。
double telescopeLength(double fObj, double fEye) => fObj + fEye;
double telescopeMagnification(double fObj, double fEye) => fObj / fEye;

/// 来自无穷远、与光轴夹角 [thetaDeg] 的平行光，物镜（焦距 [fObj]）把它会聚在焦平面、离轴 fObj·tanθ 处。
double telescopeIntermediateHeight(double fObj, double thetaDeg) =>
    fObj * math.tan(thetaDeg * math.pi / 180);

/// 该中间像再被目镜（焦距 [fEye]，中间像恰在目镜焦平面）变成平行光，出射光线与光轴夹角（度）。
double telescopeExitAngleDeg(double fObj, double fEye, double thetaDeg) =>
    math.atan(telescopeIntermediateHeight(fObj, thetaDeg) / fEye) *
    180 /
    math.pi;

// ───────────── 光线追迹（薄透镜，近轴） ─────────────

/// 一条光线：在位置 [x] 处高度 [y]，斜率 [slope]（dy/dx，y 向上为正）。
class RayState {
  const RayState(this.x, this.y, this.slope);
  final double x;
  final double y;
  final double slope;

  /// 沿直线走到 [toX]。
  RayState advance(double toX) => RayState(toX, y + slope * (toX - x), slope);

  /// 遇到位置 [lensX]、焦距 [f]（凸透镜为正，凹透镜为负）的薄透镜：斜率变化 −y/f。
  RayState throughLens(double lensX, double f) {
    final at = advance(lensX);
    return RayState(lensX, at.y, at.slope - at.y / f);
  }

  /// 光线与主光轴（y=0）相交的位置；平行于主光轴时返回 null。
  double? axisCrossing() => slope == 0 ? null : x - y / slope;
}

/// 看远处（平行光）时，眼睛晶状体（焦距 [fEye]）前 [gap] 处放一块薄透镜（焦距 [fLens]），
/// 平行光线（高度 [y0]）最终与主光轴交于眼睛晶状体后的距离。
double eyeFocusDistance({
  required double fEye,
  required double fLens,
  required double gap,
  double y0 = 10,
}) {
  final r1 = RayState(0, y0, 0).throughLens(0, fLens);
  final r2 = r1.throughLens(gap, fEye);
  return r2.axisCrossing()! - gap;
}

/// 眼前加一块薄透镜 [gap] 远，使看远处的像刚好落在视网膜（晶状体后 [retina]）上所需的焦距。
/// 近视（fEye < retina）得负值（凹透镜），远视得正值（凸透镜）。
double correctionLensFocal({
  required double fEye,
  required double retina,
  required double gap,
}) {
  final k = 1 / fEye - 1 / retina;
  return (k * gap - 1) / k;
}

/// 眼睛看距离 [objectMm] 的物体时，要让像落在视网膜（晶状体后 [retinaMm]）上，晶状体的焦距：
/// 1/f = 1/u + 1/v。物体越近，焦距越短（晶状体越厚）。
double eyeFocalForObject(double objectMm, double retinaMm) =>
    1 / (1 / objectMm + 1 / retinaMm);
