// MA-104 方块拼放（面积与分数）判定模型：拖放原型阶段（设计见 docs/planning/round2-gameplay-refs-2026-12-24.md）。
// 目标区域是格子集合；形状块是相对格子集合，学生拖到某个锚点格放下。
// 判定只看格子：放不下时给出多出（越出目标区或压到别的块）与缺了（目标区未盖到）的格子，用于画面标注。
import 'dart:convert';

import '../catalog/kp_id.dart';

typedef Cell = (int row, int col);

class TilePiece {
  const TilePiece({required this.id, required this.cells});
  final String id;

  /// 相对锚点的格子偏移，至少一格。
  final List<Cell> cells;

  int get area => cells.length;

  Set<Cell> at(Cell anchor) => {
    for (final c in cells) (anchor.$1 + c.$1, anchor.$2 + c.$2),
  };
}

class TileItem {
  const TileItem({
    required this.id,
    required this.prompt,
    required this.target,
    required this.pieces,
    this.knowledgePointId = '',
  });
  final String id;
  final String prompt;
  final String knowledgePointId;

  /// 要拼满的目标格子。
  final Set<Cell> target;
  final List<TilePiece> pieces;

  int get targetArea => target.length;
}

class TileResult {
  const TileResult({
    required this.correct,
    required this.extra,
    required this.missing,
  });
  final bool correct;

  /// 越出目标区或被两块同时盖住的格子（画面上标「多了」）。
  final Set<Cell> extra;

  /// 目标区里还没盖到的格子（画面上标「缺了」）。
  final Set<Cell> missing;
}

/// [placed]：块 id → 锚点格。未放置的块不出现；块 id 不在题里的忽略。
TileResult judgeTiles(TileItem item, Map<String, Cell> placed) {
  final covered = <Cell>{};
  final extra = <Cell>{};
  for (final p in item.pieces) {
    final anchor = placed[p.id];
    if (anchor == null) continue;
    for (final c in p.at(anchor)) {
      if (!item.target.contains(c) || !covered.add(c)) extra.add(c);
    }
  }
  final missing = item.target.difference(covered);
  return TileResult(
    correct: extra.isEmpty && missing.isEmpty,
    extra: extra,
    missing: missing,
  );
}

Set<Cell> _grid(Object? v, String id, String what) {
  if (v is! List || v.isEmpty || v.any((e) => e is! String)) {
    throw FormatException('$id：$what 须为非空字符串数组');
  }
  return {
    for (final (r, line) in v.cast<String>().indexed)
      for (final (c, ch) in line.split('').indexed)
        if (ch == '#') (r, c),
  };
}

/// 解析 math-g3-unit06-tile-items.json：target、pieces[].shape 用字符串行，`#` 是格、其余是空。
/// 块的总格数须等于目标格数（拼得满、不多余）。格式不合法抛 [FormatException]。
List<TileItem> parseTileItems(String source) {
  final decoded = jsonDecode(source);
  if (decoded is! Map<String, dynamic> || decoded['items'] is! List) {
    throw const FormatException('根节点须含 items 数组');
  }
  final seen = <String>{};
  final items = <TileItem>[];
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
    if (e['itemType'] != 'math.build' ||
        (e['variant'] != 'tile_fraction' && e['variant'] != 'tile_area')) {
      throw FormatException(
        '$id：itemType 须为 math.build，variant 须为 tile_fraction 或 tile_area',
      );
    }
    if (!seen.add(id)) throw FormatException('$id：id 重复');
    if (!isValidKnowledgePointId(kp)) {
      throw FormatException('$id：knowledgePoint 格式不合法');
    }
    final target = _grid(e['target'], id, 'target');
    final rawPieces = e['pieces'];
    if (target.isEmpty || rawPieces is! List || rawPieces.isEmpty) {
      throw FormatException('$id：target 与 pieces 不能为空');
    }
    final pieces = <TilePiece>[];
    for (final p in rawPieces) {
      if (p is! Map<String, dynamic> || p['id'] is! String) {
        throw FormatException('$id：每个块须有字符串 id');
      }
      final cells = _grid(p['shape'], id, 'shape');
      if (cells.isEmpty) throw FormatException('$id：块至少一格');
      pieces.add(TilePiece(id: p['id'] as String, cells: cells.toList()));
    }
    if (pieces.fold<int>(0, (s, p) => s + p.area) != target.length) {
      throw FormatException('$id：块的总格数须等于目标格数');
    }
    items.add(
      TileItem(
        id: id,
        prompt: prompt,
        target: target,
        pieces: pieces,
        knowledgePointId: kp,
      ),
    );
  }
  return items;
}

/// 一句方向提示：只说「多了/缺了」，不说具体哪一格。
String tileFeedback(TileResult r) {
  if (r.correct) return '正好拼满，一格不多一格不少！';
  if (r.extra.isNotEmpty) return '有的块放出去了或叠在一起了，看看标红的格子。';
  return '还有格子没盖住，再放一块试试。';
}
