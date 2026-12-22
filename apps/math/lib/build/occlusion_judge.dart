// 第 1 单元 B3「找出被挡住的方块」判定与题目模型（MA-13，#3；设计见 docs/product/math-dragbuild-design.md 的 B3）。
// 摆法固定在题目里（3×3，每格 0–3 块），学生标出从正面看不到的块位。
// 行 2 离观察者最近；某格第 level 层的块，若同列更靠前的格子至少有 level 块，就被挡住。
import 'dart:convert';

import 'build_judge.dart';
import '../catalog/kp_id.dart';

/// 块位 id：行、列、层（层从 1 起）。
String occlusionCellId(int row, int col, int level) => 'r${row}c${col}l$level';

/// 玩法目标：match 标出被挡住的块（旧题缺省）；minBlocks/maxBlocks 按两个方向的视图搭出最少／最多块数。
enum OcclusionGoal { match, minBlocks, maxBlocks }

class OcclusionItem {
  const OcclusionItem({
    required this.id,
    required this.knowledgePointId,
    required this.prompt,
    required this.heights,
    this.goal = OcclusionGoal.match,
    this.frontView,
    this.leftView,
    this.targetBlocks,
    this.hint,
  });

  final OcclusionGoal goal;

  /// 最少／最多题给出的视图：正面每列最高、左面每行最高（行 0 在后）；此时 [heights] 为空。
  final List<int>? frontView;
  final List<int>? leftView;
  final int? targetBlocks;

  final String id;
  final String knowledgePointId;
  final String prompt;

  /// 摆法：3 行 × 3 列，每格块数 0–3（行 0 在后）；最少／最多题为空数组。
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

/// 两个视图都符合的摆法里，块数的最小与最大值；无解返回 null。
/// 每格高度上限为 min(正面该列, 左面该行)，在上限内枚举，每格 0–3 共至多 4^9 种。
({int min, int max})? blockRange(List<int> front, List<int> left) {
  final cap = [
    for (var r = 0; r < buildSize; r++)
      [
        for (var c = 0; c < buildSize; c++)
          front[c] < left[r] ? front[c] : left[r],
      ],
  ];
  final cells = <int>[for (final row in cap) ...row];
  int? lo;
  int? hi;
  final h = List<int>.filled(cells.length, 0);
  void walk(int i) {
    if (i == cells.length) {
      final rows = [
        for (var r = 0; r < buildSize; r++) h.sublist(r * 3, r * 3 + 3),
      ];
      if (!viewsMatch(rows, front, left)) return;
      final t = h.fold(0, (a, b) => a + b);
      if (lo == null || t < lo!) lo = t;
      if (hi == null || t > hi!) hi = t;
      return;
    }
    for (var v = 0; v <= cells[i]; v++) {
      h[i] = v;
      walk(i + 1);
    }
  }

  walk(0);
  return lo == null ? null : (min: lo!, max: hi!);
}

/// 摆法的正面、左面视图是否与给定一致。
bool viewsMatch(List<List<int>> h, List<int> front, List<int> left) {
  final f = frontViewOf(h);
  for (var c = 0; c < buildSize; c++) {
    if (f[c] != front[c]) return false;
  }
  for (var r = 0; r < buildSize; r++) {
    final m = h[r].reduce((a, b) => a > b ? a : b);
    if (m != left[r]) return false;
  }
  return true;
}

class StackResult {
  const StackResult({
    required this.viewsOk,
    required this.total,
    required this.correct,
  });

  /// 两个方向的视图是否同时符合（实时对照用）。
  final bool viewsOk;
  final int total;
  final bool correct;
}

/// 最少／最多题的判定：视图同时符合，且块数等于 targetBlocks。
StackResult judgeStack(OcclusionItem item, List<List<int>> h) {
  final ok = viewsMatch(h, item.frontView!, item.leftView!);
  final total = totalOf(h);
  return StackResult(
    viewsOk: ok,
    total: total,
    correct: ok && total == item.targetBlocks,
  );
}

List<int> _viewOf(Object? raw, String id, String name) {
  if (raw is! List ||
      raw.length != buildSize ||
      raw.any((v) => v is! int || v < 0 || v > buildMaxHeight)) {
    throw FormatException('$id：$name 须为 3 个 0–3 的整数');
  }
  return raw.cast<int>();
}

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
    if (!isValidKnowledgePointId(kp)) {
      throw FormatException('$id：knowledgePoint 格式不合法');
    }
    final goalName = e['goal'] ?? 'match';
    final goal = OcclusionGoal.values.asNameMap()[goalName];
    if (goal == null) throw FormatException('$id：goal 不认识');
    if (goal != OcclusionGoal.match) {
      final front = _viewOf(e['frontView'], id, 'frontView');
      final left = _viewOf(e['leftView'], id, 'leftView');
      final target = e['targetBlocks'];
      if (target is! int) throw FormatException('$id：须给 targetBlocks');
      final range = blockRange(front, left);
      if (range == null) throw FormatException('$id：两个视图互相矛盾，无解');
      final expected = goal == OcclusionGoal.minBlocks ? range.min : range.max;
      if (target != expected) {
        throw FormatException('$id：targetBlocks 应为 $expected');
      }
      items.add(
        OcclusionItem(
          id: id,
          knowledgePointId: kp,
          prompt: prompt,
          heights: const [],
          goal: goal,
          frontView: front,
          leftView: left,
          targetBlocks: target,
          hint: e['hint'] as String?,
        ),
      );
      continue;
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
