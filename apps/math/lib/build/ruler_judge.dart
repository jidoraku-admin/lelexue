// 第 3 单元 R3a「刻度尺量长度」判定与题目模型（MA-61；要求页 r03-ruler-and-balance.md）。
// 长度一律以毫米为基准存；厘米、分米只是显示单位，换算靠 [rulerUnitMm] 常量表，页面不写死倍数。
// 反馈只给「长了／短了」方向，不给数值。
import 'dart:convert';

import '../catalog/kp_id.dart';

const Map<String, int> rulerUnitMm = {'mm': 1, 'cm': 10, 'dm': 100};
const Map<String, String> rulerUnitName = {
  'mm': '毫米',
  'cm': '厘米',
  'dm': '分米',
};
const int rulerDefaultGroupSize = 5;

/// 标记点相对物体的位置：标记偏长、偏短、对准。
enum RulerMark { tooLong, tooShort, onTarget }

class RulerItem {
  const RulerItem({
    required this.id,
    required this.knowledgePointId,
    required this.prompt,
    required this.objectName,
    required this.objectMm,
    required this.rulerMm,
    required this.allowedUnits,
    this.tolerance = 0,
    this.hint,
  });
  final String id;
  final String knowledgePointId;
  final String prompt;
  final String objectName;
  final int objectMm;

  /// 尺子总长（毫米）。
  final int rulerMm;
  final List<String> allowedUnits;

  /// 允许误差（毫米）。
  final int tolerance;
  final String? hint;
}

class RulerResult {
  const RulerResult({required this.correct, required this.mark});
  final bool correct;
  final RulerMark mark;
}

/// [markedMm] 为学生拖到的端点位置（毫米）；超出尺子范围、或停在 0 一律判错。
RulerResult judgeRuler(RulerItem item, int markedMm) {
  final diff = markedMm - item.objectMm;
  final on = diff.abs() <= item.tolerance;
  final inRange = markedMm > 0 && markedMm <= item.rulerMm;
  return RulerResult(
    correct: on && inRange,
    mark: on
        ? RulerMark.onTarget
        : (diff > 0 ? RulerMark.tooLong : RulerMark.tooShort),
  );
}

/// 把毫米写成 [unit] 下的读数，如 85 毫米 →「8.5 厘米」。
String rulerReading(int mm, String unit) {
  final u = rulerUnitMm[unit] ?? 1;
  final name = rulerUnitName[unit] ?? unit;
  if (mm % u == 0) return '${mm ~/ u} $name';
  return '${(mm / u).toStringAsFixed(1)} $name';
}

List<RulerItem> parseRulerItems(String source) {
  final decoded = jsonDecode(source);
  if (decoded is! Map<String, dynamic> || decoded['items'] is! List) {
    throw const FormatException('根节点须含 items 数组');
  }
  final items = <RulerItem>[];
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
    if (e['itemType'] != 'math.build' || e['variant'] != 'measure_length') {
      throw FormatException(
        '$id：itemType 须为 math.build，variant 须为 measure_length',
      );
    }
    if (!seen.add(id)) throw FormatException('$id：id 重复');
    if (!isValidKnowledgePointId(kp)) {
      throw FormatException('$id：knowledgePoint 格式不合法');
    }
    final mm = e['objectMm'];
    final ruler = e['rulerMm'];
    if (mm is! int || mm <= 0) throw FormatException('$id：objectMm 须为正整数');
    if (ruler is! int || ruler < mm) {
      throw FormatException('$id：rulerMm 须为不小于 objectMm 的整数');
    }
    final units = e['allowedUnits'];
    if (units is! List ||
        units.isEmpty ||
        units.any((u) => u is! String || !rulerUnitMm.containsKey(u))) {
      throw FormatException('$id：allowedUnits 须为 mm/cm/dm 的非空数组');
    }
    final tol = e['tolerance'] ?? 0;
    if (tol is! int || tol < 0) {
      throw FormatException('$id：tolerance 须为非负整数');
    }
    items.add(
      RulerItem(
        id: id,
        knowledgePointId: kp,
        prompt: prompt,
        objectName: name,
        objectMm: mm,
        rulerMm: ruler,
        allowedUnits: units.cast<String>(),
        tolerance: tol,
        hint: e['hint'] as String?,
      ),
    );
  }
  if (items.isEmpty) throw const FormatException('items 不能为空');
  return items;
}

int parseRulerGroupSize(String source) {
  final g = (jsonDecode(source) as Map<String, dynamic>)['groupSize'];
  if (g == null) return rulerDefaultGroupSize;
  if (g is! int || g <= 0) throw const FormatException('groupSize 须为正整数');
  return g;
}
