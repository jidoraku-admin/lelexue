import 'lesson_scope.dart';
import 'match_clear_round.dart' show MatchPair;

/// 三合一消除（EN-T-394 ①）：词、图、读音三张同组，沿用 match_clear.json 的 `units[<unitKey>].pairs`
/// （en、img、audio）。只取有图的词；去重后不足 [groups] 组时返回 null。
/// 给了 [lesson]（EN-T-485）时只出本课和已学过各课的词，本课词在前，不拿后面课的词凑数。
List<MatchPair>? tripleClearFromJson(
  Map<String, dynamic> json,
  String unitKey, {
  int groups = 3,
  int? lesson,
  int seed = 0,
}) {
  final u = (json['units'] as Map?)?[unitKey] as Map?;
  if (u == null) return null;
  final seen = <String>{};
  final out = <MatchPair>[];
  final tags = <String, int?>{};
  for (final p in (u['pairs'] as List? ?? const [])) {
    final m = p as Map;
    final en = m['en'] as String?, img = m['img'] as String?;
    if (en == null || en.isEmpty || img == null || img.isEmpty) continue;
    if (!seen.add(en)) continue;
    out.add(
      MatchPair(
        id: en,
        en: en,
        zh: m['zh'] as String? ?? '',
        img: img,
        audioId: m['audio'] as String? ?? en,
      ),
    );
    tags[en] = lessonTagOf(m);
  }
  final use = lesson == null
      ? out
      : scopeByLesson<MatchPair>(out, lesson, (p) => tags[p.id], seed: seed);
  return use.length < groups ? null : use;
}
