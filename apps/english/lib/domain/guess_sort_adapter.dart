import 'guess_sort_round.dart';

/// 分拣篮（R8，决定 0082）：从 guess_sort.json 的 `units[<unitKey>].sets` 取数据，
/// 代码里不写死任何课的内容。缺单元返回空；篮子/物件数不合规或归属未知的组跳过。
List<SortSet> sortSetsFromJson(Map<String, dynamic> json, String unitKey) {
  final u = (json['units'] as Map?)?[unitKey] as Map?;
  if (u == null) return const [];
  final out = <SortSet>[];
  final seen = <String>{};
  for (final raw in (u['sets'] as List? ?? const [])) {
    final m = raw as Map;
    final id = m['id'] as String?;
    if (id == null || id.isEmpty || !seen.add(id)) continue;
    final groups = [
      for (final g in (m['groups'] as List? ?? const []))
        if (g is Map && g['id'] is String && g['label'] is String)
          SortBasket(id: g['id'] as String, label: g['label'] as String),
    ];
    final gids = groups.map((g) => g.id).toSet();
    final items = <SortThing>[];
    final itemIds = <String>{};
    for (final i in (m['items'] as List? ?? const [])) {
      if (i is! Map) continue;
      final iid = i['id'] as String?;
      final word = i['word'] as String?;
      final group = i['group'] as String?;
      if (iid == null || word == null || group == null) continue;
      if (!gids.contains(group) || !itemIds.add(iid)) continue;
      items.add(
        SortThing(
          id: iid,
          word: word,
          group: group,
          hint: i['hint'] as String? ?? '',
          zh: i['zh'] as String? ?? '',
        ),
      );
    }
    if (groups.length < 2 || groups.length > 3) continue;
    if (groups.length != gids.length) continue;
    if (items.length < 4 || items.length > 10) continue;
    out.add(
      SortSet(
        id: id,
        title: m['title'] as String? ?? '',
        groups: groups,
        items: items,
      ),
    );
  }
  return out;
}
