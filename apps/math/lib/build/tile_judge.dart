// MA-104 方块拼放（面积与分数）判定模型：拖放原型阶段（设计见 docs/planning/round2-gameplay-refs-2026-12-24.md）。
// 目标区域是格子集合；形状块是相对格子集合，学生拖到某个锚点格放下。
// 判定只看格子：放不下时给出多出（越出目标区或压到别的块）与缺了（目标区未盖到）的格子，用于画面标注。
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
  });
  final String id;
  final String prompt;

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

/// 一句方向提示：只说「多了/缺了」，不说具体哪一格。
String tileFeedback(TileResult r) {
  if (r.correct) return '正好拼满，一格不多一格不少！';
  if (r.extra.isNotEmpty) return '有的块放出去了或叠在一起了，看看标红的格子。';
  return '还有格子没盖住，再放一块试试。';
}
