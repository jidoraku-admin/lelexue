// R6 火候控制：过程曲线模板 T4 的纯逻辑与数据解析（无界面依赖，PH-IN-39）。
// 教学简化模型：只用于演示「平台期吸热不升温」，不做热力学精确计算；系数全部来自数据。原创内容。
import 'dart:convert';

import '../template_common.dart';

class Substance {
  const Substance({
    required this.name,
    required this.meltPoint,
    required this.boilPoint,
    required this.crystalline,
    this.heatRate = 5,
    this.meltLatent = 12,
    this.boilLatent = 40,
    this.startTemp = 20,
  });

  final String name;

  /// 熔点（℃）；非晶体只作「软化参考」，不出现平台。
  final double meltPoint;
  final double boilPoint;
  final bool crystalline;

  /// 每单位加热量升温多少（℃），对应比热容与质量的简化。
  final double heatRate;

  /// 熔化、沸腾平台吸收多少单位热量才结束（latentSteps）。
  final double meltLatent;
  final double boilLatent;
  final double startTemp;
}

/// phase：solid / melting / liquid / boiling / gas
typedef CurvePoint = ({double t, double temp, String phase});

/// 按每步功率 [powerSeq]（0=关火，1=小火，2=大火）模拟加热，步长 [dt]（秒）。
/// 返回长度为 powerSeq.length+1 的曲线，首点是起点（t=0）。
/// 功率为 0 时温度与相变进度都保持不变。
List<CurvePoint> simulateHeating(
  Substance s,
  List<double> powerSeq,
  double dt,
) {
  var temp = s.startTemp;
  // 0 固 1 熔化中 2 液 3 沸腾中 4 气
  var stage = temp < s.meltPoint ? 0 : (temp < s.boilPoint ? 2 : 4);
  var mProg = 0.0;
  var bProg = 0.0;
  String idle() => const ['solid', 'solid', 'liquid', 'liquid', 'gas'][stage];
  final out = <CurvePoint>[(t: 0, temp: temp, phase: idle())];
  const eps = 1e-9;
  for (var i = 0; i < powerSeq.length; i++) {
    var e = powerSeq[i] < 0 ? 0.0 : powerSeq[i];
    var usedMelt = false;
    var usedBoil = false;
    while (e > eps) {
      if (stage == 0) {
        final need = (s.meltPoint - temp) / s.heatRate;
        if (e < need) {
          temp += e * s.heatRate;
          e = 0;
        } else {
          temp = s.meltPoint;
          e -= need;
          stage = s.crystalline ? 1 : 2;
        }
      } else if (stage == 1) {
        final need = s.meltLatent - mProg;
        usedMelt = true;
        if (e < need) {
          mProg += e;
          e = 0;
        } else {
          mProg = s.meltLatent;
          e -= need;
          stage = 2;
        }
      } else if (stage == 2) {
        final need = (s.boilPoint - temp) / s.heatRate;
        if (e < need) {
          temp += e * s.heatRate;
          e = 0;
        } else {
          temp = s.boilPoint;
          e -= need;
          stage = 3;
        }
      } else if (stage == 3) {
        final need = s.boilLatent - bProg;
        usedBoil = true;
        if (e < need) {
          bProg += e;
          e = 0;
        } else {
          bProg = s.boilLatent;
          e -= need;
          stage = 4;
        }
      } else {
        temp += e * s.heatRate;
        e = 0;
      }
    }
    out.add((
      t: (i + 1) * dt,
      temp: temp,
      phase: usedBoil ? 'boiling' : (usedMelt ? 'melting' : idle()),
    ));
  }
  return out;
}

