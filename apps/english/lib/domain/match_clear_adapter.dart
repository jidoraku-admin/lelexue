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

/// 一局消除配对的若干关（EN-T-507）：由 4 对起逐关加到 6、8、10 对，每关一个棋盘；
/// 词对只来自本课和已学各课（课内玩法）或整个单元，本课词在前；后两关起从全部词对里
/// 挑拼写相近（如 cat/cap）的词对放同一盘，更容易混。词对少于一关就只出一关。
/// 缺单元或词对不足 2 对时返回 null。
List<({int rows, int cols, List<MatchPair> pairs})>? matchClearLevelsFromJson(
  Map<String, dynamic> json,
  String unitKey, {
  int? lesson,
  int seed = 0,
}) {
  final u = (json['units'] as Map?)?[unitKey] as Map?;
  if (u == null) return null;
  final seen = <String>{};
  final all = <MatchPair>[];
  final tags = <String, int?>{};
  for (final p in (u['pairs'] as List? ?? const [])) {
    final m = p as Map;
    final en = m['en'] as String?, zh = m['zh'] as String?;
    if (en == null || zh == null || en.isEmpty || zh.isEmpty) continue;
    if (!seen.add(en)) continue;
    all.add(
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
  var pool = all;
  if (lesson != null) {
    // 本课优先，前面课的词对最多补 4 对（EN-T-806，首轮减量）。
    pool = scopeByLessonCapped<MatchPair>(
      all,
      lesson,
      (p) => tags[p.id],
      seed: seed,
      maxPrior: 4,
    );
  }
  // 近义词不同盘：同组只留一个。
  pool = pickDistinctGroups(pool, pool.length, strict: true);
  if (pool.length < 2) return null;
  // 课内玩法首轮只出 4、6 对两关（共 10 对，首轮减量，EN-T-806）；整单元玩法（没给课号）不受限。
  final sizes = lesson != null && pool.length >= 6
      ? [4, 6]
      : pool.length >= 10
      ? [4, 6, 8, 10]
      : pool.length >= 8
      ? [4, 6, 8]
      : pool.length >= 6
      ? [4, 6]
      : pool.length >= 5
      ? [4, 5]
      : [pool.length];
  final out = <({int rows, int cols, List<MatchPair> pairs})>[];
  var next = 0;
  for (var level = 0; level < sizes.length; level++) {
    final n = sizes[level];
    List<MatchPair> chosen;
    if (level >= 1 && level >= sizes.length - 2 && pool.length > n) {
      // 易混关：从还没出过的词对里挑一个起点，再按拼写相近程度往上凑。
      final start = next < pool.length ? pool[next] : pool[level % pool.length];
      final rest = [...pool]..remove(start);
      rest.sort(
        (a, b) => _spellDistance(
          start.en,
          a.en,
        ).compareTo(_spellDistance(start.en, b.en)),
      );
      chosen = [start, ...rest.take(n - 1)];
    } else {
      chosen = [for (var i = 0; i < n; i++) pool[(next + i) % pool.length]];
    }
    next += n;
    final cols = n.isEven ? 4 : 2;
    final rows = (n * 2) ~/ cols;
    out.add((rows: rows, cols: cols, pairs: chosen));
  }
  return out;
}

/// 两个词的拼写差异（编辑距离），用来挑形近的易混词对。
int _spellDistance(String a, String b) {
  final x = a.toLowerCase(), y = b.toLowerCase();
  var prev = List<int>.generate(y.length + 1, (i) => i);
  for (var i = 1; i <= x.length; i++) {
    final cur = List<int>.filled(y.length + 1, 0)..[0] = i;
    for (var j = 1; j <= y.length; j++) {
      final cost = x[i - 1] == y[j - 1] ? 0 : 1;
      cur[j] = [
        prev[j] + 1,
        cur[j - 1] + 1,
        prev[j - 1] + cost,
      ].reduce((m, v) => v < m ? v : m);
    }
    prev = cur;
  }
  return prev[y.length];
}
