// 第 5 单元 R4a「线的延伸」判定与题目模型（MA-61；要求页 r04-line-and-angle.md）。
// 学生点按线段两端的手柄：停在端点，或向外无限延伸，拼出目标线型。
// 判定只比数据：线段＝两端都停住；射线＝仅 rayDirection 那一端延伸；直线＝两端都延伸。
// 反馈只说方向（哪一端要再想想），不说答案线型。
import 'dart:convert';

import '../catalog/kp_id.dart';

const int geometryDefaultGroupSize = 5;

enum LineKind { segment, ray, line }

enum LineEnd { left, right }

/// MA-197：五种操作。free 自由试；target 按情景摆；measure 量一量再摆；
/// reverse 逆向收回；claim 判断说法并改正。
enum GeometryMode { free, target, measure, reverse, claim }

const Map<String, GeometryMode> _modeByName = {
  'free': GeometryMode.free,
  'target': GeometryMode.target,
  'measure': GeometryMode.measure,
  'reverse': GeometryMode.reverse,
  'claim': GeometryMode.claim,
};

/// 起始两端状态（true＝已延伸）。
class GeometryStart {
  const GeometryStart(this.left, this.right);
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
    this.start = const GeometryStart(false, false),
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
  final GeometryMode mode;

  /// 起始两端状态；不得等于目标（free、claim 除外）。
  final GeometryStart start;

  /// claim 题：页面给出的说法原文。
  final String? claim;

  /// 线段显示在尺子上的长度（整厘米）。
  final int lengthCm;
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

/// claim 题：说法是否与画出的线一致（整数/布尔比较）。
bool claimIsTrue(GeometryItem item) => judgeGeometry(
  item,
  leftExtended: item.start.left,
  rightExtended: item.start.right,
).correct;

/// 尺子读数：线段量得出；射线、直线量不完。
String rulerReading(LineKind kind, int lengthCm) {
  switch (kind) {
    case LineKind.segment:
      return '$lengthCm 厘米';
    case LineKind.ray:
      return '量不完';
    case LineKind.line:
      return '量不了';
  }
}

/// 拖手柄后的一句复述（逆向收回题用）。
String endActionSentence(LineEnd end, {required bool extended}) {
  final name = end == LineEnd.left ? '左端' : '右端';
  return extended ? '你把$name伸出去了。' : '你收回了$name。';
}

/// 每组至少覆盖 [minModes] 种操作。
bool geometryModesCovered(List<GeometryItem> group, {int minModes = 4}) =>
    group.map((e) => e.mode).toSet().length >= minModes;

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
    final mode = _modeByName[e['mode'] ?? 'target'];
    if (mode == null) {
      throw FormatException('$id：mode 须为 free/target/measure/reverse/claim');
    }
    final kindName =
        e['targetKind'] ?? (mode == GeometryMode.free ? 'segment' : null);
    final kind = _kindByName[kindName];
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
    GeometryStart start;
    final st = e['start'];
    if (st == null) {
      // 默认起点：要摆线段的从直线开始（MA-192），其余从线段开始。
      final ext = kind == LineKind.segment;
      start = GeometryStart(ext, ext);
    } else if (st is Map<String, dynamic> &&
        st['left'] is bool &&
        st['right'] is bool) {
      start = GeometryStart(st['left'] as bool, st['right'] as bool);
    } else {
      throw FormatException('$id：start 须为 left、right 布尔对象');
    }
    final claim = e['claim'];
    if (mode == GeometryMode.claim && claim is! String) {
      throw FormatException('$id：claim 题须有 claim 说法文字');
    }
    final len = e['lengthCm'] ?? 6;
    if (len is! int || len <= 0) {
      throw FormatException('$id：lengthCm 须为正整数');
    }
    final probe = GeometryItem(
      id: id,
      knowledgePointId: kp,
      prompt: prompt,
      targetKind: kind,
      rayDirection: dir,
      start: start,
    );
    if (mode != GeometryMode.free &&
        mode != GeometryMode.claim &&
        claimIsTrue(probe)) {
      throw FormatException('$id：起始状态不得等于目标');
    }
    items.add(
      GeometryItem(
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
