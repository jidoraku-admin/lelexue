// R4 窗外列车：纯逻辑与数据解析（无界面依赖，PH-IN-39）。原创内容。
import 'dart:convert';

import '../template_common.dart';

/// 物体 [objV] 相对参照物 [refV] 的速度（m/s，正为向前）。
double relativeVelocity(double objV, double refV) => objV - refV;

/// 相对速度的文字：still / forward / backward。
String motionWord(double rel, {double eps = 0.01}) =>
    rel.abs() <= eps ? 'still' : (rel > 0 ? 'forward' : 'backward');

class FrameThing {
  const FrameThing(this.id, this.label, this.velocity);
  final String id;
  final String label;
  final double velocity;
}

class FrameScene {
  const FrameScene({
    required this.id,
    required this.tier,
    required this.objects,
    required this.refs,
    required this.objectId,
    required this.expect,
    required this.explain,
  });

  final String id;
  final int tier;
  final List<FrameThing> objects;
  final List<FrameThing> refs;
  final String objectId;
  final String expect;
  final String explain;

  FrameThing get target => objects.firstWhere((o) => o.id == objectId);
}

/// 选 [chosenRef] 为参照物时，目标物体的运动是否达成目标。
bool frameHit(FrameScene s, String chosenRef) {
  final ref = s.refs.where((r) => r.id == chosenRef);
  if (ref.isEmpty) return false;
  return motionWord(relativeVelocity(s.target.velocity, ref.first.velocity)) ==
      s.expect;
}

const frameWindowTextKeys = [
  'pageTitle',
  'goal',
  'tierBasic',
  'tierStandard',
  'tierAdvanced',
  'refHint',
  'viewLine',
  'wordStill',
  'wordForward',
  'wordBackward',
  'noRef',
  'targetLine',
  'submit',
  'tipMiss',
  'tipLowered',
  'tipPick',
  'solved',
  'lesson',
  'finished',
  'again',
  'explain',
  'loadError',
];

const frameWindowMaxSameTierRun = 3;

class FrameWindowData implements TemplateData {
  const FrameWindowData({
    required this.id,
    required this.texts,
    required this.scenes,
    required this.groupSize,
  });

  @override
  final String id;
  @override
  final Map<String, String> texts;
  final List<FrameScene> scenes;
  final int groupSize;

  String text(String key, [Map<String, Object> args = const {}]) {
    var t = texts[key]!;
    args.forEach((k, v) => t = t.replaceAll('{$k}', '$v'));
    return t;
  }

  String word(String w) => text(
    const {
      'still': 'wordStill',
      'forward': 'wordForward',
      'backward': 'wordBackward',
    }[w]!,
  );
}

List<FrameThing> _things(Object? raw, String label) {
  if (raw is! List || raw.isEmpty) {
    throw FormatException('frame_window：$label 不能为空');
  }
  return [
    for (final e in raw)
      if (e is Map &&
          e['id'] is String &&
          e['label'] is String &&
          e['velocity'] is num)
        FrameThing(
          e['id'] as String,
          e['label'] as String,
          (e['velocity'] as num).toDouble(),
        )
      else
        throw FormatException('frame_window：$label 条目不合法'),
  ];
}

FrameWindowData parseFrameWindowData(String source) {
  final root = jsonDecode(source);
  final texts = parseTexts(root, frameWindowTextKeys, 'frame_window');
  final raw = (root as Map)['scenes'];
  if (raw is! List || raw.isEmpty) {
    throw const FormatException('frame_window：缺少 scenes');
  }
  final scenes = <FrameScene>[];
  for (final s in raw) {
    if (s is! Map) throw const FormatException('frame_window：scene 须为对象');
    final id = s['id'];
    final tier = s['tier'];
    final expect = s['expect'];
    if (id is! String || tier is! int || tier < 0 || tier > 2) {
      throw const FormatException('frame_window：scene 的 id/tier 不合法');
    }
    if (expect != 'still' && expect != 'forward' && expect != 'backward') {
      throw FormatException('frame_window：scene $id 的 expect 不合法');
    }
    final scene = FrameScene(
      id: id,
      tier: tier,
      objects: _things(s['objects'], '$id.objects'),
      refs: _things(s['refs'], '$id.refs'),
      objectId: (s['objectId'] as String?) ?? '',
      expect: expect as String,
      explain: (s['explain'] as String?) ?? '',
    );
    if (!scene.objects.any((o) => o.id == scene.objectId)) {
      throw FormatException('frame_window：scene $id 的 objectId 不存在');
    }
    if (!scene.refs.any((r) => frameHit(scene, r.id))) {
      throw FormatException('frame_window：scene $id 没有能达成目标的参照物');
    }
    scenes.add(scene);
  }
  var run = 1;
  for (var i = 1; i < scenes.length; i++) {
    run = scenes[i].tier == scenes[i - 1].tier ? run + 1 : 1;
    if (run > frameWindowMaxSameTierRun) {
      throw const FormatException('frame_window：同一档连续超过 3 个');
    }
  }
  final group = root['groupSize'];
  return FrameWindowData(
    id: (root['id'] as String?) ?? 'frame_window',
    texts: texts,
    scenes: scenes,
    groupSize: group is int && group > 0 ? group : 5,
  );
}
