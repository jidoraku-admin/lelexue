// 第 1 单元「方块搭建」判定与题目模型（MA-13，#3；设计见 docs/product/math-dragbuild-design.md）。
// 3×3 网格，每格用「1/2/3 块」部件表示高度，空格为 0。视图由摆法算出，不写死某一种摆法。
// 行 0 在最后，行 2 在最前（离观察者最近）；从正面看每列取各行最高值，从上面看有块即占格。
import 'dart:convert';

import 'package:shared/game_kit/game_kit.dart';

const int buildSize = 3;
const int buildMaxHeight = 3;
const String buildKind = 'stack';

/// 槽位 id：行列各 0–2。
String buildSlotId(int row, int col) => 'r${row}c$col';

/// 部件 id：高度 + 副本序号。框架要求部件数不少于槽位数，故每种高度备 3 份。
String buildPartId(int height, int copy) => 'h$height-$copy';

int buildPartHeight(String partId) => int.parse(partId.substring(1, 2));

/// 一道搭建题。top、front 至少给一个；total 为可选的总块数。
class BuildItem {
  const BuildItem({
    required this.id,
    required this.knowledgePointId,
    required this.variant,
    required this.prompt,
    this.top,
    this.front,
    this.total,
    this.hint,
  });

  final String id;
  final String knowledgePointId;

  /// B1 照视图搭 / B2 补全（给一个视图加块数）。
  final String variant;
  final String prompt;

  /// 从上面看：3 行，每行 3 位，'1' 有块、'0' 无块（行 0 在后）。
  final List<String>? top;

  /// 从正面看：每列的块数（列 0–2）。
  final List<int>? front;
  final int? total;
  final String? hint;
}

/// 摆法 → 每格高度（行 × 列）。
List<List<int>> heightsOf(Placements p) => [
  for (var r = 0; r < buildSize; r++)
    [
      for (var c = 0; c < buildSize; c++)
        p[buildSlotId(r, c)] == null
            ? 0
            : buildPartHeight(p[buildSlotId(r, c)]!),
    ],
];

/// 从上面看：有块的格子。
List<String> topViewOf(List<List<int>> h) => [
  for (final row in h) row.map((v) => v > 0 ? '1' : '0').join(),
];

/// 从正面看：每列最高值。
List<int> frontViewOf(List<List<int>> h) => [
  for (var c = 0; c < buildSize; c++)
    [for (var r = 0; r < buildSize; r++) h[r][c]].reduce((a, b) => a > b ? a : b),
];

int totalOf(List<List<int>> h) =>
    [for (final r in h) ...r].fold(0, (a, b) => a + b);

/// 判定：给出的视图与块数都满足即对；允许多种摆法。
/// 答错只标位置（不显示正确摆法）：上视图不符的格、正视图不符的整列。
JudgeResult judgeBuild(BuildItem item, Placements p) {
  final h = heightsOf(p);
  final top = topViewOf(h);
  final front = frontViewOf(h);
  final per = <String, bool>{};
  var ok = true;
  for (var r = 0; r < buildSize; r++) {
    for (var c = 0; c < buildSize; c++) {
      var cellOk = true;
      if (item.top != null && item.top![r][c] != top[r][c]) cellOk = false;
      if (item.front != null && item.front![c] != front[c]) cellOk = false;
      per[buildSlotId(r, c)] = cellOk;
      if (!cellOk) ok = false;
    }
  }
  if (item.total != null && item.total != totalOf(h)) ok = false;
  return JudgeResult(correct: ok, perSlot: per);
}

/// 题目 → 框架配置。shuffleSeed 由题目 id 派生，保证同题顺序可复现。
DragBuildConfig buildConfigFor(
  BuildItem item, {
  required AnswerReporter onAnswer,
  BuildResultReporter? onResult,
}) {
  var seed = 7;
  for (final c in item.id.codeUnits) {
    seed = (seed * 31 + c) & 0x7fffffff;
  }
  return DragBuildConfig(
    onAnswer: onAnswer,
    onResult: onResult,
    id: item.id,
    layout: BuildLayout.grid,
    slots: [
      for (var r = 0; r < buildSize; r++)
        for (var c = 0; c < buildSize; c++)
          DragSlot(
            id: buildSlotId(r, c),
            acceptsKind: const {buildKind},
            row: r,
            col: c,
          ),
    ],
    parts: [
      for (var h = 1; h <= buildMaxHeight; h++)
        for (var k = 0; k < buildSize; k++)
          DragPart(
            id: buildPartId(h, k),
            kind: buildKind,
            label: '$h 块',
            reusable: true,
          ),
    ],
    judge: (p) => judgeBuild(item, p),
    shuffleSeed: seed,
  );
}

final RegExp _kpPattern = RegExp(r'^math\.g\d{1,2}\.v[12]\.u\d{2}\.k\d{3}$');

/// 解析 math-g3-unit01-build-items.json。格式不合法抛 [FormatException]。
List<BuildItem> parseBuildItems(String source) {
  final decoded = jsonDecode(source);
  if (decoded is! Map<String, dynamic> || decoded['items'] is! List) {
    throw const FormatException('根节点须含 items 数组');
  }
  final items = <BuildItem>[];
  final seen = <String>{};
  for (final e in decoded['items'] as List) {
    if (e is! Map<String, dynamic>) {
      throw const FormatException('每个 item 必须是对象');
    }
    final id = e['id'];
    final kp = e['knowledgePoint'];
    final variant = e['variant'];
    final prompt = e['prompt'];
    if (id is! String ||
        kp is! String ||
        variant is! String ||
        prompt is! String) {
      throw const FormatException(
        'id、knowledgePoint、variant、prompt 必须是字符串',
      );
    }
    if (e['itemType'] != 'math.build') {
      throw FormatException('$id：itemType 必须是 math.build');
    }
    if (!seen.add(id)) throw FormatException('$id：id 重复');
    if (!_kpPattern.hasMatch(kp)) {
      throw FormatException('$id：knowledgePoint 格式不合法');
    }
    if (variant != 'B1' && variant != 'B2') {
      throw FormatException('$id：variant 只能是 B1、B2');
    }
    List<String>? top;
    if (e['top'] != null) {
      top = (e['top'] as List).cast<String>();
      if (top.length != buildSize ||
          top.any((r) => !RegExp(r'^[01]{3}$').hasMatch(r))) {
        throw FormatException('$id：top 须为 3 行 3 位 0/1');
      }
    }
    List<int>? front;
    if (e['front'] != null) {
      front = (e['front'] as List).cast<int>();
      if (front.length != buildSize ||
          front.any((v) => v < 0 || v > buildMaxHeight)) {
        throw FormatException('$id：front 须为 3 个 0–3 的整数');
      }
    }
    if (top == null && front == null) {
      throw FormatException('$id：top 与 front 至少给一个');
    }
    if (variant == 'B1' && (top == null || front == null)) {
      throw FormatException('$id：B1 须同时给 top 与 front');
    }
    if (variant == 'B2' && e['total'] is! int) {
      throw FormatException('$id：B2 须给 total');
    }
    items.add(
      BuildItem(
        id: id,
        knowledgePointId: kp,
        variant: variant,
        prompt: prompt,
        top: top,
        front: front,
        total: e['total'] as int?,
        hint: e['hint'] as String?,
      ),
    );
  }
  if (items.isEmpty) throw const FormatException('items 不能为空');
  return items;
}
