// R8 光路模板：纯逻辑与数据解析（无界面依赖，PH-IN-39）。原创内容，光学公式为通用定律。
import 'dart:convert';
import 'dart:math' as math;

import '../template_common.dart';

typedef Pt = ({double x, double y});

class Ray {
  const Ray(this.origin, this.angleRad);
  final Pt origin;

  /// 方向角（屏幕坐标，y 向下）。
  final double angleRad;
}

class OpticElement {
  const OpticElement({
    required this.type,
    required this.pos,
    this.angleRad = 0,
    this.f = 0,
    this.n = 1,
  });

  /// 本页只用 mirror；其余类型留给后续模板。
  final String type;
  final Pt pos;

  /// 镜面所在直线的方向角。
  final double angleRad;
  final double f;
  final double n;
}

/// 反射角等于入射角。
double reflectAngle(double incRad) => incRad;

/// 斯涅尔定律；全反射返回 NaN。
double refractAngle(double incRad, double n1, double n2) {
  final s = n1 * math.sin(incRad) / n2;
  if (s.abs() > 1) return double.nan;
  return math.asin(s);
}

/// 平面镜虚像位置：物关于镜面所在直线对称。
Pt mirrorImage(Pt obj, OpticElement mirror) {
  final ux = math.cos(mirror.angleRad);
  final uy = math.sin(mirror.angleRad);
  final dx = obj.x - mirror.pos.x;
  final dy = obj.y - mirror.pos.y;
  final dot = dx * ux + dy * uy;
  final px = mirror.pos.x + 2 * dot * ux - dx;
  final py = mirror.pos.y + 2 * dot * uy - dy;
  return (x: px, y: py);
}

/// 光路：入射段与（经镜）反射段；反射光反向延长为虚线（virtual）。
/// 只处理 mirror；射线没碰到镜时只返回一段。[far] 为末段长度。
List<({Pt a, Pt b, bool virtual})> traceRay(
  Ray r,
  List<OpticElement> els, {
  double far = 200,
}) {
  final dx = math.cos(r.angleRad);
  final dy = math.sin(r.angleRad);
  OpticElement? hitEl;
  var bestT = double.infinity;
  for (final e in els) {
    if (e.type != 'mirror') continue;
    final ux = math.cos(e.angleRad);
    final uy = math.sin(e.angleRad);
    final det = dx * (-uy) - dy * (-ux);
    if (det.abs() < 1e-9) continue;
    final ox = e.pos.x - r.origin.x;
    final oy = e.pos.y - r.origin.y;
    final t = (ox * (-uy) - oy * (-ux)) / det;
    if (t > 1e-9 && t < bestT) {
      bestT = t;
      hitEl = e;
    }
  }
  final e = hitEl;
  if (e == null) {
    return [
      (
        a: r.origin,
        b: (x: r.origin.x + dx * far, y: r.origin.y + dy * far),
        virtual: false,
      ),
    ];
  }
  final hit = (x: r.origin.x + dx * bestT, y: r.origin.y + dy * bestT);
  final ux = math.cos(e.angleRad);
  final uy = math.sin(e.angleRad);
  final dot = dx * ux + dy * uy;
  final rx = 2 * dot * ux - dx;
  final ry = 2 * dot * uy - dy;
  return [
    (a: r.origin, b: hit, virtual: false),
    (a: hit, b: (x: hit.x + rx * far, y: hit.y + ry * far), virtual: false),
    (a: hit, b: (x: hit.x - rx * far, y: hit.y - ry * far), virtual: true),
  ];
}

/// 点到线段的距离。
double pointSegmentDistance(Pt p, Pt a, Pt b) {
  final vx = b.x - a.x;
  final vy = b.y - a.y;
  final len2 = vx * vx + vy * vy;
  var t = len2 == 0 ? 0.0 : ((p.x - a.x) * vx + (p.y - a.y) * vy) / len2;
  t = t.clamp(0.0, 1.0);
  final cx = a.x + vx * t;
  final cy = a.y + vy * t;
  return math.sqrt(math.pow(p.x - cx, 2) + math.pow(p.y - cy, 2));
}

/// 点光源经挡板（高 [h]）投到光屏上的影高：相似三角形。
/// 光源到挡板 [d1]，挡板到光屏 [d2]。
double shadowHeight(double h, double d1, double d2) {
  if (d1 <= 0) throw ArgumentError('光源到挡板距离须为正');
  return h * (d1 + d2) / d1;
}

