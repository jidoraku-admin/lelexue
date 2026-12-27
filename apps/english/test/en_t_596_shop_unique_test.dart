import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/shop_order_round.dart';

// EN-T-596：同一轮商店里不出重复订单（如 Dog and rabbit 与 Rabbit and dog）。
void main() {
  test('同一轮 4 单互不相同（不分先后）', () {
    final goods = [
      for (final w in ['dog', 'cat', 'rabbit', 'fish', 'bird', 'panda'])
        ShopGood(w, w),
    ];
    for (var seed = 0; seed < 200; seed++) {
      final r = ShopOrderRound(goods, seed: seed);
      final keys = {
        for (final o in r.orders)
          (o.wanted.map((g) => g.en).toList()..sort()).join('|'),
      };
      expect(keys.length, r.orders.length, reason: 'seed $seed 有重复订单');
    }
  });
}
