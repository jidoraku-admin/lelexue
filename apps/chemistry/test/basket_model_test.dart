import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/basket_model.dart';

const _file = 'assets/rj/g9a/data/chemistry_basket.json';

BasketQuestion _q() =>
    parseBasketQuestions(File(_file).readAsStringSync()).first;

String _mut(void Function(Map q) f) {
  final m = jsonDecode(File(_file).readAsStringSync()) as Map;
  f((m['questions'] as List).first as Map);
  return jsonEncode(m);
}

void main() {
  test('数据：能解析、id 不重复、每个篮子都有物品、每组数量在范围内', () {
    final qs = parseBasketQuestions(File(_file).readAsStringSync());
    expect(qs, isNotEmpty);
    expect({for (final q in qs) q.id}.length, qs.length);
    for (final q in qs) {
      expect(q.groupSize, inInclusiveRange(5, 6));
      for (final b in q.baskets) {
        expect(q.items.any((i) => i.basketId == b.id), isTrue);
      }
    }
  });

  test('判定：熔化类放物理判对，放化学判错；顺序无关', () {
    final q = _q();
    final ice = q.items.firstWhere((i) => i.label.contains('冰块'));
    expect(judgeBasket(q, {ice.id: 'physical'}).correctIds, {ice.id});
    expect(judgeBasket(q, {ice.id: 'chemical'}).wrongIds, {ice.id});
    final all = {for (final i in q.items) i.id: i.basketId};
    final rev = {for (final i in q.items.reversed) i.id: i.basketId};
    expect(judgeBasket(q, all).allCorrect, isTrue);
    expect(judgeBasket(q, rev).correctIds, judgeBasket(q, all).correctIds);
  });

  test('判定：空、过少只算已放的，非法篮子判错', () {
    final q = _q();
    expect(judgeBasket(q, {}).correctIds, isEmpty);
    expect(judgeBasket(q, {}).wrongIds, isEmpty);
    expect(judgeBasket(q, {q.items.first.id: 'nope'}).wrongIds, {
      q.items.first.id,
    });
  });

  test('非法数据抛 FormatException', () {
    expect(() => parseBasketQuestions('不是 JSON'), throwsFormatException);
    expect(() => parseBasketQuestions('{}'), throwsFormatException);
    expect(
      () => parseBasketQuestions(
        _mut((q) => ((q['items'] as List).first as Map)['basketId'] = 'x'),
      ),
      throwsFormatException,
    );
    expect(
      () => parseBasketQuestions(_mut((q) => q['groupSize'] = 99)),
      throwsFormatException,
    );
    expect(
      () => parseBasketQuestions(
        _mut((q) {
          final items = q['items'] as List;
          (items[1] as Map)['id'] = (items[0] as Map)['id'];
        }),
      ),
      throwsFormatException,
    );
  });
}