enum LightKind { image, reflect, straight }

const _kindNames = {
  'image': LightKind.image,
  'reflect': LightKind.reflect,
  'straight': LightKind.straight,
};

const t2LightTextKeys = [
  'pageTitle',
  'goalImage',
  'goalReflect',
  'goalStraight',
  'tierBasic',
  'tierStandard',
  'tierAdvanced',
  'dragHint',
  'readoutImage',
  'readoutReflect',
  'readoutStraight',
  'check',
  'hit',
  'missImage',
  'missReflect',
  'missStraight',
  'lowered',
  'lessonImage',
  'lessonReflect',
  'lessonStraight',
  'next',
  'finished',
  'again',
  'explain',
  'loadError',
];

const t2LightMaxSameKindRun = 3;

class LightScene {
  const LightScene({
    required this.id,
    required this.kind,
    required this.tier,
    required this.min,
    required this.max,
    required this.start,
    required this.p,
    required this.radius,
    required this.explain,
  });

  final String id;
  final LightKind kind;
  final int tier;

  /// 可拖动参数范围与起点：image 为物的横坐标；reflect 为入射角（度）；
  /// straight 为挡板横坐标。
  final double min, max, start;

  /// 场景固定量（坐标系 100×60，y 向下）。
  final Map<String, double> p;

  /// 命中容差（image：像到靶；reflect：靶到光线；straight：影高差）。
  final double radius;
  final String explain;
}

/// 一次摆放的求值结果。
class LightEval {
  const LightEval({
    required this.error,
    required this.segments,
    this.image,
    this.shadow,
  });

  /// 偏差（格）。
  final double error;
  final List<({Pt a, Pt b, bool virtual})> segments;
  final Pt? image;
  final double? shadow;
}

LightEval evaluateLight(LightScene s, double v) {
  final p = s.p;
  switch (s.kind) {
    case LightKind.image:
      final mirror = OpticElement(
        type: 'mirror',
        pos: (x: p['mx']!, y: 0),
        angleRad: math.pi / 2,
      );
      final img = mirrorImage((x: v, y: p['oy']!), mirror);
      return LightEval(
        error: math.sqrt(
          math.pow(img.x - p['tx']!, 2) + math.pow(img.y - p['ty']!, 2),
        ),
        segments: const [],
        image: img,
      );
    case LightKind.reflect:
      final th = v * math.pi / 180;
      final src = (x: p['sx']!, y: p['sy']!);
      final segs = traceRay(
        Ray(src, math.atan2(math.cos(th), math.sin(th))),
        [
          OpticElement(type: 'mirror', pos: (x: 0, y: p['my']!)),
        ],
      );
      final out = segs[1];
      return LightEval(
        error: pointSegmentDistance((x: p['tx']!, y: p['ty']!), out.a, out.b),
        segments: segs,
      );
    case LightKind.straight:
      final d1 = v - p['sx']!;
      final shadow = shadowHeight(p['h']!, d1, p['screenX']! - v);
      return LightEval(
        error: (shadow - p['targetH']!).abs(),
        segments: const [],
        shadow: shadow,
      );
  }
}

/// 命中即在容差内；[scale] 为降档后的放大倍数。
bool lightHit(LightScene s, double v, {double scale = 1}) =>
    evaluateLight(s, v).error <= s.radius * scale;

const _needed = {
  LightKind.image: ['mx', 'oy', 'tx', 'ty'],
  LightKind.reflect: ['sx', 'sy', 'my', 'tx', 'ty'],
  LightKind.straight: ['sx', 'h', 'screenX', 'targetH'],
};

class T2LightData implements TemplateData {
  const T2LightData({
    required this.id,
    required this.texts,
    required this.scenes,
    required this.groupSize,
  });

  @override
  final String id;
  @override
  final Map<String, String> texts;
  final List<LightScene> scenes;
  final int groupSize;

  String text(String key, [Map<String, Object> args = const {}]) {
    var t = texts[key]!;
    args.forEach((k, v) => t = t.replaceAll('{$k}', '$v'));
    return t;
  }
}

