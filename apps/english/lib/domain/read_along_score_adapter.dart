import 'dart:math';

import 'read_along_score_round.dart';

/// 整句跟读（R10，决定 0082）：从 read_along_score.json 的 `units[<unitKey>].items`
/// 转为游戏项，代码里不写死任何课的内容。缺字段跳过；按 [seed] 确定性打乱，取 [count] 句。
List<ReadAlongScoreItem> readAlongScoreItemsFromJson(
  Map<String, dynamic> json,
  String unitKey, {
  int seed = 0,
  int count = 6,
}) {
  final u = (json['units'] as Map?)?[unitKey] as Map?;
  if (u == null) return const [];
  final items = <ReadAlongScoreItem>[];
  for (final e in (u['items'] as List? ?? const [])) {
    final m = e as Map;
    final id = m['id'] as String?;
    final en = m['en'] as String?;
    if (id == null || en == null || en.trim().isEmpty) continue;
    items.add(ReadAlongScoreItem(id: id, en: en, zh: m['zh'] as String? ?? ''));
  }
  items.shuffle(Random(seed));
  return items.take(count).toList();
}

/// 三档鼓励文案：数据里的 `tiers`（great / good / keepTrying）。没有则返回空表。
Map<String, String> readAlongTierTextsFromJson(Map<String, dynamic> json) => {
  for (final e in ((json['tiers'] as Map?) ?? const {}).entries)
    e.key as String: e.value as String,
};
