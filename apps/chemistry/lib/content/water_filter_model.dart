import 'dart:convert';

import 'package:flutter/services.dart' show AssetBundle;

import 'chemistry_edition.dart';

/// 自制净水器试验（实践活动3）：学生自由选层、排顺序，倒入浑水后看水有多清、流得多快。
/// 课本只给任务，层的材料与效果是示意模拟，不是课本步骤。
String get waterFilterAssetPath =>
    chemistryAssetPath('data/chemistry_water_filter.json');

class WaterLayer {
  const WaterLayer({
    required this.id,
    required this.name,
    required this.desc,
    required this.bigOut,
    required this.fineOut,
    required this.colorOut,
    required this.flow,
    required this.clogBig,
    required this.clogFine,
  });
  final String id;
  final String name;
  final String desc;
  final double bigOut;
  final double fineOut;
  final double colorOut;
  final double flow;

  /// 进到本层时水里的大颗粒多于这个数就会堵住。
  final double clogBig;

  /// 进到本层时水里的细小颗粒多于这个数，吸附能力变差。
  final double clogFine;
}

class WaterFilterSpec {
  const WaterFilterSpec({
    required this.title,
    required this.knowledgePointId,
    required this.level,
    required this.big,
    required this.fine,
    required this.color,
    required this.passClarity,
    required this.passSpeed,
    required this.maxLayers,
    required this.layers,
    required this.explain,
  });
  final String title;
  final String knowledgePointId;
  final int level;
  final double big;
  final double fine;
  final double color;
  final int passClarity;
  final int passSpeed;
  final int maxLayers;
  final List<WaterLayer> layers;
  final String explain;
}

class LayerNote {
  const LayerNote(this.layer, this.text, this.bad);
  final WaterLayer layer;
  final String text;
  final bool bad;
}

class WaterRun {
  const WaterRun({
    required this.clarity,
    required this.speed,
    required this.notes,
    required this.passed,
    required this.advice,
  });

  /// 出水清澈度 0–100。
  final int clarity;

  /// 流速 0–100（相对没有任何层时）。
  final int speed;
  final List<LayerNote> notes;
  final bool passed;
  final String advice;
}

/// 按上到下的顺序让浑水依次流过各层。
WaterRun runWaterFilter(WaterFilterSpec s, List<WaterLayer> stack) {
  var big = s.big;
  var fine = s.fine;
  var color = s.color;
  var flow = 1.0;
  final notes = <LayerNote>[];
  for (final l in stack) {
    var f = l.flow;
    var colorOut = l.colorOut;
    var text = '';
    var bad = false;
    if (big > l.clogBig) {
      f *= 0.4;
      text = '大颗粒还很多，把${l.name}堵住了，水流得很慢。';
      bad = true;
    } else if (fine > l.clogFine && l.colorOut > 0) {
      colorOut *= 0.5;
      text = '细小颗粒糊在${l.name}表面，吸附色素的能力变差。';
      bad = true;
    } else if (l.colorOut > 0) {
      text = '吸附了大部分色素和异味。';
    } else if (l.fineOut >= 0.5) {
      text = '挡住了大部分细小颗粒。';
    } else {
      text = '挡住了大部分大颗粒。';
    }
    big *= 1 - l.bigOut;
    fine *= 1 - l.fineOut;
    color *= 1 - colorOut;
    flow *= f;
    notes.add(LayerNote(l, text, bad));
  }
  final turbid = (big + fine + color).clamp(0, 100);
  final clarity = (100 - turbid).round();
  final speed = (flow * 100).round();
  final passed = clarity >= s.passClarity && speed >= s.passSpeed;
  return WaterRun(
    clarity: clarity,
    speed: speed,
    notes: notes,
    passed: passed,
    advice: _advice(s, stack, big, fine, color, clarity, speed, passed),
  );
}

String _advice(
  WaterFilterSpec s,
  List<WaterLayer> stack,
  double big,
  double fine,
  double color,
  int clarity,
  int speed,
  bool passed,
) {
  if (passed) return '净水成功！水清了，流得也不算慢。不同的搭法只要分工合理都可以。';
  if (stack.isEmpty) return '还没放任何层，先选几层材料。';
  if (clarity >= s.passClarity && speed < s.passSpeed) {
    return '水够清了，但流得太慢。检查有没有堵住的层，把挡大颗粒的材料放在前面。';
  }
  if (color > 5) {
    if (stack.any((l) => l.colorOut > 0)) {
      return '水里的色素没吸附干净，细小颗粒糊住了吸附层：把挡颗粒的材料放在吸附层前面再试。';
    }
    return '水还带黄色、有异味，试试加一层能吸附色素的材料。';
  }
  if (big > 8) return '水里还有较多大颗粒，试试在最上面加一层缝隙大的材料。';
  if (fine > 8) return '水里还有细小颗粒，试试加一层缝隙小的材料。';
  if (stack.length == 1) {
    return '只有一层，大小颗粒和色素没法都处理：再加几层分工不同的材料试试。';
  }
  return '再调整一下层的搭配或顺序，试试看。';
}

WaterFilterSpec parseWaterFilter(String source) {
  final m = jsonDecode(source) as Map;
  final w = m['water'] as Map;
  final raw = m['layers'];
  if (raw is! List || raw.length < 2) {
    throw const FormatException('净水器：layers 至少 2 层');
  }
  final ids = <String>{};
  final layers = <WaterLayer>[];
  for (final r in raw) {
    final l = r as Map;
    final id = l['id'];
    if (id is! String || !ids.add(id)) {
      throw FormatException('净水器：id 缺失或重复 $id');
    }
    layers.add(
      WaterLayer(
        id: id,
        name: l['name'] as String,
        desc: l['desc'] as String,
        bigOut: (l['bigOut'] as num).toDouble(),
        fineOut: (l['fineOut'] as num).toDouble(),
        colorOut: (l['colorOut'] as num).toDouble(),
        flow: (l['flow'] as num).toDouble(),
        clogBig: (l['clogBig'] as num).toDouble(),
        clogFine: ((l['clogFine'] ?? 99) as num).toDouble(),
      ),
    );
  }
  return WaterFilterSpec(
    title: m['title'] as String,
    knowledgePointId: m['knowledgePointId'] as String,
    level: m['level'] as int,
    big: (w['big'] as num).toDouble(),
    fine: (w['fine'] as num).toDouble(),
    color: (w['color'] as num).toDouble(),
    passClarity: m['passClarity'] as int,
    passSpeed: m['passSpeed'] as int,
    maxLayers: m['maxLayers'] as int,
    layers: layers,
    explain: m['explain'] as String,
  );
}

Future<WaterFilterSpec> loadWaterFilter(AssetBundle bundle) async =>
    parseWaterFilter(await bundle.loadString(waterFilterAssetPath));
