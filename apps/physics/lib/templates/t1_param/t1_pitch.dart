// R5 调音台：纯逻辑与数据解析（无界面依赖，PH-IN-39）。原创内容。
import 'dart:convert';

import '../template_common.dart';

/// 频率 [freq] 是否落在目标 [target] 的容差 [tolHz] 内。
bool pitchHit(double freq, double target, {required double tolHz}) =>
    (freq - target).abs() <= tolHz;

/// 振幅 [amp] 是否落在 [lo, hi] 内。
bool loudnessHit(double amp, double lo, double hi) => amp >= lo && amp <= hi;

/// 从 (f0,a0) 调到 (f1,a1)，改了什么：pitch / loudness / both / none。
String changedWhat(
  double f0,
  double a0,
  double f1,
  double a1, {
  double fEps = 1,
  double aEps = 0.02,
}) {
  final f = (f1 - f0).abs() > fEps;
  final a = (a1 - a0).abs() > aEps;
  if (f && a) return 'both';
  if (f) return 'pitch';
  if (a) return 'loudness';
  return 'none';
}

const pitchConsoleTextKeys = [
  'pageTitle',
  'goal',
  'tierBasic',
  'tierStandard',
  'tierAdvanced',
  'freqLabel',
  'ampLabel',
  'goalPitch',
  'goalLoudness',
  'goalBoth',
  'submit',
  'pause',
  'resume',
  'tipPitchOnlyLoud',
  'tipLoudOnlyPitch',
  'tipNone',
  'tipOff',
  'tipLowered',
  'solved',
  'lesson',
  'finished',
  'again',
  'explain',
  'loadError',
];

const pitchConsoleMaxSameGoalRun = 3;

class PitchScene {
  const PitchScene({
    required this.id,
    required this.tier,
    required this.goal,
    required this.freqMin,
    required this.freqMax,
    required this.startFreq,
    required this.startAmp,
    required this.targetFreq,
    required this.ampLo,
    required this.ampHi,
    required this.tolHz,
    required this.explain,
  });

  final String id;
  final int tier;

  /// 结算页「学到了」的小标题。
  String get goalTitle => switch (goal) {
    'pitch' => '音调由频率决定',
    'loudness' => '响度由振幅决定',
    _ => '频率管音调、振幅管响度',
  };

  /// pitch / loudness / both
  final String goal;
  final double freqMin;
  final double freqMax;
  final double startFreq;
  final double startAmp;
  final double targetFreq;
  final double ampLo;
  final double ampHi;
  final double tolHz;
  final String explain;
}

/// 判定。[widen] 为连错降档后的容差放宽倍数（≥1）。
bool pitchSceneHit(PitchScene s, double f, double a, {double widen = 1}) {
  final tol = s.tolHz * widen;
  switch (s.goal) {
    case 'pitch':
      return pitchHit(f, s.targetFreq, tolHz: tol);
    case 'loudness':
      return loudnessHit(a, s.ampLo, s.ampHi) &&
          pitchHit(f, s.startFreq, tolHz: tol);
    default:
      return pitchHit(f, s.targetFreq, tolHz: tol) &&
          loudnessHit(a, s.ampLo, s.ampHi);
  }
}

class PitchConsoleData implements TemplateData {
  const PitchConsoleData({
    required this.id,
    required this.texts,
    required this.scenes,
    required this.groupSize,
  });

  @override
  final String id;
  @override
  final Map<String, String> texts;
  final List<PitchScene> scenes;
  final int groupSize;

  String text(String key, [Map<String, Object> args = const {}]) {
    var t = texts[key]!;
    args.forEach((k, v) => t = t.replaceAll('{$k}', '$v'));
    return t;
  }
}

PitchConsoleData parsePitchConsoleData(String source) {
  final root = jsonDecode(source);
  final texts = parseTexts(root, pitchConsoleTextKeys, 'pitch_console');
  final raw = (root as Map)['scenes'];
  if (raw is! List || raw.isEmpty) {
    throw const FormatException('pitch_console：缺少 scenes');
  }
  double n(Map s, String k) {
    final v = s[k];
    if (v is! num) throw FormatException('pitch_console：$k 须为数字');
    return v.toDouble();
  }

  final scenes = <PitchScene>[];
  for (final s in raw) {
    if (s is! Map) throw const FormatException('pitch_console：scene 须为对象');
    final id = s['id'];
    final tier = s['tier'];
    final goal = s['goal'];
    if (id is! String || tier is! int || tier < 0 || tier > 2) {
      throw const FormatException('pitch_console：scene 的 id/tier 不合法');
    }
    if (goal != 'pitch' && goal != 'loudness' && goal != 'both') {
      throw FormatException('pitch_console：scene $id 的 goal 不合法');
    }
    final scene = PitchScene(
      id: id,
      tier: tier,
      goal: goal as String,
      freqMin: n(s, 'freqMin'),
      freqMax: n(s, 'freqMax'),
      startFreq: n(s, 'startFreq'),
      startAmp: n(s, 'startAmp'),
      targetFreq: n(s, 'targetFreq'),
      ampLo: n(s, 'ampLo'),
      ampHi: n(s, 'ampHi'),
      tolHz: n(s, 'tolHz'),
      explain: (s['explain'] as String?) ?? '',
    );
    final inRange =
        scene.freqMin < scene.freqMax &&
        scene.startFreq >= scene.freqMin &&
        scene.startFreq <= scene.freqMax &&
        scene.targetFreq >= scene.freqMin &&
        scene.targetFreq <= scene.freqMax &&
        scene.ampLo >= 0 &&
        scene.ampHi <= 1 &&
        scene.ampLo <= scene.ampHi &&
        scene.startAmp >= 0 &&
        scene.startAmp <= 1 &&
        scene.tolHz > 0;
    if (!inRange) {
      throw FormatException('pitch_console：scene $id 的数值范围不合法');
    }
    // 起点不能直接命中，否则不用动手。
    if (pitchSceneHit(scene, scene.startFreq, scene.startAmp)) {
      throw FormatException('pitch_console：scene $id 起点已命中');
    }
    scenes.add(scene);
  }
  var run = 1;
  for (var i = 1; i < scenes.length; i++) {
    run = scenes[i].goal == scenes[i - 1].goal ? run + 1 : 1;
    if (run > pitchConsoleMaxSameGoalRun) {
      throw const FormatException('pitch_console：同一目标类型连续超过 3 个');
    }
  }
  final group = root['groupSize'];
  return PitchConsoleData(
    id: (root['id'] as String?) ?? 'pitch_console',
    texts: texts,
    scenes: scenes,
    groupSize: group is int && group > 0 ? group : 5,
  );
}
