import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/guess_sort_adapter.dart';
import 'package:lelexue_english/domain/guess_sort_round.dart';

SortSet _set(String id) => SortSet(
  id: id,
  title: 't',
  groups: const [
    SortBasket(id: 'a', label: 'a'),
    SortBasket(id: 'b', label: 'b'),
  ],
  items: [
    for (var i = 0; i < 6; i++)
      SortThing(id: '$id$i', word: 'w$i', group: i.isEven ? 'a' : 'b'),
  ],
);

String _other(GuessSortRound r) => r.thing.group == 'a' ? 'b' : 'a';

void _solveSet(GuessSortRound r) {
  while (!r.setDone) {
    r.place(r.thing.group);
  }
}

void main() {
  test('放对：前进并记入已学', () {
    final r = GuessSortRound(sets: [_set('s')], seed: 1);
    final t = r.thing;
    expect(r.place(t.group), isTrue);
    expect(r.placed, 1);
    expect(r.learned.single.id, t.id);
  });

  test('放错回弹可重来、不扣分：不前进，之后仍可放对', () {
    final r = GuessSortRound(sets: [_set('s')], seed: 2);
    final t = r.thing;
    expect(r.place(_other(r)), isFalse);
    expect(r.placed, 0);
    expect(r.thing.id, t.id);
    expect(r.learned, isEmpty);
    expect(r.place(t.group), isTrue);
  });

  test('同一物件连续放错 2 次降档：亮出正确篮子；放对后恢复', () {
    final r = GuessSortRound(sets: [_set('s')], seed: 3);
    r.place(_other(r));
    expect(r.showAnswer, isFalse);
    r.place(_other(r));
    expect(r.showAnswer, isTrue);
    expect(r.justShownAnswer, isTrue);
    r.place(_other(r));
    expect(r.justShownAnswer, isFalse);
    r.place(r.thing.group);
    expect(r.showAnswer, isFalse);
    expect(r.wrongInItem, 0);
  });

  test('一组结束产出已学内容，多组依次进行', () {
    final r = GuessSortRound(sets: [_set('s1'), _set('s2')], seed: 4);
    _solveSet(r);
    expect(r.setDone, isTrue);
    expect(r.isFinished, isFalse);
    expect(r.learned.length, 6);
    r.next();
    expect(r.setIndex, 1);
    _solveSet(r);
    expect(r.isFinished, isTrue);
    expect(r.learned.length, 12);
  });

  test('同一篮子不连续超过 3 个', () {
    for (var seed = 0; seed < 6; seed++) {
      final q = GuessSortRound(sets: [_set('s')], seed: seed).queue;
      var run = 1;
      for (var i = 1; i < q.length; i++) {
        run = q[i].group == q[i - 1].group ? run + 1 : 1;
        expect(run, lessThanOrEqualTo(3));
      }
    }
  });

  test('非法数据抛错', () {
    expect(() => GuessSortRound(sets: const []), throwsArgumentError);
    expect(
      () => GuessSortRound(
        sets: [
          SortSet(
            id: 'x',
            title: '',
            groups: const [
              SortBasket(id: 'a', label: 'a'),
              SortBasket(id: 'b', label: 'b'),
            ],
            items: const [
              SortThing(id: '1', word: 'w', group: 'zz'),
              SortThing(id: '2', word: 'w', group: 'a'),
              SortThing(id: '3', word: 'w', group: 'a'),
              SortThing(id: '4', word: 'w', group: 'a'),
            ],
          ),
        ],
      ),
      throwsArgumentError,
    );
  });

  test('适配器：跳过坏组，缺单元返回空', () {
    Map<String, dynamic> good(String id) => {
      'id': id,
      'groups': [
        {'id': 'a', 'label': 'a'},
        {'id': 'b', 'label': 'b'},
      ],
      'items': [
        for (var i = 0; i < 4; i++)
          {'id': 'i$i', 'word': 'w$i', 'group': i.isEven ? 'a' : 'b'},
      ],
    };
    final json = {
      'units': {
        'u': {
          'sets': [
            good('ok'),
            good('ok'),
            {
              'id': 'few',
              'groups': [
                {'id': 'a', 'label': 'a'},
                {'id': 'b', 'label': 'b'},
              ],
              'items': [
                {'id': 'i', 'word': 'w', 'group': 'a'},
              ],
            },
          ],
        },
      },
    };
    expect(sortSetsFromJson(json, 'u').map((s) => s.id), ['ok']);
    expect(sortSetsFromJson(json, 'nope'), isEmpty);
  });

  test('数据驱动：六个单元数据各跑一遍都能分完', () {
    final json =
        jsonDecode(File('assets/data/pep/guess_sort.json').readAsStringSync())
            as Map<String, dynamic>;
    for (var u = 1; u <= 6; u++) {
      final sets = sortSetsFromJson(json, 'unit$u');
      if ([1, 2, 3, 5].contains(u)) {
        // EN-T-329：教材没有的内容已清空
        expect(sets, isEmpty, reason: 'unit$u');
        continue;
      }
      expect(sets, isNotEmpty, reason: 'unit$u');
      final r = GuessSortRound(sets: sets, seed: u);
      while (true) {
        _solveSet(r);
        if (r.isFinished) break;
        r.next();
      }
      expect(r.learned.length, sets.fold<int>(0, (n, s) => n + s.items.length));
    }
  });
}
