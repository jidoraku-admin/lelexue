// MA-105「凑数框选」判定与题目模型。
// 数字方阵里框一个矩形，框内还没消掉的数加起来等于目标数就消掉；至少框两个数。
// 判定只看框内数字之和，横框竖框都行；消掉的格子算空格，不再参与。
import 'dart:convert';

import '../catalog/kp_id.dart';

const int sumPickDefaultGroupSize = 5;

class SumPickItem {
  const SumPickItem({
    required this.id,
    required this.knowledgePointId,
    required this.prompt,
    required this.target,
    required this.rows,
    required this.needGroups,
    required this.learnedTitle,
    required this.learnedExplain,
    this.hint,
  });
  final String id;
  final String knowledgePointId;
  final String prompt;
  final int target;
  final List<List<int>> rows;

  /// 过关需要框掉的组数。
  final int needGroups;
  final String learnedTitle;
  final String learnedExplain;
  final String? hint;

  int get rowCount => rows.length;
  int get colCount => rows.first.length;
}

/// 框选矩形（含端点），已规整成 r0<=r1、c0<=c1。
class SumPickRect {
  const SumPickRect(this.r0, this.c0, this.r1, this.c1);
  factory SumPickRect.between((int, int) a, (int, int) b) => SumPickRect(
    a.$1 < b.$1 ? a.$1 : b.$1,
    a.$2 < b.$2 ? a.$2 : b.$2,
    a.$1 < b.$1 ? b.$1 : a.$1,
    a.$2 < b.$2 ? b.$2 : a.$2,
  );
  final int r0, c0, r1, c1;

  bool contains(int r, int c) => r >= r0 && r <= r1 && c >= c0 && c <= c1;
}

/// [cleared] 是已消掉的格子 (行, 列)。
({int sum, int count}) sumPickInRect(
  SumPickItem item,
  Set<(int, int)> cleared,
  SumPickRect rect,
) {
  var sum = 0;
  var count = 0;
  for (var r = rect.r0; r <= rect.r1 && r < item.rowCount; r++) {
    for (var c = rect.c0; c <= rect.c1 && c < item.colCount; c++) {
      if (cleared.contains((r, c))) continue;
      sum += item.rows[r][c];
      count++;
    }
  }
  return (sum: sum, count: count);
}

/// 框得对：至少两个数，和等于目标。
bool judgeSumPick(SumPickItem item, Set<(int, int)> cleared, SumPickRect rect) {
  final s = sumPickInRect(item, cleared, rect);
  return s.count >= 2 && s.sum == item.target;
}

/// 框出的数加起来比目标大、小，还是框得太少；只用于方向提示。
String sumPickFeedback(
  SumPickItem item,
  Set<(int, int)> cleared,
  SumPickRect rect,
) {
  final s = sumPickInRect(item, cleared, rect);
  if (s.count < 2) return '至少框两个数哦。';
  if (s.sum == item.target) return '凑成 ${item.target}，消掉啦！';
  return s.sum > item.target ? '加起来多了，换个框法试试。' : '加起来还不够，再看看旁边的数。';
}

List<SumPickItem> parseSumPickItems(String source) {
  final decoded = jsonDecode(source);
  if (decoded is! Map<String, dynamic> || decoded['items'] is! List) {
    throw const FormatException('根节点须含 items 数组');
  }
  final items = <SumPickItem>[];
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
    if (e['itemType'] != 'math.build' || e['variant'] != 'sum_pick') {
      throw FormatException('$id：itemType 须为 math.build，variant 须为 sum_pick');
    }
    if (!seen.add(id)) throw FormatException('$id：id 重复');
    if (!isValidKnowledgePointId(kp)) {
      throw FormatException('$id：knowledgePoint 格式不合法');
    }
    final target = e['target'];
    if (target is! int || target <= 0) {
      throw FormatException('$id：target 须为正整数');
    }
    final rawRows = e['rows'];
    if (rawRows is! List || rawRows.isEmpty) {
      throw FormatException('$id：rows 不能为空');
    }
    final rows = <List<int>>[];
    for (final r in rawRows) {
      if (r is! List || r.isEmpty || r.any((v) => v is! int || v <= 0)) {
        throw FormatException('$id：rows 每行须为正整数数组');
      }
      rows.add(r.cast<int>());
    }
    if (rows.any((r) => r.length != rows.first.length)) {
      throw FormatException('$id：rows 每行长度须一致');
    }
    final need = e['needGroups'];
    if (need is! int || need <= 0) {
      throw FormatException('$id：needGroups 须为正整数');
    }
    final learned = e['learned'];
    if (learned is! Map<String, dynamic> ||
        learned['title'] is! String ||
        learned['explain'] is! String) {
      throw FormatException('$id：learned 须含 title 与 explain');
    }
    final item = SumPickItem(
      id: id,
      knowledgePointId: kp,
      prompt: prompt,
      target: target,
      rows: rows,
      needGroups: need,
      learnedTitle: learned['title'] as String,
      learnedExplain: learned['explain'] as String,
      hint: e['hint'] as String?,
    );
    // 题目必须能过关：solution 里的矩形互不重叠、各自凑成目标数，组数不少于 needGroups。
    final sol = e['solution'];
    if (sol is! List || sol.length < need) {
      throw FormatException('$id：solution 组数不足 needGroups');
    }
    final used = <(int, int)>{};
    for (final s in sol) {
      if (s is! List || s.length != 4 || s.any((v) => v is! int)) {
        throw FormatException('$id：solution 每项须为 4 个整数');
      }
      final rect = SumPickRect(
        s[0] as int,
        s[1] as int,
        s[2] as int,
        s[3] as int,
      );
      if (rect.r0 < 0 ||
          rect.c0 < 0 ||
          rect.r1 >= item.rowCount ||
          rect.c1 >= item.colCount ||
          rect.r0 > rect.r1 ||
          rect.c0 > rect.c1) {
        throw FormatException('$id：solution 越界');
      }
      if (!judgeSumPick(item, used, rect)) {
        throw FormatException('$id：solution 里有框不成目标数');
      }
      for (var r = rect.r0; r <= rect.r1; r++) {
        for (var c = rect.c0; c <= rect.c1; c++) {
          if (!used.add((r, c))) throw FormatException('$id：solution 有重叠');
        }
      }
    }
    items.add(item);
  }
  if (items.isEmpty) throw const FormatException('items 不能为空');
  return items;
}

int parseSumPickGroupSize(String source) {
  final g = (jsonDecode(source) as Map<String, dynamic>)['groupSize'];
  if (g == null) return sumPickDefaultGroupSize;
  if (g is! int || g <= 0) throw const FormatException('groupSize 须为正整数');
  return g;
}
