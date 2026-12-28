import 'dart:convert';

import 'package:flutter/services.dart' show AssetBundle;

import 'chemistry_edition.dart';

/// 两个跨学科实践活动的试验数据：微型空气质量检测站（第二单元）、原子模型检验（第三单元）。
/// 课本只给任务，没有数据；读数与结论为示意，不是课本数据。
String get airStationAssetPath =>
    chemistryAssetPath('data/chemistry_air_station.json');
String get atomModelAssetPath =>
    chemistryAssetPath('data/chemistry_atom_model.json');

class StationSensor {
  const StationSensor(this.id, this.name, this.detects, this.desc);
  final String id;
  final String name;
  final String? detects;
  final String desc;
}

class StationSite {
  const StationSite(this.id, this.name, this.levels);
  final String id;
  final String name;
  final Map<String, String> levels;
}

class AirStationSpec {
  const AirStationSpec({
    required this.title,
    required this.knowledgePointId,
    required this.level,
    required this.scenario,
    required this.pollutants,
    required this.sensors,
    required this.chainAnswer,
    required this.chainParts,
    required this.chainHint,
    required this.sites,
    required this.evalQuestion,
    required this.evalAnswerSite,
    required this.explain,
  });
  final String title;
  final String knowledgePointId;
  final int level;
  final String scenario;
  final Map<String, String> pollutants;
  final List<StationSensor> sensors;
  final List<String> chainAnswer;
  final List<String> chainParts;
  final String chainHint;
  final List<StationSite> sites;
  final String evalQuestion;
  final String evalAnswerSite;
  final String explain;
}

/// 一次试测的结果：缺传感器、接线不对都测不出，并说明原因。
class StationReading {
  const StationReading(this.ok, this.lines);
  final bool ok;
  final List<String> lines;
}

StationReading readStation(
  AirStationSpec s,
  Set<String> chosen,
  List<String?> chain,
  StationSite site,
) {
  final rightChain =
      chain.length == s.chainAnswer.length &&
      [for (var i = 0; i < chain.length; i++) chain[i] == s.chainAnswer[i]]
          .every((e) => e);
  if (chosen.isEmpty) {
    return const StationReading(false, ['还没选传感器，什么也测不到。']);
  }
  if (!rightChain) {
    return StationReading(false, ['连接顺序不对，数据传不到屏幕上。${s.chainHint}']);
  }
  final lines = <String>[];
  var useful = false;
  for (final sensor in s.sensors.where((e) => chosen.contains(e.id))) {
    final d = sensor.detects;
    if (d == null) {
      lines.add('${sensor.name}：只显示温度，看不出污染物。');
    } else {
      useful = true;
      lines.add('${s.pollutants[d]}：${site.levels[d]}（示意）');
    }
  }
  return StationReading(useful, lines);
}

AirStationSpec parseAirStation(String source) {
  final m = jsonDecode(source) as Map;
  return AirStationSpec(
    title: m['title'] as String,
    knowledgePointId: m['knowledgePointId'] as String,
    level: m['level'] as int,
    scenario: m['scenario'] as String,
    pollutants: {
      for (final p in m['pollutants'] as List)
        (p as Map)['id'] as String: p['name'] as String,
    },
    sensors: [
      for (final r in m['sensors'] as List)
        StationSensor(
          (r as Map)['id'] as String,
          r['name'] as String,
          r['detects'] as String?,
          r['desc'] as String,
        ),
    ],
    chainAnswer: [for (final e in m['chainAnswer'] as List) e as String],
    chainParts: [for (final e in m['chainParts'] as List) e as String],
    chainHint: m['chainHint'] as String,
    sites: [
      for (final r in m['sites'] as List)
        StationSite((r as Map)['id'] as String, r['name'] as String, {
          for (final e in (r['levels'] as Map).entries)
            e.key as String: e.value as String,
        }),
    ],
    evalQuestion: m['evalQuestion'] as String,
    evalAnswerSite: m['evalAnswerSite'] as String,
    explain: m['explain'] as String,
  );
}

Future<AirStationSpec> loadAirStation(AssetBundle b) async =>
    parseAirStation(await b.loadString(airStationAssetPath));

class AtomModelDef {
  const AtomModelDef(this.id, this.name, this.desc);
  final String id;
  final String name;
  final String desc;
}

class AtomPhenomenon {
  const AtomPhenomenon(this.id, this.name, this.desc, this.explains, this.why);
  final String id;
  final String name;
  final String desc;
  final Map<String, bool> explains;
  final Map<String, String> why;
}

class AtomModelSpec {
  const AtomModelSpec({
    required this.title,
    required this.knowledgePointId,
    required this.level,
    required this.models,
    required this.phenomena,
    required this.finalModel,
    required this.explain,
  });
  final String title;
  final String knowledgePointId;
  final int level;
  final List<AtomModelDef> models;
  final List<AtomPhenomenon> phenomena;
  final String finalModel;
  final String explain;
}

AtomModelSpec parseAtomModel(String source) {
  final m = jsonDecode(source) as Map;
  return AtomModelSpec(
    title: m['title'] as String,
    knowledgePointId: m['knowledgePointId'] as String,
    level: m['level'] as int,
    models: [
      for (final r in m['models'] as List)
        AtomModelDef(
          (r as Map)['id'] as String,
          r['name'] as String,
          r['desc'] as String,
        ),
    ],
    phenomena: [
      for (final r in m['phenomena'] as List)
        AtomPhenomenon(
          (r as Map)['id'] as String,
          r['name'] as String,
          r['desc'] as String,
          {
            for (final e in (r['explains'] as Map).entries)
              e.key as String: e.value as bool,
          },
          {
            for (final e in (r['why'] as Map).entries)
              e.key as String: e.value as String,
          },
        ),
    ],
    finalModel: m['finalModel'] as String,
    explain: m['explain'] as String,
  );
}

Future<AtomModelSpec> loadAtomModel(AssetBundle b) async =>
    parseAtomModel(await b.loadString(atomModelAssetPath));
