// 第 1 单元 B3「找出被挡住的方块」判定与题目模型（MA-13，#3；设计见 docs/product/math-dragbuild-design.md 的 B3）。
// 摆法固定在题目里（3×3，每格 0–3 块），学生标出从正面看不到的块位。
// 行 2 离观察者最近；某格第 level 层的块，若同列更靠前的格子至少有 level 块，就被挡住。
import 'dart:convert';

import 'build_judge.dart';

/// 块位 id：行、列、层（层从 1 起）。
String occlusionCellId(int row, int col, int level) => 'r${row}c${col}l$level';

class OcclusionItem {
  const OcclusionItem({
    required this.id,
    required this.knowledgePointId,
    required this.prompt,
    required this.heights,
    this.hint,
  });

  final String id;
  final String knowledgePointId;
  final String prompt;

  /// 摆法：3 行 × 3 列，每格块数 0–3（行 0 在后）。
  final List<List<int>> heights;
  final String? hint;
}

/// 被挡住的块位集合。
Set<String> hiddenCellsOf(List<List<int>> h) {
  final hidden = <String>{};
  for (var r = 0; r < buildSize; r++) {
    for (var c = 0; c < buildSize; c++) {
      for (var level = 1; level <= h[r][c]; level++) {
        for (var front = r + 1; front < buildSize; front++) {
          if (h[front][c] >= level) {
            hidden.add(occlusionCellId(r, c, level));
            break;
          }
        }
      }
    }
  }
  return hidden;
}

class OcclusionResult {
  const OcclusionResult({
    required this.correct,
    required this.wrongMarks,
    required this.missed,
  });

  final bool correct;

  /// 标错的块位（其实看得见，或根本没有块）。
  final Set<String> wrongMarks;

  /// 漏标的数量；只给数量，不给位置，不显示正确答案。
  final int missed;
}

OcclusionResult judgeOcclusion(OcclusionItem item, Set<String> marks) {
  final hidden = hiddenCellsOf(item.heights);
  final wrong = marks.difference(hidden);
  final missed = hidden.difference(marks).length;
  return OcclusionResult(
    correct: wrong.isEmpty && missed == 0,
    wrongMarks: wrong,
    missed: missed,
  );
}

final RegExp _kpPattern = RegExp(r'^math\.g\d{1,2}\.v[12]\.u\d{2}\.k\d{3}$');

/// 解析 math-g3-unit01-occlusion-items.json。格式不合法抛 [FormatException]。
List<OcclusionItem> parseOcclusionItems(String source) {
  final decoded = jsonDecode(source);
  if (decoded is! Map<String, dynamic> || decoded['items'] is! List) {
    throw const FormatException('根节点须含 items 数组');
  }
  final items = <OcclusionItem>[];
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
    if (e['itemType'] != 'math.build' || e['variant'] != 'B3') {
      throw FormatException('$id：itemType 须为 math.build，variant 须为 B3');
    }
    if (!seen.add(id)) throw FormatException('$id：id 重复');
    if (!_kpPattern.hasMatch(kp)) {
      throw FormatException('$id：knowledgePoint 格式不合法');
    }
    final raw = e['heights'];
    if (raw is! List || raw.length != buildSize) {
      throw FormatException('$id：heights 须为 3 行');
    }
    final h = <List<int>>[];
    for (final row in raw) {
      if (row is! List ||
          row.length != buildSize ||
          row.any((v) => v is! int || v < 0 || v > buildMaxHeight)) {
        throw FormatException('$id：heights 每行须为 3 个 0–3 的整数');
      }
      h.add(row.cast<int>());
    }
    if (hiddenCellsOf(h).isEmpty) {
      throw FormatException('$id：至少要有一个被挡住的块');
    }
    items.add(
      OcclusionItem(
        id: id,
        knowledgePointId: kp,
        prompt: prompt,
        heights: h,
        hint: e['hint'] as String?,
      ),
    );
  }
  if (items.isEmpty) throw const FormatException('items 不能为空');
  return items;
}
