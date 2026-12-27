/// 商店交易（EN-T-392 ⑥）：顾客点单，玩家从货架上挑出对应商品放进篮子再成交。
/// 每单 [perOrder] 件商品，货架最多 [shelfSize] 件（含干扰）；成交不对会指出哪几件错，
/// 可重挑，每单首次成交就对才算「一次做对」。
library;

import 'dart:math';

class ShopGood {
  const ShopGood(this.en, this.zh);
  final String en;
  final String zh;
}

class ShopOrder {
  ShopOrder(this.wanted, this.shelf);
  final List<ShopGood> wanted;
  final List<ShopGood> shelf;
}

class ShopOrderRound {
  ShopOrderRound(
    List<ShopGood> goods, {
    int seed = 0,
    int orders = 4,
    this.perOrder = 2,
    this.shelfSize = 6,
  }) {
    if (goods.length < perOrder + 1) {
      this.orders = const [];
      return;
    }
    final rnd = Random(seed);
    final list = <ShopOrder>[];
    final seen = <String>{};
    for (var i = 0; i < orders; i++) {
      late List<ShopGood> shelf;
      late List<ShopGood> wanted;
      // 同一轮里不出重复的订单（如 Dog and rabbit 与 Rabbit and dog）：重抽，抽不出新的再接受重复。
      for (var tries = 0; tries < 20; tries++) {
        final p = [...goods]..shuffle(rnd);
        shelf = p.take(min(shelfSize, p.length)).toList();
        wanted = shelf.take(perOrder).toList();
        final key = (wanted.map((g) => g.en).toList()..sort()).join('|');
        if (seen.add(key)) break;
      }
      shelf.shuffle(rnd);
      list.add(ShopOrder(wanted, shelf));
    }
    this.orders = list;
  }

  final int perOrder;
  final int shelfSize;
  late final List<ShopOrder> orders;
  int index = 0;
  int firstTryCorrect = 0;
  int _wrongOnThis = 0;
  final List<ShopGood> _basket = [];

  int get total => orders.length;
  bool get finished => index >= orders.length;
  ShopOrder get current => orders[index];
  List<ShopGood> get basket => List.unmodifiable(_basket);

  /// 点货架上的商品：不在篮子里就放进去，已在篮子里就拿出来。
  void toggle(ShopGood g) {
    if (finished) return;
    if (!_basket.remove(g)) _basket.add(g);
  }

  /// 篮子里不属于本单的商品。
  List<ShopGood> get wrongItems => [
    for (final g in _basket)
      if (!current.wanted.contains(g)) g,
  ];

  /// 本单还缺的商品。
  List<ShopGood> get missing => [
    for (final g in current.wanted)
      if (!_basket.contains(g)) g,
  ];

  /// 点「成交」：篮子与订单完全一致才成交并进入下一单；返回是否成交。篮子为空不算一次尝试。
  bool submit() {
    if (finished || _basket.isEmpty) return false;
    if (wrongItems.isEmpty && missing.isEmpty) {
      if (_wrongOnThis == 0) firstTryCorrect++;
      index++;
      _wrongOnThis = 0;
      _basket.clear();
      return true;
    }
    _wrongOnThis++;
    return false;
  }

  List<ShopGood> get learned {
    final seen = <String>{};
    return [
      for (final o in orders)
        for (final g in o.wanted)
          if (seen.add(g.en)) g,
    ];
  }
}
