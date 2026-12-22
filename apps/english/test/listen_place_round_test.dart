import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/listen_place_adapter.dart';
import 'package:lelexue_english/domain/listen_place_round.dart';

const _slots = [
  ListenPlaceSlot(id: 'desk', label: 'desk'),
  ListenPlaceSlot(id: 'bag', label: 'bag'),
];

ListenPlaceItem _item(String item, String slot) => ListenPlaceItem(
  item: item,
  slot: slot,
  prompt: 'Put the $item.',
  options: [item, 'other'],
  slots: _slots,
);

void main() {
  test('摆对进下一题，一组结束给出已学物品', () {
    final r = ListenPlaceRound(
      items: [_item('cat', 'desk'), _item('dog', 'bag')],
    );
    r.engine.place('desk', 'cat');
    expect(r.submit(), isTrue);
    expect(r.itemDone, isTrue);
    expect(r.isFinished, isFalse);
    r.next();
    r.engine.place('bag', 'dog');
    expect(r.submit(), isTrue);
    expect(r.isFinished, isTrue);
    expect(r.learned.map((e) => e.item), ['cat', 'dog']);
  });

  test('摆错位置：不结束、不扣分，可重摆', () {
    final r = ListenPlaceRound(items: [_item('cat', 'desk')]);
    r.engine.place('bag', 'cat');
    expect(r.submit(), isFalse);
    expect(r.itemDone, isFalse);
    expect(r.scorer.score, 0);
    r.engine.clear();
    r.engine.place('desk', 'cat');
    expect(r.submit(), isTrue);
  });

  test('摆错 2 次降档：拿走干扰物，后面的题也只留目标物品', () {
    final r = ListenPlaceRound(
      items: [_item('cat', 'desk'), _item('dog', 'bag')],
    );
    r.engine.place('bag', 'cat');
    r.submit();
    expect(r.simplified, isFalse);
    r.engine.clear();
    r.engine.place('bag', 'other');
    r.submit();
    expect(r.simplified, isTrue);
    expect(r.justSimplified, isTrue);
    r.engine.place('desk', 'cat');
    expect(r.submit(), isTrue);
    r.next();
    expect(r.engine.placements, isEmpty);
    r.engine.place('bag', 'dog');
    expect(r.submit(), isTrue);
  });

  test('适配层：缺单元返回空，跳过缺字段或位置不存在的任务', () {
    final json = {
      'units': {
        'u': {
          'slots': [
            {'id': 'desk', 'label': 'desk'},
            {'id': 'bag', 'label': 'bag'},
          ],
          'tasks': [
            {
              'item': 'cat',
              'slot': 'desk',
              'prompt': 'Put the cat.',
              'options': ['dog'],
            },
            {'item': 'dog', 'slot': 'nowhere', 'prompt': 'x'},
            {'item': 'bird', 'slot': 'desk'},
          ],
        },
      },
    };
    expect(listenPlaceItemsFromJson(json, 'zzz'), isEmpty);
    final items = listenPlaceItemsFromJson(json, 'u');
    expect(items.map((e) => e.item), ['cat']);
    expect(items.single.options, contains('cat'));
  });

  final data = jsonDecode(
    File('assets/data/pep/listen_place.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  for (final n in [1, 2, 3]) {
    test('数据驱动：Unit $n 不改代码即可玩', () {
      final items = listenPlaceItemsFromJson(data, 'unit$n', seed: 3);
      expect(items, isNotEmpty);
      expect(items.length, lessThanOrEqualTo(8));
      final r = ListenPlaceRound(items: items);
      for (var i = 0; i < items.length; i++) {
        r.engine.place(r.current.slot, r.current.item);
        expect(r.submit(), isTrue, reason: r.current.prompt);
        r.next();
      }
      expect(r.isFinished, isTrue);
      expect(r.learned.length, items.length);
    });
  }
}
