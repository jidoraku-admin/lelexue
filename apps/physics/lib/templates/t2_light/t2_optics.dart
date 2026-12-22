// R8 平面镜成像与反射：光路纯逻辑与数据解析（无界面依赖，PH-IN-39）。原创内容，光学公式为通用定律。
// 坐标为数学坐标（y 向上）。
import 'dart:convert';
import 'dart:math' as math;

import '../template_common.dart';

typedef Pt = ({double x, double y});

class Ray {
  const Ray(this.origin, this.angleRad);
  final Pt origin;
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

  /// 目前实现 mirror；其余类型留给后续光路页。
  final String type;
  final Pt pos;

  /// 镜面所在直线的方向角。
  final double angleRad;
  final double f, n;
}

/// 反射角等于入射角（均相对法线）。
double reflectAngle(double incRad) => incRad;

/// 斯涅尔定律；全反射返回 NaN。
double refractAngle(double incRad, double n1, double n2) {
  final s = n1 * math.sin(incRad) / n2;
  return s.abs() > 1 ? double.nan : math.asin(s);
}

/// 平面镜虚像：物关于镜面所在直线对称。
Pt mirrorImage(Pt obj, OpticElement mirror) {
  final c = math.cos(mirror.angleRad), s = math.sin(mirror.angleRad);
  final dx = obj.x - mirror.pos.x, dy = obj.y - mirror.pos.y;
  final along = dx * c + dy * s;
  final across = -dx * s + dy * c;
  return (
    x: mirror.pos.x + along * c + across * s,
    y: mirror.pos.y + along * s - across * c,
  );
}

/// 点到镜面直线的距离。
double distanceToMirror(Pt p, OpticElement mirror) {
  final c = math.cos(mirror.angleRad), s = math.sin(mirror.angleRad);
  return (-(p.x - mirror.pos.x) * s + (p.y - mirror.pos.y) * c).abs();
}

double pointDistance(Pt a, Pt b) =>
    math.sqrt((a.x - b.x) * (a.x - b.x) + (a.y - b.y) * (a.y - b.y));

/// 点到射线的距离（射线起点之后）。
double rayPointDistance(Ray r, Pt p) {
  final dx = math.cos(r.angleRad), dy = math.sin(r.angleRad);
  final t = (p.x - r.origin.x) * dx + (p.y - r.origin.y) * dy;
  if (t <= 0) return pointDistance(r.origin, p);
  return pointDistance((x: r.origin.x + t * dx, y: r.origin.y + t * dy), p);
}

/// 光线经镜面反射的线段；virtual 为反射光向镜后的反向延长（虚线）。
/// 只处理 mirror；射线与镜平行或背向镜时只返回原线段。[length] 为末段长度。
List<({Pt a, Pt b, bool virtual})> traceRay(
  Ray r,
  List<OpticElement> els, {
  double length = 8,
}) {
  final dx = math.cos(r.angleRad), dy = math.sin(r.angleRad);
  for (final m in els) {
    if (m.type != 'mirror') continue;
    // 镜线法向 n = (-sin, cos)；解 origin + t*d 落在镜线上。
    final nx = -math.sin(m.angleRad), ny = math.cos(m.angleRad);
    final nd = nx * dx + ny * dy;
    if (nd.abs() < 1e-9) continue;
    final t = (nx * (m.pos.x - r.origin.x) + ny * (m.pos.y - r.origin.y)) / nd;
    if (t <= 1e-9) continue;
    final hit = (x: r.origin.x + t * dx, y: r.origin.y + t * dy);
    // 反射方向：d - 2(d·n)n
    final rx = dx - 2 * nd * nx, ry = dy - 2 * nd * ny;
    return [
      (a: r.origin, b: hit, virtual: false),
      (
        a: hit,
        b: (x: hit.x + length * rx, y: hit.y + length * ry),
        virtual: false,
      ),
      (
        a: hit,
        b: (x: hit.x - length * rx, y: hit.y - length * ry),
        virtual: true,
      ),
    ];
  }
  return [
    (
      a: r.origin,
      b: (x: r.origin.x + length * dx, y: r.origin.y + length * dy),
      virtual: false,
    ),
  ];
}

// ---- 场景与数据 ----

const opticsWorldHalfW = 5.0;
const opticsWorldHalfH = 3.5;

/// 镜面场景：物可拖动的范围（x 在镜左侧，镜在 x=0）。
const mirrorObjMinX = -4.5, mirrorObjMaxX = -0.5, mirrorObjHalfY = 3.0;

/// 反射场景：入射角可调范围（度）。
const reflectMinDeg = 5.0, reflectMaxDeg = 80.0;

/// 反射场景里光源与靶到入射点的距离。
const reflectArm = 3.5;

