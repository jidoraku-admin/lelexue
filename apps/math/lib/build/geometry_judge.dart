// 第 5 单元 R4a「线的延伸」判定与题目模型（MA-61；要求页 r04-line-and-angle.md）。
// 学生点按线段两端的手柄：停在端点，或向外无限延伸，拼出目标线型。
// 判定只比数据：线段＝两端都停住；射线＝仅 rayDirection 那一端延伸；直线＝两端都延伸。
// 反馈只说方向（哪一端要再想想），不说答案线型。
import 'dart:convert';

import '../catalog/kp_id.dart';

const int geometryDefaultGroupSize = 5;

enum LineKind { segment, ray, line }

enum LineEnd { left, right }

const Map<String, LineKind> _kindByName = {
  'segment': LineKind.segment,
  'ray': LineKind.ray,
  'line': LineKind.line,
};

const Map<LineKind, String> lineKindName = {
  LineKind.segment: '线段',
  LineKind.ray: '射线',
  LineKind.line: '直线',
};

class GeometryItem {
  const GeometryItem({
    required this.id,
    required this.knowledgePointId,
    required this.prompt,
    required this.targetKind,
    this.rayDirection,
    this.hint,
  });
  final String id;
  final String knowledgePointId;
  final String prompt;
  final LineKind targetKind;

  /// 目标为射线时，哪一端延伸。
  final LineEnd? rayDirection;
  final String? hint;
}

class GeometryResult {
  const GeometryResult({
    required this.correct,
    required this.leftWrong,
    required this.rightWrong,
  });
  final bool correct;

  /// 该端的状态与目标不符。
  final bool leftWrong;
  final bool rightWrong;
}

/// 目标下某一端是否应当延伸。
bool _shouldExtend(GeometryItem item, LineEnd end) {
  switch (item.targetKind) {
    case LineKind.segment:
      return false;
    case LineKind.line:
      return true;
    case LineKind.ray:
      return item.rayDirection == end;
  }
}

GeometryResult judgeGeometry(
  GeometryItem item, {
  required bool leftExtended,
  required bool rightExtended,
}) {
  final lw = leftExtended != _shouldExtend(item, LineEnd.left);
  final rw = rightExtended != _shouldExtend(item, LineEnd.right);
  return GeometryResult(correct: !lw && !rw, leftWrong: lw, rightWrong: rw);
}

/// 学生当前摆出来的线型（画面上的名称标签用）。
LineKind currentLineKind({
  required bool leftExtended,
  required bool rightExtended,
}) {
  if (leftExtended && rightExtended) return LineKind.line;
  if (leftExtended || rightExtended) return LineKind.ray;
  return LineKind.segment;
}

List<GeometryItem> parseGeometryItems(String source) {
  final decoded = jsonDecode(source);
  if (decoded is! Map<String, dynamic> || decoded['items'] is! List) {
    throw const FormatException('根节点须含 items 数组');
  }
  final items = <GeometryItem>[];
  final seen = <String>{};
  for (final e in decoded['items'] as List) {
    if (e is! Map<String, dynamic>) {
      throw const FormatException('每个 item 必须是对象');
    }
    final id = e['id'];
    final kp = e['knowledgePoint'];
    final prompt = e['prompt'];
    if (id is! String || kp is! String || prompt is! String) {
      throw const FormatException('id、knowledgePoint、prompt 必须是字符串');
    }
    if (e['itemType'] != 'math.build' || e['variant'] != 'extend') {
      throw FormatException('$id：itemType 须为 math.build，variant 须为 extend');
    }
    if (!seen.add(id)) throw FormatException('$id：id 重复');
    if (!isValidKnowledgePointId(kp)) {
      throw FormatException('$id：knowledgePoint 格式不合法');
    }
    final kind = _kindByName[e['targetKind']];
    if (kind == null) {
      throw FormatException('$id：targetKind 须为 segment/ray/line');
    }
    LineEnd? dir;
    if (kind == LineKind.ray) {
      final d = e['rayDirection'];
      if (d == 'left') {
        dir = LineEnd.left;
      } else if (d == 'right') {
        dir = LineEnd.right;
      } else {
        throw FormatException('$id：射线题 rayDirection 须为 left 或 right');
      }
    } else if (e['rayDirection'] != null) {
      throw FormatException('$id：只有射线题才能写 rayDirection');
    }
    items.add(
      GeometryItem(
        id: id,
        knowledgePointId: kp,
        prompt: prompt,
        targetKind: kind,
        rayDirection: dir,
        hint: e['hint'] as String?,
      ),
    );
  }
  if (items.isEmpty) throw const FormatException('items 不能为空');
  return items;
}

int parseGeometryGroupSize(String source) {
  final g = (jsonDecode(source) as Map<String, dynamic>)['groupSize'];
  if (g == null) return geometryDefaultGroupSize;
  if (g is! int || g <= 0) throw const FormatException('groupSize 须为正整数');
  return g;
}
