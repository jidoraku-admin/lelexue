// T3 量具读数台：数据解析。文案放数据文件 texts，缺键抛 FormatException。
import 'dart:convert';

import '../template_common.dart';
import 't3_gauge.dart';

const t3TextKeys = [
  'pageTitle',
  'goal',
  'tierBasic',
  'tierStandard',
  'tierAdvanced',
  'dragHint',
  'startLine',
  'zoomOn',
  'zoomOff',
  'baseLabel',
  'estimateLabel',
  'readout',
  'submit',
  'tipBetween',
  'tipOffset',
  'tipLowered',
  'solved',
  'lesson',
  'finished',
  'again',
  'explain',
  'loadError',
];

/// 一个读数场景。tier：0 基础、1 标准、2 提高。
class T3Scene {
  const T3Scene({
    required this.id,
    required this.tier,
    required this.gauge,
    required this.objStart,
    required this.objLength,
  });

  final String id;
  final int tier;
  final GaugeSpec gauge;
  final double objStart;
  final double objLength;
}

class T3Data implements TemplateData {
  const T3Data({
    required this.id,
    required this.texts,
    required this.scenes,
    required this.groupSize,
  });

  @override
  final String id;
  @override
  final Map<String, String> texts;

  /// 已按 order 排好。
  final List<T3Scene> scenes;

  /// 一组场景数（约 5 分钟）。
  final int groupSize;

  /// 取文案并代入占位符（花括号包名字）。
  String text(String key, [Map<String, Object> args = const {}]) {
    var t = texts[key]!;
    args.forEach((k, v) => t = t.replaceAll('{$k}', '$v'));
    return t;
  }
}

/// 同一档连续场景不得超过 3 个（0081 第④条）。
const t3MaxSameTierRun = 3;

T3Data parseT3Data(String source) {
  final root = jsonDecode(source);
  final texts = parseTexts(root, t3TextKeys, 't3_gauge');
  final raw = (root as Map)['scenes'];
  if (raw is! List || raw.isEmpty) {
    throw const FormatException('t3_gauge：缺少 scenes');
  }
  final scenes = <T3Scene>[];
  for (final s in raw) {
    if (s is! Map) throw const FormatException('t3_gauge：scene 须为对象');
    final id = s['id'];
    final tier = s['tier'];
    final gauge = s['gauge'];
    final start = s['objStart'];
    final length = s['objLength'];
    if (id is! String || tier is! int || tier < 0 || tier > 2) {
      throw const FormatException('t3_gauge：scene 的 id/tier 不合法');
    }
    if (gauge is! Map || start is! num || length is! num) {
      throw FormatException('t3_gauge：scene $id 缺字段');
    }
    final g = parseGaugeSpec(Map<String, dynamic>.from(gauge));
    if (start < g.min || length <= 0 || start + length > g.max) {
      throw FormatException('t3_gauge：scene $id 物体超出量程');
    }
    scenes.add(
      T3Scene(
        id: id,
        tier: tier,
        gauge: g,
        objStart: start.toDouble(),
        objLength: length.toDouble(),
      ),
    );
  }
  var run = 1;
  for (var i = 1; i < scenes.length; i++) {
    run = scenes[i].tier == scenes[i - 1].tier ? run + 1 : 1;
    if (run > t3MaxSameTierRun) {
      throw FormatException('t3_gauge：同一档连续超过 $t3MaxSameTierRun 个');
    }
  }
  final group = root['groupSize'];
  return T3Data(
    id: (root['id'] as String?) ?? 't3_gauge',
    texts: texts,
    scenes: scenes,
    groupSize: group is int && group > 0 ? group : 5,
  );
}
