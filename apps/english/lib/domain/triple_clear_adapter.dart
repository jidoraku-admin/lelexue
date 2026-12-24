import 'match_clear_round.dart' show MatchPair;

/// 三合一消除（EN-T-394 ①）：词、图、读音三张同组，沿用 match_clear.json 的 `units[<unitKey>].pairs`
/// （en、img、audio）。只取有图的词；去重后不足 [groups] 组时返回 null。
List<MatchPair>? tripleClearFromJson(
  Map<String, dynamic> json,
  String unitKey, {
  int groups = 3,
}) {
  final u = (json['units'] as Map?)?[unitKey] as Map?;
  if (u == null) return null;
  final seen = <String>{};
  final out = <MatchPair>[];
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
  }
  return out.length < groups ? null : out;
}
