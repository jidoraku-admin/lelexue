// R7 三态传送带：纯逻辑与数据解析（无界面依赖，PH-IN-39）。原创内容。
import 'dart:convert';

import '../template_common.dart';

enum Matter { solid, liquid, gas }

enum StateCard { heat, cool }

/// 出牌后的下一态；不可走返回 null。
/// [direct] 为真：该物质固↔气直达（升华/凝华），不经过液态，液态无路径。
Matter? nextState(Matter m, StateCard c, {required bool direct}) {
  if (direct) {
    if (m == Matter.solid && c == StateCard.heat) return Matter.gas;
    if (m == Matter.gas && c == StateCard.cool) return Matter.solid;
    return null;
  }
  if (c == StateCard.heat) {
    if (m == Matter.solid) return Matter.liquid;
    if (m == Matter.liquid) return Matter.gas;
  } else {
    if (m == Matter.gas) return Matter.liquid;
    if (m == Matter.liquid) return Matter.solid;
  }
  return null;
}

/// 物态变化名称；同态抛 ArgumentError。
String changeName(Matter from, Matter to) {
  if (from == to) throw ArgumentError('无此物态变化：$from → $to');
  const names = {
    'solid-liquid': '熔化',
    'liquid-solid': '凝固',
    'liquid-gas': '汽化',
    'gas-liquid': '液化',
    'solid-gas': '升华',
    'gas-solid': '凝华',
  };
  return names['${from.name}-${to.name}']!;
}

/// 该变化是否吸热（物态向「更散」的方向走为吸热）。
bool absorbsHeat(Matter from, Matter to) {
  if (from == to) throw ArgumentError('同态');
  return to.index > from.index;
}

/// 可否在 [maxSteps] 步内从 [from] 走到 [to]（逐层展开）。
bool reachable(Matter from, Matter to, int maxSteps, bool direct) {
  var frontier = <Matter>{from};
  for (var i = 0; i <= maxSteps; i++) {
    if (frontier.contains(to)) return true;
    final next = <Matter>{};
    for (final m in frontier) {
      for (final c in StateCard.values) {
        final n = nextState(m, c, direct: direct);
        if (n != null) next.add(n);
      }
    }
    frontier = next;
  }
  return false;
}

Matter _matterOf(Object? v, String label) {
  for (final m in Matter.values) {
    if (m.name == v) return m;
  }
  throw FormatException('state_conveyor：$label 须为 solid/liquid/gas');
}

const stateConveyorTextKeys = [
  'pageTitle',
  'goal',
  'tierBasic',
  'tierStandard',
  'tierAdvanced',
  'stepsLeft',
  'targetLabel',
  'heat',
  'cool',
  'undo',
  'stateSolid',
  'stateLiquid',
  'stateGas',
  'changeLine',
  'absorb',
  'release',
  'noPath',
  'outOfSteps',
  'lowered',
  'solved',
  'lesson',
  'finished',
  'again',
  'next',
  'explain',
  'loadError',
];

const stateConveyorMaxSameTargetRun = 3;

class StateScene {
  const StateScene({
    required this.id,
    required this.tier,
    required this.start,
    required this.target,
    required this.maxSteps,
    required this.direct,
    required this.material,
    required this.explain,
  });

  final String id;
  final int tier;
  final Matter start;
  final Matter target;
  final int maxSteps;
  final bool direct;
  final String material;
  final String explain;
}

class StateConveyorData implements TemplateData {
  const StateConveyorData({
    required this.id,
    required this.texts,
    required this.scenes,
    required this.groupSize,
  });

  @override
  final String id;
  @override
  final Map<String, String> texts;
  final List<StateScene> scenes;
  final int groupSize;

  String text(String key, [Map<String, Object> args = const {}]) {
    var t = texts[key]!;
    args.forEach((k, v) => t = t.replaceAll('{$k}', '$v'));
    return t;
  }
}

StateConveyorData parseStateConveyorData(String source) {
  final root = jsonDecode(source);
  final texts = parseTexts(root, stateConveyorTextKeys, 'state_conveyor');
  final raw = (root as Map)['scenes'];
  if (raw is! List || raw.isEmpty) {
    throw const FormatException('state_conveyor：缺少 scenes');
  }
  final scenes = <StateScene>[];
  for (final s in raw) {
    if (s is! Map) throw const FormatException('state_conveyor：scene 须为对象');
    final id = s['id'];
    final tier = s['tier'];
    final maxSteps = s['maxSteps'];
    final direct = s['direct'];
    final material = s['material'];
    if (id is! String || tier is! int || tier < 0 || tier > 2) {
      throw const FormatException('state_conveyor：scene 的 id/tier 不合法');
    }
    if (maxSteps is! int || maxSteps < 1 || direct is! bool) {
      throw FormatException('state_conveyor：scene $id 的 maxSteps/direct 不合法');
    }
    if (material is! String || material.isEmpty) {
      throw FormatException('state_conveyor：scene $id 缺少 material');
    }
    final start = _matterOf(s['start'], 'start');
    final target = _matterOf(s['target'], 'target');
    if (start == target) {
      throw FormatException('state_conveyor：scene $id 起点即目标');
    }
    if (!reachable(start, target, maxSteps, direct)) {
      throw FormatException('state_conveyor：scene $id 步数内不可达');
    }
    scenes.add(
      StateScene(
        id: id,
        tier: tier,
        start: start,
        target: target,
        maxSteps: maxSteps,
        direct: direct,
        material: material,
        explain: (s['explain'] as String?) ?? '',
      ),
    );
  }
  var run = 1;
  for (var i = 1; i < scenes.length; i++) {
    run = scenes[i].target == scenes[i - 1].target ? run + 1 : 1;
    if (run > stateConveyorMaxSameTargetRun) {
      throw const FormatException('state_conveyor：同一目标连续超过 3 个');
    }
  }
  final group = root['groupSize'];
  return StateConveyorData(
    id: (root['id'] as String?) ?? 'state_conveyor',
    texts: texts,
    scenes: scenes,
    groupSize: group is int && group > 0 ? group : 5,
  );
}