/// 平面镜场景用的镜：竖直，过原点。
const mirrorAt0 = OpticElement(
  type: 'mirror',
  pos: (x: 0, y: 0),
  angleRad: math.pi / 2,
);

enum LightKind { mirror, reflect }

const lightPathTextKeys = [
  'pageTitle',
  'goalMirror',
  'goalReflect',
  'tierBasic',
  'tierStandard',
  'tierAdvanced',
  'readoutMirror',
  'readoutReflect',
  'hitMirror',
  'hitReflect',
  'missMirror',
  'missReflect',
  'lowered',
  'solved',
  'lessonMirror',
  'lessonReflect',
  'finished',
  'again',
  'next',
  'explain',
  'loadError',
];

const lightPathMaxSameKindRun = 3;

class LightScene {
  const LightScene({
    required this.id,
    required this.kind,
    required this.tier,
    required this.start,
    required this.target,
    required this.radius,
    required this.explain,
  });

  final String id;
  final LightKind kind;
  final int tier;

  /// mirror：物起始位置 (x,y)；reflect：x 为入射角起始度数。
  final Pt start;

  /// mirror：靶（像要落到的点）；reflect：x 为靶所在的反射角度数。
  final Pt target;

  /// mirror：容差（距离）；reflect：容差（度数）。
  final double radius;
  final String explain;
}

/// 命中判定。降档（连错 2 次）把容差放大 1.5 倍。
bool lightHit(LightScene s, Pt state, {bool lowered = false}) {
  final r = s.radius * (lowered ? 1.5 : 1);
  if (s.kind == LightKind.mirror) {
    return pointDistance(mirrorImage(state, mirrorAt0), s.target) <= r;
  }
  return (state.x - s.target.x).abs() <= r;
}

/// 场景是否存在可命中的摆放（小网格枚举）。
bool sceneSolvable(LightScene s) {
  if (s.kind == LightKind.mirror) {
    for (var x = mirrorObjMinX; x <= mirrorObjMaxX + 1e-9; x += 0.1) {
      for (var y = -mirrorObjHalfY; y <= mirrorObjHalfY + 1e-9; y += 0.1) {
        if (lightHit(s, (x: x, y: y))) return true;
      }
    }
    return false;
  }
  for (var d = reflectMinDeg; d <= reflectMaxDeg; d += 1) {
    if (lightHit(s, (x: d, y: 0))) return true;
  }
  return false;
}

LightKind _kindOf(Object? v) {
  for (final k in LightKind.values) {
    if (k.name == v) return k;
  }
  throw const FormatException('light_path：kind 须为 mirror/reflect');
}

Pt _pt(Object? v, String label) {
  if (v is List && v.length == 2 && v[0] is num && v[1] is num) {
    return (x: (v[0] as num).toDouble(), y: (v[1] as num).toDouble());
  }
  throw FormatException('light_path：$label 须为 [x, y]');
}

class LightPathData implements TemplateData {
  const LightPathData({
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

LightPathData parseLightPathData(String source) {
  final root = jsonDecode(source);
  final texts = parseTexts(root, lightPathTextKeys, 'light_path');
  final raw = (root as Map)['scenes'];
  if (raw is! List || raw.isEmpty) {
    throw const FormatException('light_path：缺少 scenes');
  }
  final scenes = <LightScene>[];
  for (final s in raw) {
    if (s is! Map) throw const FormatException('light_path：scene 须为对象');
    final id = s['id'];
    final tier = s['tier'];
    final radius = s['radius'];
    if (id is! String || tier is! int || tier < 0 || tier > 2) {
      throw const FormatException('light_path：scene 的 id/tier 不合法');
    }
    if (radius is! num || radius <= 0) {
      throw FormatException('light_path：scene $id 的 radius 不合法');
    }
    final scene = LightScene(
      id: id,
      kind: _kindOf(s['kind']),
      tier: tier,
      start: _pt(s['start'], 'start'),
      target: _pt(s['target'], 'target'),
      radius: radius.toDouble(),
      explain: (s['explain'] as String?) ?? '',
    );
    if (!sceneSolvable(scene)) {
      throw FormatException('light_path：scene $id 没有可命中的摆放');
    }
    if (lightHit(scene, scene.start)) {
      throw FormatException('light_path：scene $id 起点即命中');
    }
    scenes.add(scene);
  }
  var run = 1;
  for (var i = 1; i < scenes.length; i++) {
    run = scenes[i].kind == scenes[i - 1].kind ? run + 1 : 1;
    if (run > lightPathMaxSameKindRun) {
      throw const FormatException('light_path：同类场景连续超过 3 个');
    }
  }
  final group = root['groupSize'];
  return LightPathData(
    id: (root['id'] as String?) ?? 'light_path',
    texts: texts,
    scenes: scenes,
    groupSize: group is int && group > 0 ? group : 5,
  );
}