T2LightData parseT2LightData(String source) {
  final root = jsonDecode(source);
  final texts = parseTexts(root, t2LightTextKeys, 't2_light');
  final raw = (root as Map)['scenes'];
  if (raw is! List || raw.isEmpty) {
    throw const FormatException('t2_light：缺少 scenes');
  }
  final scenes = <LightScene>[];
  for (final s in raw) {
    if (s is! Map) throw const FormatException('t2_light：scene 须为对象');
    final id = s['id'];
    final tier = s['tier'];
    final kind = _kindNames[s['kind']];
    if (id is! String || tier is! int || tier < 0 || tier > 2 || kind == null) {
      throw const FormatException('t2_light：scene 的 id/tier/kind 不合法');
    }
    final params = s['p'];
    if (params is! Map) throw FormatException('t2_light：scene $id 缺少 p');
    final p = <String, double>{};
    for (final k in _needed[kind]!) {
      final v = params[k];
      if (v is! num) throw FormatException('t2_light：scene $id 的 p 缺少 $k');
      p[k] = v.toDouble();
    }
    final min = s['min'], max = s['max'], start = s['start'], r = s['radius'];
    if (min is! num || max is! num || start is! num || r is! num) {
      throw FormatException('t2_light：scene $id 缺少 min/max/start/radius');
    }
    if (min >= max || start < min || start > max || r <= 0) {
      throw FormatException('t2_light：scene $id 的范围不合法');
    }
    final scene = LightScene(
      id: id,
      kind: kind,
      tier: tier,
      min: min.toDouble(),
      max: max.toDouble(),
      start: start.toDouble(),
      p: p,
      radius: r.toDouble(),
      explain: (s['explain'] as String?) ?? '',
    );
    // 须至少存在一个可命中的摆放（小网格枚举），且起点不能已命中。
    var solvable = false;
    for (var i = 0; i <= 400; i++) {
      final v = scene.min + (scene.max - scene.min) * i / 400;
      if (lightHit(scene, v)) {
        solvable = true;
        break;
      }
    }
    if (!solvable) throw FormatException('t2_light：scene $id 无可命中的摆放');
    if (lightHit(scene, scene.start)) {
      throw FormatException('t2_light：scene $id 起点已命中');
    }
    scenes.add(scene);
  }
  var run = 1;
  for (var i = 1; i < scenes.length; i++) {
    run = scenes[i].kind == scenes[i - 1].kind ? run + 1 : 1;
    if (run > t2LightMaxSameKindRun) {
      throw const FormatException('t2_light：同类场景连续超过 3 个');
    }
  }
  final group = root['groupSize'];
  return T2LightData(
    id: (root['id'] as String?) ?? 't2_light',
    texts: texts,
    scenes: scenes,
    groupSize: group is int && group > 0 ? group : 5,
  );
}

// ---- R9 摄影棚：薄透镜成像（PH-IN-39）。1/u + 1/v = 1/f，公式为通用定律。 ----

/// 像距（cm）。实像为正（在透镜另一侧），虚像为负（与物同侧）；u==f 时返回 infinity。
double imageDistance(double f, double u) {
  if (f <= 0 || u <= 0) throw ArgumentError('焦距与物距须为正');
  if ((u - f).abs() < 1e-12) return double.infinity;
  return 1 / (1 / f - 1 / u);
}

/// 凸透镜成像性质；u==f 不成像返回 null。
/// device：camera（u>2f）、equal（u==2f）、projector（f<u<2f）、magnifier（u<f）。
({bool real, bool inverted, double mag, String device})? lensImage(
  double f,
  double u,
) {
  if (f <= 0 || u <= 0) throw ArgumentError('焦距与物距须为正');
  if ((u - f).abs() < 1e-12) return null;
  final v = imageDistance(f, u);
  final mag = v.abs() / u;
  if (u < f) {
    return (real: false, inverted: false, mag: mag, device: 'magnifier');
  }
  final device = u > 2 * f + 1e-12
      ? 'camera'
      : ((u - 2 * f).abs() <= 1e-12 ? 'equal' : 'projector');
  return (real: true, inverted: true, mag: mag, device: device);
}

/// 光屏是否对焦：屏位置与像距之差在容差内（虚像或不成像时恒为 false）。
bool lensFocused(double f, double u, double screenX, double tol) {
  final v = imageDistance(f, u);
  return v.isFinite && v > 0 && (screenX - v).abs() <= tol;
}
