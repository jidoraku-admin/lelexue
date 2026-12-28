import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/data/textbook_point_items.dart';

import 'volume_paths.dart';

/// CH-96：教材点题型数据校验（四类点、每题可解析、答案在选项内）。
void main() {
  final groups = parseTextbookPointItems(
    jsonDecode(
      File('$testVolumeDir/chinese-g3a-textbook-point-items.json')
          .readAsStringSync(),
    ) as Map<String, dynamic>,
  );

  final base = [
    for (final g in groups)
      if (!g.id.startsWith('char-link-') && !g.id.startsWith('word-link-')) g,
  ];
  final links = [
    for (final g in groups)
      if (g.id.startsWith('char-link-')) g,
  ];

  test('四类教材点齐全，加 CH-108 蓝字多音字 5 组，共 47 题', () {
    expect(base.map((g) => g.id).toSet(), {
      'dict-lookup-u3',
      'similar-chars-u4',
      'polyphone-u4',
      'synonym-u8',
      'polyphone-blue-u3',
      'polyphone-blue-u4',
      'polyphone-blue-u6',
      'polyphone-blue-u7',
      'polyphone-blue-u8',
    });
    expect(base.fold<int>(0, (n, g) => n + g.items.length), 47);
  });

  test('CH-137 字与拼音连线：1–8 单元都有，每局 6 对以内、不限时', () {
    expect(links.map((g) => g.unit).toSet(), {1, 2, 3, 4, 5, 6, 7, 8});
    for (final g in links) {
      expect(g.template, 'pinyin-match');
      final pairs = g.items.fold<int>(0, (n, i) => n + i.pairs.length);
      expect(pairs, inInclusiveRange(3, 6), reason: g.id);
    }
  });

  test('CH-137 字与词连线：1–8 单元各一组，4 对', () {
    final wl = groups.where((g) => g.id.startsWith('word-link-')).toList();
    expect(wl.map((g) => g.unit).toSet(), {1, 2, 3, 4, 5, 6, 7, 8});
    for (final g in wl) {
      expect(g.items.single.pairs.length, 4, reason: g.id);
    }
  });

  test('题号唯一，选择题答案在选项内，连线题成对', () {
    final ids = <String>{};
    for (final g in groups) {
      expect(['pinyin-match', 'sentence-fill'], contains(g.template));
      for (final i in g.items) {
        expect(ids.add(i.id), isTrue, reason: i.id);
        if (i.pairs.isEmpty) {
          expect(i.options, contains(i.answer), reason: i.id);
        } else {
          expect(i.pairs.length, greaterThanOrEqualTo(2), reason: i.id);
        }
      }
    }
  });

  test('坏条目跳过不抛错', () {
    final r = parseTextbookPointItems(<String, dynamic>{
      'groups': [
        <String, dynamic>{
          'id': 'x',
          'unit': 1,
          'items': [
            <String, dynamic>{
              'id': 'a',
              'q': 'q',
              'options': ['1'],
              'answer': '2',
            },
            <String, dynamic>{
              'id': 'b',
              'q': 'q',
              'options': ['1', '2'],
              'answer': '2',
            },
          ],
        },
        'bad',
      ],
    });
    expect(r.single.items.map((i) => i.id), ['b']);
  });

  test('CH-207 答案位置打乱：选择题答案不全在首项，首项占比不超过六成', () {
    final pos = <int>[];
    for (final g in groups) {
      for (final i in g.items) {
        if (i.pairs.isEmpty) pos.add(i.options.indexOf(i.answer ?? ""));
      }
    }
    expect(pos.toSet().length, greaterThan(1));
    expect(pos.where((p) => p == 0).length / pos.length, lessThan(0.6));
  });

  test('CH-215 防猜：选择题答案不总在同一位置，也不总是最长的选项', () {
    var unequal = 0;
    var longest = 0;
    for (final g in groups) {
      final mc = [
        for (final i in g.items)
          if (i.pairs.isEmpty) i,
      ];
      if (mc.length >= 4) {
        final pos = {for (final i in mc) i.options.indexOf(i.answer ?? '')};
        expect(pos.length, greaterThan(1), reason: '${g.id} 答案都在同一位');
      }
      for (final i in mc) {
        final lens = [for (final o in i.options) o.runes.length];
        if (lens.toSet().length > 1) {
          unequal++;
          final a = (i.answer ?? '').runes.length;
          // 答案唯一最长，且比最长的干扰项多出 3 个字以上，才算「选最长就对」。
          final other = [
            for (final o in i.options)
              if (o != i.answer) o.runes.length,
          ]..sort();
          if (a > other.last + 2) longest++;
        }
      }
    }
    expect(longest, 0, reason: '$longest / $unequal 题答案明显最长');
  });
}