/// 按每步降温功率 [powerSeq]（0=停止，1=小冷，2=大冷）模拟液体放热凝固。
/// 用「镜像」复用加热模型：温度取负后，液态相当于镜像里的固态，凝固平台相当于熔化平台。
/// 返回的 phase：liquid / freezing / solid。
List<CurvePoint> simulateCooling(
  Substance s,
  List<double> powerSeq,
  double dt,
) {
  final mirror = Substance(
    name: s.name,
    meltPoint: -s.meltPoint,
    boilPoint: 1000,
    crystalline: s.crystalline,
    heatRate: s.heatRate,
    meltLatent: s.meltLatent,
    boilLatent: s.boilLatent,
    startTemp: -s.startTemp,
  );
  return [
    for (final p in simulateHeating(mirror, powerSeq, dt))
      (
        t: p.t,
        temp: -p.temp,
        phase: const {
          'solid': 'liquid',
          'melting': 'freezing',
          'liquid': 'solid',
        }[p.phase]!,
      ),
  ];
}

bool _isPlateau(CurvePoint p) =>
    p.phase == 'melting' || p.phase == 'boiling' || p.phase == 'freezing';

/// 曲线中是否出现「走平」：连续 [minLen] 个同类相变点，温度波动不超过 [tolC]。
bool plateauFound(List<CurvePoint> c, {double tolC = 0.5, int minLen = 5}) {
  var start = 0;
  for (var i = 0; i < c.length; i++) {
    if (!_isPlateau(c[i])) {
      start = i + 1;
      continue;
    }
    if (start >= c.length || c[i].phase != c[start].phase) start = i;
    if (i - start + 1 >= minLen) {
      var lo = c[start].temp, hi = c[start].temp;
      for (var j = start; j <= i; j++) {
        if (c[j].temp < lo) lo = c[j].temp;
        if (c[j].temp > hi) hi = c[j].temp;
      }
      if (hi - lo <= tolC) return true;
    }
  }
  return false;
}

/// 曲线末尾连续处于沸腾的点数。
int trailingBoiling(List<CurvePoint> c) {
  var n = 0;
  for (var i = c.length - 1; i >= 0 && c[i].phase == 'boiling'; i--) {
    n++;
  }
  return n;
}

const heatControlTextKeys = [
  'pageTitle',
  'goal',
  'tierBasic',
  'tierStandard',
  'tierAdvanced',
  'powerBig',
  'powerSmall',
  'powerOff',
  'powerNow',
  'tempNow',
  'pause',
  'resume',
  'hintStart',
  'goalPlateau',
  'goalNoPlateau',
  'goalKeepBoiling',
  'ask',
  'askYes',
  'askNo',
  'askWrong',
  'askRight',
  'tipHint',
  'tipLowered',
  'tipBoilStopped',
  'solved',
  'finished',
  'again',
  'next',
  'explain',
  'loadError',
  'phaseSolid',
  'phaseMelting',
  'phaseLiquid',
  'phaseBoiling',
  'phaseGas',
];

const heatControlMaxSameKindRun = 3;
const heatControlKinds = ['plateau', 'noPlateau', 'keepBoiling'];

class HeatScene {
  const HeatScene({
    required this.id,
    required this.tier,
    required this.kind,
    required this.substance,
    required this.tempMin,
    required this.tempMax,
    required this.reachTemp,
    required this.holdSteps,
    required this.autoSteps,
    this.cooling = false,
    this.title = '',
    required this.explain,
  });

  final String id;
  final int tier;

  /// plateau：加热到走平并回答「它在吸热吗」；noPlateau：升到 reachTemp 看无平台；
  /// keepBoiling：让水持续沸腾 holdSteps 步。
  final String kind;
  final Substance substance;
  final double tempMin;
  final double tempMax;
  final double reachTemp;
  final int holdSteps;

  /// 只读学习版自动播放的步数。
  final int autoSteps;
  final String explain;

  /// 结算「学到了什么」里的标题；为空取物质名（PH-IN-173：同名「水」场景要能区分）。
  final String title;

  /// 降温凝固场景：火力按钮变成「冷却」，曲线从高往低走。
  final bool cooling;
}

class HeatControlData implements TemplateData {
  const HeatControlData({
    required this.id,
    required this.texts,
    required this.scenes,
    required this.tickMs,
  });

  @override
  final String id;
  @override
  final Map<String, String> texts;
  final List<HeatScene> scenes;

  /// 每步实验时间对应的真实毫秒数（不限时，只是播放速度）。
  final int tickMs;

