import 'dart:convert';

import 'package:flutter/services.dart' show AssetBundle;

import 'chemistry_edition.dart';

/// C-R1 分类篮的数据与判定（纯 Dart）。新课只填 JSON：篮子、物品、判断依据都在数据里。
String get basketAssetPath => chemistryAssetPath('data/chemistry_basket.json');

class Basket {
  const Basket({required this.id, required this.label, required this.hint});
  final String id;
  final String label;

  /// 篮子外框显示的判断依据。
  final String hint;
}

class BasketItem {
  const BasketItem({
    required this.id,
    required this.label,
    required this.basketId,
    required this.reason,
    this.illustration = '',
  });
  final String id;
  final String label;
  final String illustration;
  final String basketId;
  final String reason;
}

class BasketQuestion {
  const BasketQuestion({
    required this.id,
    required this.knowledgePointId,
    required this.level,
    required this.title,
    required this.baskets,
    required this.items,
    required this.groupSize,
    required this.safety,
    required this.explain,
    required this.retryHint,
  });
  final String id;
  final String knowledgePointId;
  final int level;
  final String title;
  final List<Basket> baskets;
  final List<BasketItem> items;
  final int groupSize;
  final String safety;
  final String explain;

  /// 放错时的方向提示（只提示判据，不泄露答案）。
  final String retryHint;
}

class BasketResult {
  const BasketResult({required this.correctIds, required this.wrongIds});
  final Set<String> correctIds;
  final Set<String> wrongIds;
  bool get allCorrect => wrongIds.isEmpty;
}

/// 判定：只看已放置的物品；未放的不算对也不算错。顺序无关。
BasketResult judgeBasket(BasketQuestion q, Map<String, String> itemToBasket) {
  final ok = <String>{};
  final bad = <String>{};
  for (final it in q.items) {
    final b = itemToBasket[it.id];
    if (b == null) continue;
    (b == it.basketId ? ok : bad).add(it.id);
  }
  return BasketResult(correctIds: ok, wrongIds: bad);
}

List<BasketQuestion> parseBasketQuestions(String raw) {
  final Object? root;
  try {
    root = jsonDecode(raw);
  } on FormatException catch (e) {
    throw FormatException('分类篮数据不是合法 JSON：${e.message}');
  }
  if (root is! Map || root['questions'] is! List) {
    throw const FormatException('分类篮数据缺少 questions');
  }
  final ids = <String>{};
  final out = <BasketQuestion>[];
  for (final r in root['questions'] as List) {
    if (r is! Map) throw const FormatException('题目项须为对象');
    final id = _str(r, 'id');
    if (!ids.add(id)) throw FormatException('题目 id 重复：$id');
    final baskets = <Basket>[];
    final bl = r['baskets'];
    if (bl is! List || bl.length < 2) {
      throw FormatException('$id 至少要有两个篮子');
    }
    for (final b in bl) {
      if (b is! Map) throw FormatException('$id 篮子项须为对象');
      baskets.add(
        Basket(
          id: _str(b, 'id'),
          label: _str(b, 'label'),
          hint: _str(b, 'hint'),
        ),
      );
    }
    final basketIds = {for (final b in baskets) b.id};
    if (basketIds.length != baskets.length) {
      throw FormatException('$id 篮子 id 重复');
    }
    final il = r['items'];
    if (il is! List || il.isEmpty) throw FormatException('$id 缺少 items');
    final itemIds = <String>{};
    final items = <BasketItem>[];
    for (final i in il) {
      if (i is! Map) throw FormatException('$id 物品项须为对象');
      final iid = _str(i, 'id');
      if (!itemIds.add(iid)) throw FormatException('$id 物品 id 重复：$iid');
      final bid = _str(i, 'basketId');
      if (!basketIds.contains(bid)) {
        throw FormatException('$id 物品 $iid 的 basketId 不在 baskets：$bid');
      }
      items.add(
        BasketItem(
          id: iid,
          label: _str(i, 'label'),
          illustration: (i['illustration'] as String?) ?? '',
          basketId: bid,
          reason: _str(i, 'reason'),
        ),
      );
    }
    for (final b in baskets) {
      if (!items.any((i) => i.basketId == b.id)) {
        throw FormatException('$id 篮子 ${b.id} 没有对应物品');
      }
    }
    final gs = (r['groupSize'] as num?)?.toInt() ?? items.length;
    if (gs < 1 || gs > items.length) {
      throw FormatException('$id groupSize 不合法：$gs');
    }
    out.add(
      BasketQuestion(
        id: id,
        knowledgePointId: _str(r, 'knowledgePointId'),
        level: (r['level'] as num?)?.toInt() ?? 1,
        title: _str(r, 'title'),
        baskets: baskets,
        items: items,
        groupSize: gs,
        safety: (r['safety'] as String?) ?? '',
        explain: _str(r, 'explain'),
        retryHint: _str(r, 'retryHint'),
      ),
    );
  }
  if (out.isEmpty) throw const FormatException('分类篮数据为空');
  return out;
}

String _str(Map m, String k) {
  final v = m[k];
  if (v is! String || v.trim().isEmpty) throw FormatException('缺少字段 $k');
  return v;
}

Future<List<BasketQuestion>> loadBasketQuestions(AssetBundle bundle) async =>
    parseBasketQuestions(await bundle.loadString(basketAssetPath));
