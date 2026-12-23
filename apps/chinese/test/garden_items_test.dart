import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/data/textbook_point_items.dart';

import 'volume_paths.dart';

/// CH-101：语文园地、习作、口语交际自测题数据校验。
void main() {
  final groups = <TextbookPointGroup>[
    for (var u = 1; u <= 8; u++)
      ...parseTextbookPointItems(
        jsonDecode(
              File('$testVolumeDir/chinese-garden-unit$u.json')
                  .readAsStringSync(),
            )
            as Map<String, dynamic>,
      ),
  ];

  test('八个单元都有园地题组，每组至少 2 题', () {
    expect({for (final g in groups) g.unit}, {1, 2, 3, 4, 5, 6, 7, 8});
    for (final g in groups) {
      expect(g.items.length, greaterThanOrEqualTo(2), reason: g.id);
    }
  });

  test('习作 8 篇、口语交际 4 个都有题', () {
    expect(groups.where((g) => g.id.startsWith('composition')).length, 8);
    expect(groups.where((g) => g.id.startsWith('speak')).length, 4);
  });

  test('答案在选项内，题号与组号唯一', () {
    final ids = <String>{};
    final gids = <String>{};
    for (final g in groups) {
      expect(gids.add(g.id), isTrue, reason: g.id);
      for (final i in g.items) {
        expect(ids.add(i.id), isTrue, reason: i.id);
        expect(i.options, contains(i.answer), reason: i.id);
      }
    }
  });
}
