// 第 3 单元 R3b「天平称重」判定与题目模型（MA-61；要求页 apps/math/docs/round2/briefs/r03-ruler-and-balance.md）。
// 物体质量与砝码档位一律以「克」为基准存；千克、吨只是显示单位，换算靠 [massUnitG] 常量表，页面不写死倍数。
// 判定只看砝码总质量与物体质量之差是否在 tolerance 内；偏差只给「重了／轻了」方向，不给数值。
import 'dart:convert';

import '../catalog/kp_id.dart';

/// 显示单位对应的克数。
const Map<String, int> massUnitG = {'g': 1, 'kg': 1000, 't': 1000000};

/// 托盘上砝码个数上限。
const int measureMaxPieces = 12;
const int measureDefaultGroupSize = 5;

/// 倾斜方向：物体重（倾向物体一侧）、砝码重、平衡。
enum BalanceTilt { objectHeavier, weightsHeavier, level }

class MassItem {
  const MassItem({
    required this.id,
    required this.knowledgePointId,
    required this.prompt,
    required this.objectName,
    required this.objectG,
    required this.weightSteps,
    this.tolerance = 0,
    this.hint,
  });

  final String id;
  final String knowledgePointId;
  final String prompt;
  final String objectName;

  /// 物体质量（克）。
  final int objectG;

  /// 可用砝码档位（克），从小到大不重复。
  final List<int> weightSteps;

  /// 允许误差（克）；0 表示必须精确相等。
  final int tolerance;
  final String? hint;
}

class MassResult {
  const MassResult({
    required this.correct,
    required this.totalG,
    required this.tilt,
  });
  final bool correct;

  /// 托盘上砝码总质量（克）；只用于方向提示，不显示目标值。
  final int totalG;
  final BalanceTilt tilt;
}

/// 把克数写成学生读得懂的字样：整千克写千克，否则写克。
String massLabel(int grams) {
  final kg = massUnitG['kg']!;
  if (grams >= kg && grams % kg == 0) return '${grams ~/ kg} 千克';
  return '$grams 克';
}

/// [weights] 为托盘上的砝码（克）。出现题目没给的档位、或超过个数上限，一律判错。
MassResult judgeMass(MassItem item, List<int> weights) {
  var total = 0;
  var legal = weights.length <= measureMaxPieces;
  for (final w in weights) {
    if (!item.weightSteps.contains(w)) {
      legal = false;
      continue;
    }
    total += w;
  }
  final diff = total - item.objectG;
  final level = diff.abs() <= item.tolerance;
  return MassResult(
    correct: legal && weights.isNotEmpty && level,
    totalG: total,
    tilt: level
        ? BalanceTilt.level
        : (diff < 0 ? BalanceTilt.objectHeavier : BalanceTilt.weightsHeavier),
  );
}

/// 解析 math-g3-unit03-measure-items.json。格式不合法抛 [FormatException]。
List<MassItem> parseMassItems(String source) {
  final decoded = jsonDecode(source);
  if (decoded is! Map<String, dynamic> || decoded['items'] is! List) {
    throw const FormatException('根节点须含 items 数组');
  }
  final items = <MassItem>[];
  final seen = <String>{};
  for (final e in decoded['items'] as List) {
    if (e is! Map<String, dynamic>) {
      throw const FormatException('每个 item 必须是对象');
    }
    final id = e['id'];
    final kp = e['knowledgePoint'];
    final prompt = e['prompt'];
    final name = e['objectName'];
    if (id is! String ||
        kp is! String ||
        prompt is! String ||
        name is! String) {
      throw const FormatException(
        'id、knowledgePoint、prompt、objectName 必须是字符串',
      );
    }
    if (e['itemType'] != 'math.build' || e['variant'] != 'measure_mass') {
      throw FormatException(
        '$id：itemType 须为 math.build，variant 须为 measure_mass',
      );
    }
    if (!seen.add(id)) throw FormatException('$id：id 重复');
    if (!isValidKnowledgePointId(kp)) {
      throw FormatException('$id：knowledgePoint 格式不合法');
    }
    final grams = e['objectG'];
    if (grams is! int || grams <= 0) {
      throw FormatException('$id：objectG 须为正整数');
    }
    final steps = e['weightSteps'];
    if (steps is! List ||
        steps.isEmpty ||
        steps.any((s) => s is! int || s <= 0)) {
      throw FormatException('$id：weightSteps 须为正整数的非空数组');
    }
    final ws = steps.cast<int>().toList()..sort();
    if (ws.toSet().length != ws.length) {
      throw FormatException('$id：weightSteps 不能重复');
    }
    final tol = e['tolerance'] ?? 0;
    if (tol is! int || tol < 0) {
      throw FormatException('$id：tolerance 须为非负整数');
    }
    if (!_reachable(grams, ws, tol)) {
      throw FormatException('$id：在 $measureMaxPieces 个砝码内无法称出目标质量');
    }
    items.add(
      MassItem(
        id: id,
        knowledgePointId: kp,
        prompt: prompt,
        objectName: name,
        objectG: grams,
        weightSteps: ws,
        tolerance: tol,
        hint: e['hint'] as String?,
      ),
    );
  }
  if (items.isEmpty) throw const FormatException('items 不能为空');
  return items;
}

/// 根节点 groupSize；缺省 5。
int parseMassGroupSize(String source) {
  final g = (jsonDecode(source) as Map<String, dynamic>)['groupSize'];
  if (g == null) return measureDefaultGroupSize;
  if (g is! int || g <= 0) throw const FormatException('groupSize 须为正整数');
  return g;
}

/// 目标（±误差）能否在个数上限内用档位凑出（同一档位可重复使用）。
bool _reachable(int target, List<int> steps, int tol) {
  final lo = target - tol;
  final hi = target + tol;
  var sums = <int>{0};
  for (var n = 0; n < measureMaxPieces; n++) {
    final next = <int>{};
    for (final s in sums) {
      for (final w in steps) {
        final t = s + w;
        if (t > hi) continue;
        if (t >= lo) return true;
        next.add(t);
      }
    }
    if (next.isEmpty) return false;
    sums = next;
  }
  return false;
}
