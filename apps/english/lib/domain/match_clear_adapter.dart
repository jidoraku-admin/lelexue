import 'lesson_scope.dart';
import 'match_clear_round.dart';

/// 消除配对（R6，决定 0082）：从 match_clear.json 的 `units[<unitKey>]` 取棋盘大小与词对，
/// 代码里不写死任何课的内容。字段：grid=[行,列]，pairs[].{en, zh, img, audio}。
/// 缺单元、网格非正偶数或词对不足以铺满时返回 null。
({int rows, int cols, List<MatchPair> pairs})? matchClearFromJson(
  Map<String, dynamic> json,
  String unitKey, {
  int? lesson,
  int seed = 0,
}) {
  final u = (json['units'] as Map?)?[unitKey] as Map?;
  if (u == null) return null;
  final grid = u['grid'] as List?;
  if (grid == null || grid.length != 2) return null;
  final rows = grid[0] as int, cols = grid[1] as int;
  if (rows <= 0 || cols <= 0 || rows.isOdd || cols.isOdd) return null;
  final seen = <String>{};
  final pairs = <MatchPair>[];
  final tags = <String, int?>{};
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
        group: m['group'] as String? ?? '',
      ),
    );
    tags[en] = lessonTagOf(m);
  }
  var useRows = rows, useCols = cols;
  var usePairs = pairs;
  if (lesson != null) {
    // 只出本课和已学过各课的词对；词对不够铺满时缩小棋盘（两行，列数为偶数），不拿后面课的词凑数。
    usePairs = scopeByLesson<MatchPair>(
      pairs,
      lesson,
      (p) => tags[p.id],
      seed: seed,
    );
    // 近义词不同盘：先去掉同组重复，再看够不够铺满。
    usePairs = pickDistinctGroups(usePairs, usePairs.length, strict: true);
    if (usePairs.length < rows * cols ~/ 2) {
      final n = usePairs.length - usePairs.length % 2;
      if (n < 2) return null;
      useRows = 2;
      useCols = n;
    }
  }
  if (usePairs.length < useRows * useCols ~/ 2) return null;
  // 给了课号时先按「本课优先」取够一盘，棋盘里的词对不再被随机换成别的课的词。
  if (lesson != null) usePairs = usePairs.take(useRows * useCols ~/ 2).toList();
  return (rows: useRows, cols: useCols, pairs: usePairs);
}
