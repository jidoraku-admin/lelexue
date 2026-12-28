// 第 5 单元 R4a「线的延伸」判定与题目模型（MA-61；要求页 r04-line-and-angle.md）。
// 学生点按线段两端的手柄：停在端点，或向外无限延伸，拼出目标线型。
// 判定只比数据：线段＝两端都停住；射线＝仅 rayDirection 那一端延伸；直线＝两端都延伸。
// 反馈只说方向（哪一端要再想想），不说答案线型。
import 'dart:convert';

import '../catalog/kp_id.dart';

const int geometryDefaultGroupSize = 5;

enum LineKind { segment, ray, line }

enum LineEnd { left, right }

/// MA-197：「手电筒与尺子」五种操作（设计稿第二节）。
/// free 自由试；target 按情景摆；measure 能量的；reverse 逆向收回；claim 判断并改正。
enum GeometryMode { free, target, measure, reverse, claim }

const Map<String, GeometryMode> _modeByName = {
  'free': GeometryMode.free,
  'target': GeometryMode.target,
  'measure': GeometryMode.measure,
  'reverse': GeometryMode.reverse,
  'claim': GeometryMode.claim,
};

/// 题目起始时两端是否延伸。
class GeometryStart {
  const GeometryStart({required this.left, required this.right});
  final bool left;
  final bool right;
}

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
    this.mode = GeometryMode.target,
    this.start,
    this.claim,
    this.lengthCm = 6,
  });
  final String id;
  final String knowledgePointId;
  final String prompt;
  final LineKind targetKind;

  /// 目标为射线时，哪一端延伸。
  final LineEnd? rayDirection;
  final String? hint;

  /// 操作类型；缺省为 target（旧数据）。
  final GeometryMode mode;

  /// 起始两端状态；缺省：线段题从直线开始（MA-192），其余从线段开始。
  final GeometryStart? start;

  /// claim 题：同学的说法原文；说法描述的线型即 [targetKind]（射线再看 [rayDirection]）。
  final String? claim;

  /// 线段时尺子的读数（厘米）。
  final int lengthCm;

  GeometryStart get startState =>
      start ??
      (targetKind == LineKind.segment && mode != GeometryMode.free
          ? const GeometryStart(left: true, right: true)
          : const GeometryStart(left: false, right: false));
}

/// 线段、射线（含方向）、直线的整数比较：起始画出来的线是否符合说法。
bool claimHolds(GeometryItem item) {
  final s = item.startState;
  final kind = currentLineKind(leftExtended: s.left, rightExtended: s.right);
  if (kind != item.targetKind) return false;
  if (kind == LineKind.ray) {
    return (s.left ? LineEnd.left : LineEnd.right) == item.rayDirection;
  }
  return true;
}

/// 逆向收回题：一句话复述学生刚才的操作（只复述，不评对错）。
String? retractNote({
  required bool prevLeft,
  required bool prevRight,
  required bool left,
  required bool right,
}) {
  if (prevLeft && !left) return '你收回了左端';
  if (prevRight && !right) return '你收回了右端';
  if (!prevLeft && left) return '你把左端伸出去了';
  if (!prevRight && right) return '你把右端伸出去了';
  return null;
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
  var anyMode = false;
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
    final modeName = e['mode'];
    GeometryMode mode = GeometryMode.target;
    if (modeName != null) {
      anyMode = true;
      final m = _modeByName[modeName];
      if (m == null) {
        throw FormatException('$id：mode 须为 free/target/measure/reverse/claim');
      }
      mode = m;
    }
    GeometryStart? start;
    final st = e['start'];
    if (st != null) {
      if (st is! Map<String, dynamic> ||
          st['left'] is! bool ||
          st['right'] is! bool) {
        throw FormatException('$id：start 须为 {left:bool,right:bool}');
      }
      start = GeometryStart(
        left: st['left'] as bool,
        right: st['right'] as bool,
      );
    }
    final claim = e['claim'];
    if (claim != null && claim is! String) {
      throw FormatException('$id：claim 须为字符串');
    }
    if (mode == GeometryMode.claim && claim == null) {
      throw FormatException('$id：claim 题必须写 claim 说法');
    }
    final len = e['lengthCm'] ?? 6;
    if (len is! int || len <= 0) {
      throw FormatException('$id：lengthCm 须为正整数');
    }
    final item = GeometryItem(
      id: id,
      knowledgePointId: kp,
      prompt: prompt,
      targetKind: kind,
      rayDirection: dir,
      hint: e['hint'] as String?,
      mode: mode,
      start: start,
      claim: claim as String?,
      lengthCm: len,
    );
    if (mode == GeometryMode.measure && kind != LineKind.segment) {
      throw FormatException('$id：measure 题的目标须为线段（只有线段能量）');
    }
    if (mode == GeometryMode.reverse &&
        item.startState.left != true &&
        item.startState.right != true) {
      throw FormatException('$id：reverse 题须从有延伸的线开始');
    }
    // 起始不得等于目标（free 无目标；claim 由说法真假决定，不在此限）。
    if (mode != GeometryMode.free && mode != GeometryMode.claim) {
      final s = item.startState;
      if (judgeGeometry(
        item,
        leftExtended: s.left,
        rightExtended: s.right,
      ).correct) {
        throw FormatException('$id：起始状态不得等于目标');
      }
    }
    items.add(item);
  }
  if (items.isEmpty) throw const FormatException('items 不能为空');
  // 数据里写了 mode 的，每组题须覆盖至少 4 种操作（设计稿第二节）。
  if (anyMode) {
    final g = parseGeometryGroupSize(source);
    final first = items.take(g);
    if (first.map((i) => i.mode).toSet().length < 4) {
      throw const FormatException('每组题须覆盖至少 4 种 mode');
    }
  }
  return items;
}

int parseGeometryGroupSize(String source) {
  final g = (jsonDecode(source) as Map<String, dynamic>)['groupSize'];
  if (g == null) return geometryDefaultGroupSize;
  if (g is! int || g <= 0) throw const FormatException('groupSize 须为正整数');
  return g;
}
