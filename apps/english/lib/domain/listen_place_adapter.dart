import 'dart:math';

import 'listen_place_round.dart';

/// 听音摆放（R3，决定 0082）：从 listen_place.json 的 `units[<unitKey>]` 转为游戏项，
/// 代码里不写死任何课的内容。无该单元或任务缺字段则跳过。一局取 [count] 题，按 [seed] 确定性打乱。
List<ListenPlaceItem> listenPlaceItemsFromJson(
  Map<String, dynamic> json,
  String unitKey, {
  int seed = 0,
  int count = 8,
}) {
  final u = (json['units'] as Map?)?[unitKey] as Map?;
  if (u == null) return const [];
  final slots = [
    for (final s in (u['slots'] as List? ?? const []))
      ListenPlaceSlot(
        id: (s as Map)['id'] as String,
        label: s['label'] as String? ?? s['id'] as String,
        zh: s['zh'] as String? ?? '',
      ),
  ];
  final ids = slots.map((s) => s.id).toSet();
  final items = <ListenPlaceItem>[];
  for (final t in (u['tasks'] as List? ?? const [])) {
    final m = t as Map;
    final item = m['item'] as String?;
    final slot = m['slot'] as String?;
    final prompt = m['prompt'] as String?;
    if (item == null || slot == null || prompt == null || !ids.contains(slot)) {
      continue;
    }
    final opts = [
      for (final o in (m['options'] as List? ?? const [])) o as String,
    ];
    if (!opts.contains(item)) opts.insert(0, item);
    // 引擎要求物品数不少于位置数；降档还需要至少 2 个位置、2 个物品。
    if (opts.length < slots.length || slots.length < 2 || opts.length < 2) {
      continue;
    }
    items.add(
      ListenPlaceItem(
        item: item,
        slot: slot,
        prompt: prompt,
        options: opts,
        slots: slots,
        audioId: m['audio'] as String? ?? prompt,
      ),
    );
  }
  items.shuffle(Random(seed));
  return items.take(count).toList();
}