  String text(String key, [Map<String, Object> args = const {}]) {
    var t = texts[key]!;
    args.forEach((k, v) => t = t.replaceAll('{$k}', '$v'));
    return t;
  }
}

HeatControlData parseHeatControlData(String source) {
  final root = jsonDecode(source);
  final texts = parseTexts(root, heatControlTextKeys, 'heat_control');
  final raw = (root as Map)['scenes'];
  if (raw is! List || raw.isEmpty) {
    throw const FormatException('heat_control：缺少 scenes');
  }
  double n(Map s, String k, [double? def]) {
    final v = s[k] ?? def;
    if (v is! num) throw FormatException('heat_control：$k 须为数字');
    return v.toDouble();
  }

  final scenes = <HeatScene>[];
  for (final s in raw) {
    if (s is! Map) throw const FormatException('heat_control：scene 须为对象');
    final id = s['id'];
    final tier = s['tier'];
    final kind = s['kind'];
    final sub = s['substance'];
    if (id is! String || tier is! int || tier < 0 || tier > 2) {
      throw const FormatException('heat_control：scene 的 id/tier 不合法');
    }
    if (kind is! String || !heatControlKinds.contains(kind)) {
      throw FormatException('heat_control：scene $id 的 kind 不合法');
    }
    if (sub is! Map || sub['name'] is! String) {
      throw FormatException('heat_control：scene $id 缺少 substance');
    }
    final latent = sub['latentSteps'];
    final latentMap = latent is Map ? latent : const {};
    final substance = Substance(
      name: sub['name'] as String,
      meltPoint: n(sub, 'meltPoint'),
      boilPoint: n(sub, 'boilPoint'),
      crystalline: sub['crystalline'] == true,
      heatRate: n(sub, 'heatRate', 5),
      meltLatent: n(latentMap, 'melt', 12),
      boilLatent: n(latentMap, 'boil', 40),
      startTemp: n(sub, 'startTemp', 20),
    );
    final goal = s['goal'] is Map ? s['goal'] as Map : const {};
    final scene = HeatScene(
      id: id,
      tier: tier,
      kind: kind,
      substance: substance,
      tempMin: n(s, 'tempMin'),
      tempMax: n(s, 'tempMax'),
      reachTemp: n(goal, 'reachTemp', 0),
      holdSteps: (goal['holdSteps'] as int?) ?? 0,
      autoSteps: (s['autoSteps'] as int?) ?? 30,
      explain: (s['explain'] as String?) ?? '',
      cooling: s['cooling'] == true,
      title: (s['title'] as String?) ?? '',
    );
    final ok =
        substance.heatRate > 0 &&
        substance.meltLatent > 0 &&
        substance.boilLatent > 0 &&
        substance.meltPoint < substance.boilPoint &&
        scene.tempMin < scene.tempMax &&
        substance.startTemp >= scene.tempMin &&
        substance.startTemp < scene.tempMax &&
        scene.autoSteps > 0;
    if (!ok) throw FormatException('heat_control：scene $id 的数值不合法');
    if (kind == 'noPlateau' &&
        (substance.crystalline ||
            scene.reachTemp <= substance.startTemp ||
            scene.reachTemp > scene.tempMax)) {
      throw FormatException('heat_control：scene $id 的 noPlateau 设置不合法');
    }
    if (kind == 'keepBoiling' &&
        (scene.holdSteps <= 0 ||
            scene.holdSteps >= substance.boilLatent ||
            substance.startTemp >= substance.boilPoint)) {
      throw FormatException('heat_control：scene $id 的 keepBoiling 设置不合法');
    }
    scenes.add(scene);
  }
  var run = 1;
  for (var i = 1; i < scenes.length; i++) {
    run = scenes[i].kind == scenes[i - 1].kind ? run + 1 : 1;
    if (run > heatControlMaxSameKindRun) {
      throw const FormatException('heat_control：同一玩法连续超过 3 个');
    }
  }
  final tick = root['tickMs'];
  return HeatControlData(
    id: (root['id'] as String?) ?? 'heat_control',
    texts: texts,
    scenes: scenes,
    tickMs: tick is int && tick > 0 ? tick : 500,
  );
}
