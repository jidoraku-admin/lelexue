// T1 测速场：数据解析。文案放数据文件 texts，缺键抛 FormatException。
import 'dart:convert';

import '../template_common.dart';
import 't1_speed.dart';

const speedTrackTextKeys = [
  'pageTitle',
  'goal',
  'tierBasic',
  'tierStandard',
  'tierAdvanced',
  'dragHint',
  'readout',
  'formula',
  'answerLabel',
  'answerHint',
  'submit',
  'tipTarget',
  'tipWrongValue',
  'tipWrongUnit',
  'tipMissingUnit',
  'tipUnparsable',
  'tipLowered',
  'solved',
  'lesson',
  'finished',
  'again',
  'explain',
  'loadError',
];

/// 同一档连续场景不得超过 3 个（0081 第④条）。
const speedTrackMaxSameTierRun = 3;

/// 一个测速场景。tier：0 基础、1 标准、2 提高。targetIndex：要求旗放到的计时点。
class SpeedScene {
  const SpeedScene({
    required this.id,
    required this.tier,
    required this.checkpoints,
    required this.targetIndex,
  });

  final String id;
  final int tier;
  final List<Checkpoint> checkpoints;
  final int targetIndex;

  double get targetS => checkpoints[targetIndex].s;
}

class SpeedTrackData implements TemplateData {
  const SpeedTrackData({
    required this.id,
    required this.texts,
    required this.scenes,
    required this.groupSize,
  });

  @override
  final String id;
  @override
  final Map<String, String> texts;
  final List<SpeedScene> scenes;
  final int groupSize;

  String text(String key, [Map<String, Object> args = const {}]) {
    var t = texts[key]!;
    args.forEach((k, v) => t = t.replaceAll('{$k}', '$v'));
    return t;
  }
}

SpeedTrackData parseSpeedTrackData(String source) {
  final root = jsonDecode(source);
  final texts = parseTexts(root, speedTrackTextKeys, 'speed_track');
  final raw = (root as Map)['scenes'];
  if (raw is! List || raw.isEmpty) {
    throw const FormatException('speed_track：缺少 scenes');
  }
  final scenes = <SpeedScene>[];
  for (final s in raw) {
    if (s is! Map) throw const FormatException('speed_track：scene 须为对象');
    final id = s['id'];
    final tier = s['tier'];
    final cps = s['checkpoints'];
    final target = s['targetIndex'];
    if (id is! String || tier is! int || tier < 0 || tier > 2) {
      throw const FormatException('speed_track：scene 的 id/tier 不合法');
    }
    if (cps is! List || target is! int) {
      throw FormatException('speed_track：scene $id 缺字段');
    }
    final list = <Checkpoint>[];
    for (final c in cps) {
      if (c is! List || c.length != 2 || c[0] is! num || c[1] is! num) {
        throw FormatException('speed_track：scene $id 计时点须为 [s,t]');
      }
      list.add(Checkpoint((c[0] as num).toDouble(), (c[1] as num).toDouble()));
    }
    if (!checkpointsValid(list)) {
      throw FormatException('speed_track：scene $id 计时点不合法');
    }
    if (target < 1 || target >= list.length) {
      throw FormatException('speed_track：scene $id targetIndex 越界');
    }
    scenes.add(
      SpeedScene(id: id, tier: tier, checkpoints: list, targetIndex: target),
    );
  }
  var run = 1;
  for (var i = 1; i < scenes.length; i++) {
    run = scenes[i].tier == scenes[i - 1].tier ? run + 1 : 1;
    if (run > speedTrackMaxSameTierRun) {
      throw const FormatException('speed_track：同一档连续超过 3 个');
    }
  }
  final group = root['groupSize'];
  return SpeedTrackData(
    id: (root['id'] as String?) ?? 'speed_track',
    texts: texts,
    scenes: scenes,
    groupSize: group is int && group > 0 ? group : 5,
  );
}
