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

  test('四类教材点齐全，加 CH-108 蓝字多音字 5 组，共 48 题', () {
    expect(groups.map((g) => g.id).toSet(), {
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
    expect(groups.fold<int>(0, (n, g) => n + g.items.length), 48);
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
}
