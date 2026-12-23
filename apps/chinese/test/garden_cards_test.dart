import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/data/garden_cards.dart';
import 'package:lelexue_chinese/data/textbook_point_items.dart';

import 'volume_paths.dart';

/// CH-106：语文园地、快乐读书吧学页卡数据校验。
void main() {
  final tasks = jsonDecode(
    File('../../docs/data/chinese-g3a-garden-tasks.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final units = parseGardenCards(
    jsonDecode(
      File('$testVolumeDir/chinese-g3a-garden-cards.json').readAsStringSync(),
    ) as Map<String, dynamic>,
  );

  test('八个单元都有园地学页，栏目与登记的任务清单一一对应', () {
    expect([for (final u in units) u.unit], List.generate(8, (i) => i + 1));
    for (final t in tasks['units'] as List) {
      final u = units.firstWhere((e) => e.unit == t['unit']);
      expect(
        [for (final c in u.cards) c.column],
        [for (final x in t['tasks'] as List) x['column']],
        reason: '第 ${u.unit} 单元',
      );
      for (final c in u.cards) {
        expect(c.method, isNotEmpty);
      }
    }
  });

  test('日积月累只登记篇名与条数，读书吧在第 4 单元', () {
    expect(units.where((u) => u.rijiCount > 0).length, 7);
    expect(units[4].rijiCount, 0);
    expect(units[0].rijiTitle, '所见');
    expect(units[2].rijiTitle, isNull);
    expect(units[2].rijiCount, 4);
    expect(units.where((u) => u.readingBarTitle != null).single.unit, 4);
    expect(units[3].readingBarBooks.length, 3);
  });

  test('补栏练的题组都有至少 2 题，答案在选项内', () {
    final groups = <TextbookPointGroup>[
      for (var u = 1; u <= 8; u++)
        ...parseTextbookPointItems(
          jsonDecode(
            File('$testVolumeDir/chinese-garden-unit$u.json')
                .readAsStringSync(),
          ) as Map<String, dynamic>,
        ),
    ];
    for (final id in [
      'garden1-fresh',
      'garden3-dict',
      'garden4-char',
      'garden4-poly',
      'garden4-sound',
      'garden7-char',
      'garden8-char',
      'garden8-synonym',
    ]) {
      final g = groups.where((g) => g.id == id).single;
      expect(g.items.length, greaterThanOrEqualTo(2), reason: id);
      for (final i in g.items) {
        expect(i.options, contains(i.answer), reason: i.id);
      }
    }
    for (var u = 1; u <= 8; u++) {
      final riji = groups.where((g) => g.id == 'garden$u-riji');
      expect(riji.length, units[u - 1].rijiCount > 0 ? 1 : 0, reason: '$u');
    }
  });

  test('坏条目跳过不抛错', () {
    final r = parseGardenCards(<String, dynamic>{
      'units': [
        'bad',
        <String, dynamic>{'unit': 1, 'garden': '园地', 'cards': []},
      ],
    });
    expect(r.single.unit, 1);
  });
}
