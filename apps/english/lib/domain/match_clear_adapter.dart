import 'match_clear_round.dart';

/// 消除配对（R6，决定 0082）：从 match_clear.json 的 `units[<unitKey>]` 取棋盘大小与词对，
/// 代码里不写死任何课的内容。字段：grid=[行,列]，pairs[].{en, zh, img, audio}。
/// 缺单元、网格非正偶数或词对不足以铺满时返回 null。
({int rows, int cols, List<MatchPair> pairs})? matchClearFromJson(
  Map<String, dynamic> json,
  String unitKey,
) {
  final u = (json['units'] as Map?)?[unitKey] as Map?;
  if (u == null) return null;
  final grid = u['grid'] as List?;
  if (grid == null || grid.length != 2) return null;
  final rows = grid[0] as int, cols = grid[1] as int;
  if (rows <= 0 || cols <= 0 || rows.isOdd || cols.isOdd) return null;
  final seen = <String>{};
  final pairs = <MatchPair>[];
  for (final p in (u['pairs'] as List? ?? const [])) {
    final m = p as Map;
    final en = m['en'] as String?, zh = m['zh'] as String?;
    if (en == null || zh == null || en.isEmpty || zh.isEmpty) continue;
    if (!seen.add(en)) continue;
    pairs.add(
      MatchPair(
        id: en,
        en: en,
        zh: zh,
        img: m['img'] as String? ?? '',
        audioId: m['audio'] as String? ?? en,
      ),
    );
  }
  if (pairs.length < rows * cols ~/ 2) return null;
  return (rows: rows, cols: cols, pairs: pairs);
}
