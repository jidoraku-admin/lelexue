import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/shop_stall_adapter.dart';
import 'package:lelexue_english/domain/shop_stall_round.dart';

const _shelf = [
  ShopStallGood(id: 'pen', label: 'pen'),
  ShopStallGood(id: 'book', label: 'book'),
  ShopStallGood(id: 'bag', label: 'bag'),
];

ShopStallOrder _order(Map<String, int> wants) => ShopStallOrder(
  customer: 'c',
  sentence: 'Please.',
  wants: wants,
  shelf: _shelf,
);

void _fill(ShopStallRound r, Map<String, int> wants) {
  var i = 0;
  wants.forEach((g, n) {
    for (var k = 0; k < n; k++) {
      r.engine.place('c${i++}', '$g#$k');
    }
  });
}

void main() {
  test('摆对进下一单，一组结束给出已学句型', () {
    final r = ShopStallRound(
      orders: [
        _order({'pen': 2}),
        _order({'book': 1, 'bag': 1}),
      ],
    );
    _fill(r, {'pen': 2});
    expect(r.submit(), isTrue);
    expect(r.isFinished, isFalse);
    r.next();
    _fill(r, {'book': 1, 'bag': 1});
    expect(r.submit(), isTrue);
    expect(r.isFinished, isTrue);
    expect(r.learned.length, 2);
  });

  test('数量不对或货不对：不结束、不扣分，可重摆', () {
    final r = ShopStallRound(
      orders: [
        _order({'pen': 2}),
      ],
    );
    r.engine.place('c0', 'pen#0');
    r.engine.place('c1', 'book#0');
    expect(r.submit(), isFalse);
    expect(r.orderDone, isFalse);
    expect(r.scorer.score, 0);
    r.engine.clear();
    _fill(r, {'pen': 2});
    expect(r.submit(), isTrue);
  });

  test('摆错 2 次降档：收走干扰货，后面的单也只留要的货', () {
    final r = ShopStallRound(
      orders: [
        _order({'pen': 1}),
        _order({'book': 1}),
      ],
    );
    expect(r.engine.config.parts.length, 3);
    r.engine.place('c0', 'book#0');
    r.submit();
    expect(r.simplified, isFalse);
    r.engine.clear();
    r.engine.place('c0', 'bag#0');
    r.submit();
    expect(r.simplified, isTrue);
    expect(r.justSimplified, isTrue);
    expect(r.engine.config.parts.map((p) => p.id), ['pen#0']);
    _fill(r, {'pen': 1});
    expect(r.submit(), isTrue);
    r.next();
    expect(r.engine.config.parts.map((p) => p.id), ['book#0']);
  });

  test('适配层：缺单元返回空，跳过缺字段、超 6 件或货架没有的订单', () {
    final json = {
      'units': {
        'u': {
          'shelf': [
            {'id': 'pen', 'label': 'pen'},
          ],
          'orders': [
            {
              'sentence': 'One pen.',
              'wants': {'pen': 1},
            },
            {
              'sentence': 'x',
              'wants': {'ghost': 1},
            },
            {
              'sentence': 'y',
              'wants': {'pen': 7},
            },
            {'sentence': 'z'},
          ],
        },
      },
    };
    expect(shopStallOrdersFromJson(json, 'zzz'), isEmpty);
    expect(shopStallOrdersFromJson(json, 'u').length, 1);
  });

  final data =
      jsonDecode(File('assets/data/pep/shop_stall.json').readAsStringSync())
          as Map<String, dynamic>;
  for (final n in [1, 2, 3]) {
    test('数据驱动：Unit $n 不改代码即可玩', () {
      final orders = shopStallOrdersFromJson(data, 'unit$n', seed: 3);
      expect(orders, isNotEmpty);
      expect(orders.length, lessThanOrEqualTo(8));
      final r = ShopStallRound(orders: orders);
      for (var i = 0; i < orders.length; i++) {
        _fill(r, r.current.wants);
        expect(r.submit(), isTrue, reason: r.current.sentence);
        r.next();
      }
      expect(r.isFinished, isTrue);
      expect(r.learned.length, orders.length);
    });
  }
}
