// R3 赛道测速场：数据解析。文案放数据文件 texts，缺键抛 FormatException。
import 'dart:convert';

import '../../core/speed_answer.dart';
import '../template_common.dart';

const speedTrackTextKeys = [
  'pageTitle',
  'goal',
  'tierBasic',
  'tierStandard',
  'tierAdvanced',
  'dragHint',
  'measured',
  'measuredWait',
  'answerLabel',
  'unitMps',
  'unitKmh',
  'askMps',
  'askKmh',
  'submit',
  'tipFlag',
  'tipValue',
  'tipUnit',
  'tipLowered',
  'solved',
  'lesson',
  'finished',
  'again',
  'explain',
  'loadError',
];

/// 一个测速场景。tier：0 基础、1 标准、2 提高。
class SpeedTrackScene {
  const SpeedTrackScene({
    required this.id,
    required this.tier,
    required this.trackLength,
    required this.speed,
    required this.askUnit,
  });

  final String id;
  final int tier;

  /// 赛道总长（m）。
  final double trackLength;

  /// 小车匀速（m/s）。
  final double speed;

  /// 要求用哪个单位作答。
  final SpeedUnit askUnit;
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
  final List<SpeedTrackScene> scenes;
  final int groupSize;

  String text(String key, [Map<String, Object> args = const {}]) {
    var t = texts[key]!;
    args.forEach((k, v) => t = t.replaceAll('{$k}', '$v'));
    return t;
  }
}

/// 同一档连续场景不得超过 3 个（0081 第④条）。
const speedTrackMaxSameTierRun = 3;

SpeedTrackData parseSpeedTrackData(String source) {
  final root = jsonDecode(source);
  final texts = parseTexts(root, speedTrackTextKeys, 'speed_track');
  final raw = (root as Map)['scenes'];
  if (raw is! List || raw.isEmpty) {
    throw const FormatException('speed_track：缺少 scenes');
  }
  final scenes = <SpeedTrackScene>[];
  for (final s in raw) {
    if (s is! Map) throw const FormatException('speed_track：scene 须为对象');
    final id = s['id'];
    final tier = s['tier'];
    final len = s['trackLength'];
    final speed = s['speed'];
    final ask = s['askUnit'];
    if (id is! String || tier is! int || tier < 0 || tier > 2) {
      throw const FormatException('speed_track：scene 的 id/tier 不合法');
    }
    if (len is! num || speed is! num || len < 2 || speed <= 0) {
      throw FormatException('speed_track：scene $id 的路程或速度不合法');
    }
    if (ask != 'mps' && ask != 'kmh') {
      throw FormatException('speed_track：scene $id 的 askUnit 须为 mps/kmh');
    }
    scenes.add(
      SpeedTrackScene(
        id: id,
        tier: tier,
        trackLength: len.toDouble(),
        speed: speed.toDouble(),
        askUnit: ask == 'mps'
            ? SpeedUnit.metersPerSecond
            : SpeedUnit.kilometersPerHour,
      ),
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
