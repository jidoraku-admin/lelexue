import 'dart:convert';

import 'package:flutter/services.dart' show AssetBundle;

import 'chemistry_edition.dart';
import 'experiment_models.dart';

/// C-R3 现象播放的数据（纯 Dart）。新课只填 JSON：每个 phenomenonKey 对应一组场景。
String get phenomenaAssetPath =>
    chemistryAssetPath('data/chemistry_phenomena.json');

class PhenomenonFrame {
  const PhenomenonFrame({
    required this.at,
    required this.caption,
    required this.layers,
    this.look,
  });
  final int at;

  /// 实验台画面参数（C-IN-108 统一模板）：器材、液体、火焰等；缺省时退回旧的图层示意。
  final Map<String, Object?>? look;

  /// 字幕（必填，颜色之外靠文字传达）。
  final String caption;

  /// 画面层（示意文字，不示危险画面）。
  final List<String> layers;
}

class PhenomenonScene {
  const PhenomenonScene({required this.key, required this.scenes});
  final String key;
  final List<PhenomenonFrame> scenes;
}

const _dangerous = ['爆炸', '喷溅', '飞溅', '直视强光'];

Map<String, PhenomenonScene> parsePhenomenonScenes(String raw) {
  final Object? root;
  try {
    root = jsonDecode(raw);
  } on FormatException catch (e) {
    throw FormatException('现象场景不是合法 JSON：${e.message}');
  }
  if (root is! Map || root['scenes'] is! Map) {
    throw const FormatException('现象场景缺少 scenes');
  }
  final out = <String, PhenomenonScene>{};
  (root['scenes'] as Map).forEach((k, v) {
    if (k is! String || k.isEmpty) throw const FormatException('场景键非法');
    if (v is! List || v.isEmpty) throw FormatException('$k 场景不能为空');
    final frames = <PhenomenonFrame>[];
    for (final f in v) {
      if (f is! Map) throw FormatException('$k 场景项须为对象');
      final cap = f['caption'];
      if (cap is! String || cap.trim().isEmpty) {
        throw FormatException('$k 场景缺少字幕');
      }
      final layers = f['layers'];
      if (layers is! List || layers.any((e) => e is! String)) {
        throw FormatException('$k 场景 layers 须为字符串数组');
      }
      final text = '$cap${layers.join()}';
      for (final w in _dangerous) {
        if (text.contains(w)) throw FormatException('$k 场景含危险画面词：$w');
      }
      frames.add(
        PhenomenonFrame(
          at: (f['at'] as num?)?.toInt() ?? frames.length,
          caption: cap,
          layers: layers.cast<String>(),
          look: f['look'] is Map
              ? Map<String, Object?>.from(f['look'] as Map)
              : null,
        ),
      );
    }
    out[k] = PhenomenonScene(key: k, scenes: frames);
  });
  return out;
}

/// 每个预测题的 phenomenonKey 都要有场景，缺失抛 [FormatException]。
void validatePhenomenaCover(
  Iterable<PredictionExperiment> predictions,
  Map<String, PhenomenonScene> scenes,
) {
  for (final p in predictions) {
    if (!scenes.containsKey(p.phenomenonKey)) {
      throw FormatException('${p.id} 缺少现象场景：${p.phenomenonKey}');
    }
  }
}

Future<Map<String, PhenomenonScene>> loadPhenomenonScenes(
  AssetBundle bundle,
) async => parsePhenomenonScenes(await bundle.loadString(phenomenaAssetPath));
