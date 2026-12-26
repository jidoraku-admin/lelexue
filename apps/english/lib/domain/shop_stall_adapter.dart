import 'dart:math';

import 'shop_stall_round.dart';

/// 摆摊找零（R4，决定 0082）：从 shop_stall.json 的 `units[<unitKey>]` 转为订单，
/// 代码里不写死任何课的内容。无该单元或订单缺字段/引用了货架上没有的货则跳过。
List<ShopStallOrder> shopStallOrdersFromJson(
  Map<String, dynamic> json,
  String unitKey, {
  int seed = 0,
  int count = 8,
}) {
  final u = (json['units'] as Map?)?[unitKey] as Map?;
  if (u == null) return const [];
  final shelf = [
    for (final g in (u['shelf'] as List? ?? const []))
      ShopStallGood(
        id: (g as Map)['id'] as String,
        label: g['label'] as String? ?? g['id'] as String,
        zh: g['zh'] as String? ?? '',
        price: (g['price'] as num?)?.toInt() ?? 0,
      ),
  ];
  final ids = shelf.map((g) => g.id).toSet();
  final orders = <ShopStallOrder>[];
  for (final t in (u['orders'] as List? ?? const [])) {
    final m = t as Map;
    final sentence = m['sentence'] as String?;
    final rawWants = m['wants'] as Map?;
    if (sentence == null || rawWants == null || rawWants.isEmpty) continue;
    final wants = <String, int>{
      for (final e in rawWants.entries)
        e.key as String: (e.value as num).toInt(),
    };
    final total = wants.values.fold(0, (a, b) => a + b);
    // 柜台格最多 6 个；要的货须都在货架上。
    if (wants.values.any((v) => v < 1) ||
        total > 6 ||
        !wants.keys.every(ids.contains)) {
      continue;
    }
    orders.add(
      ShopStallOrder(
        customer: m['customer'] as String? ?? 'customer',
        sentence: sentence,
        wants: wants,
        shelf: shelf,
        audioId: m['audio'] as String? ?? sentence,
      ),
    );
  }
  orders.shuffle(Random(seed));
  return orders.take(count).toList();
}
