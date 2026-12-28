// 第 5 单元 R4a「线的延伸」判定与题目模型（MA-61；MA-197 改版「手电筒与尺子」，设计见
// docs/product/math-three-games-redesign.md 第二节）。
// 学生拖（或点按钮）线段两端的手柄：停在端点，或向外无限延伸，拼出目标线型。
// 判定只比数据：线段＝两端都停住；射线＝仅 rayDirection 那一端延伸；直线＝两端都延伸。
// 一组 5 题五种玩法（mode）：free 自由试、target 按情景摆、measure 量一量、reverse 逆向收回、
// claim 判断并改正。全部整数/布尔比较，反馈只说方向，不说答案线型。
import 'dart:convert';

import '../catalog/kp_id.dart';

const int geometryDefaultGroupSize = 5;

enum LineKind { segment, ray, line }

enum LineEnd { left, right }

/// 五种玩法（MA-197）。缺省为 target，旧数据照旧可用。
enum GeometryMode { free, target, measure, reverse, claim }

const Map<String, GeometryMode> _modeByName = {
  'free': GeometryMode.free,
  'target': GeometryMode.target,
  'measure': GeometryMode.measure,
  'reverse': GeometryMode.reverse,
  'claim': GeometryMode.claim,
};

/// 一组题里至少要有几种不同的玩法（共同要求 2）。
const int geometryMinModesPerGroup = 4;

/// 线段的默认长度（厘米），尺子读数用。
const int geometryDefaultLengthCm = 6;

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
    this.startLeft,
    this.startRight,
    this.lengthCm = geometryDefaultLengthCm,
  });
  final String id;
  final String knowledgePointId;
  final String prompt;
  final LineKind targetKind;

  /// 目标为射线时，哪一端延伸。
  final LineEnd? rayDirection;
  final String? hint;

  final GeometryMode mode;

  /// 起始两端状态（true＝延伸）。缺省：要摆线段的题从两端都延伸开始，其余从两端点开始（MA-192）。
  final bool? startLeft;
  final bool? startRight;

  /// 线段的长度（厘米），尺子读数用。
  final int lengthCm;

  bool get initialLeft => startLeft ?? (targetKind == LineKind.segment);
  bool get initialRight => startRight ?? (targetKind == LineKind.segment);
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

/// 射线时哪一端延伸；不是射线返回 null。
LineEnd? rayEndOf({required bool leftExtended, required bool rightExtended}) {
  if (leftExtended == rightExtended) return null;
  return leftExtended ? LineEnd.left : LineEnd.right;
}

/// claim 题：画面上起始摆好的线，和说法（线型、射线方向）是否一致。
bool claimHolds(GeometryItem item) {
  final kind = currentLineKind(
    leftExtended: item.initialLeft,
    rightExtended: item.initialRight,
  );
  if (kind != item.targetKind) return false;
  if (kind != LineKind.ray) return true;
  return rayEndOf(
        leftExtended: item.initialLeft,
        rightExtended: item.initialRight,
      ) ==
      item.rayDirection;
}

/// 尺子读数：线段量得出长度；任何一端延伸就量不完。
String rulerReading(
  GeometryItem item, {
  required bool leftExtended,
  required bool rightExtended,
}) => (leftExtended || rightExtended) ? '量不完' : '${item.lengthCm} 厘米';

/// free 题：摆出过的线型集合里是否三种都有。
bool freeComplete(Set<LineKind> seen) => seen.length == LineKind.values.length;

/// reverse 题：把「你收回了哪一端」用一句话复述（相对起始状态）。
String reverseRecap(
  GeometryItem item, {
  required bool leftExtended,
  required bool rightExtended,
}) {
  final back = <String>[
    if (item.initialLeft && !leftExtended) '左端',
    if (item.initialRight && !rightExtended) '右端',
  ];
  final out = <String>[
    if (!item.initialLeft && leftExtended) '左端',
    if (!item.initialRight && rightExtended) '右端',
  ];
  if (back.isEmpty && out.isEmpty) return '你还没动过手柄。';
  final parts = [
    if (back.isNotEmpty) '你收回了${back.join('和')}',
    if (out.isNotEmpty) '你伸出了${out.join('和')}',
  ];
  return '${parts.join('，')}。';
}

List<GeometryItem> parseGeometryItems(String source) {
  final decoded = jsonDecode(source);
  if (decoded is! Map<String, dynamic> || decoded['items'] is! List) {
    throw const FormatException('根节点须含 items 数组');
  }
  final groupSize = parseGeometryGroupSize(source);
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
    final modeName = e['mode'] ?? 'target';
    final mode = _modeByName[modeName];
    if (mode == null) {
      throw FormatException('$id：mode 须为 free/target/measure/reverse/claim');
    }
    // claim 题的目标由 claim 给出（说法说的线型）；free 题没有目标线型。
    Map<String, dynamic> src = e;
    if (mode == GeometryMode.claim) {
      final c = e['claim'];
      if (c is! Map<String, dynamic>) {
        throw FormatException('$id：claim 题须有 claim 对象（kind、rayDirection）');
      }
      src = {'targetKind': c['kind'], 'rayDirection': c['rayDirection']};
    } else if (e['claim'] != null) {
      throw FormatException('$id：只有 claim 题才能写 claim');
    }
    final kind = mode == GeometryMode.free && src['targetKind'] == null
        ? LineKind.line
        : _kindByName[src['targetKind']];
    if (kind == null) {
      throw FormatException('$id：targetKind 须为 segment/ray/line');
    }
    LineEnd? dir;
    if (mode == GeometryMode.free) {
      dir = null; // free 题没有目标，目标字段一概不看
    } else if (kind == LineKind.ray) {
      final d = src['rayDirection'];
      if (d == 'left') {
        dir = LineEnd.left;
      } else if (d == 'right') {
        dir = LineEnd.right;
      } else {
        throw FormatException('$id：射线题 rayDirection 须为 left 或 right');
      }
    } else if (src['rayDirection'] != null) {
      throw FormatException('$id：只有射线题才能写 rayDirection');
    }
    bool? sl;
    bool? sr;
    final st = e['start'];
    if (st != null) {
      if (st is! Map<String, dynamic> ||
          st['left'] is! bool ||
          st['right'] is! bool) {
        throw FormatException('$id：start 须为 {left:bool, right:bool}');
      }
      sl = st['left'] as bool;
      sr = st['right'] as bool;
    }
    final len = e['lengthCm'] ?? geometryDefaultLengthCm;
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
      startLeft: sl,
      startRight: sr,
      lengthCm: len,
    );
    // 起始状态不得等于目标（free、claim 除外：free 没有目标，claim 的起始本来可对可错）。
    if (mode == GeometryMode.target ||
        mode == GeometryMode.measure ||
        mode == GeometryMode.reverse) {
      if (judgeGeometry(
        item,
        leftExtended: item.initialLeft,
        rightExtended: item.initialRight,
      ).correct) {
        throw FormatException('$id：起始状态不能直接就是目标');
      }
    }
    if (mode == GeometryMode.reverse &&
        !(item.initialLeft && item.initialRight)) {
      throw FormatException('$id：reverse 题须从一条直线（两端都延伸）开始');
    }
    items.add(item);
  }
  if (items.isEmpty) throw const FormatException('items 不能为空');
  _checkModesPerGroup(items, groupSize);
  return items;
}

/// 每满 5 题的一组里至少 [geometryMinModesPerGroup] 种玩法（共同要求 2）。
void _checkModesPerGroup(List<GeometryItem> items, int groupSize) {
  final g = groupSize;
  for (var i = 0; i < items.length; i += g) {
    final chunk = items.sublist(i, i + g > items.length ? items.length : i + g);
    if (chunk.length < geometryDefaultGroupSize) continue;
    final modes = chunk.map((c) => c.mode).toSet();
    if (modes.length < geometryMinModesPerGroup) {
      throw FormatException(
        '第 ${i ~/ g + 1} 组只有 ${modes.length} 种 mode，至少要 $geometryMinModesPerGroup 种',
      );
    }
  }
}

int parseGeometryGroupSize(String source) {
  final g = (jsonDecode(source) as Map<String, dynamic>)['groupSize'];
  if (g == null) return geometryDefaultGroupSize;
  if (g is! int || g <= 0) throw const FormatException('groupSize 须为正整数');
  return g;
}
