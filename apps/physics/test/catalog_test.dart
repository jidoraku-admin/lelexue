import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/core/catalog.dart';

// PH-IN-21：目录数据化。结构断言遍历目录，不写死章名与课数。
void main() {
  final cat = PhysicsCatalog.current;

  test('目录结构自洽：关卡、页面、Boss 都有登记，课号在范围内', () {
    final levelsIndex = jsonDecode(
      File(cat.levelsIndex).readAsStringSync(),
    ) as Map<String, dynamic>;
    final ids = {
      for (final l in (levelsIndex['levels'] as List)) (l as Map)['id'],
    };
    final seen = <String>{};
    for (final u in cat.units) {
      expect(u.lessons, isNotEmpty, reason: u.code);
      for (final l in u.levels) {
        expect(ids, contains(l.id));
        expect(seen.add(l.id), isTrue, reason: '关卡只属于一个单元：${l.id}');
        for (final n in [l.lesson, ...l.extraLessons]) {
          expect(n >= 1 && n <= u.lessons.length, isTrue, reason: l.id);
        }
      }
      for (final s in u.steps) {
        if (s.type != 'levels') {
          expect(s.lesson >= 1 && s.lesson <= u.lessons.length, isTrue);
        }
      }
      for (final dep in u.unlockAfter) {
        expect(cat.units.any((x) => x.code == dep), isTrue);
      }
    }
    expect(seen, ids, reason: 'levels.json 的每个关卡都归属某个单元');
  });

  test('换册只换数据：最小假目录可解析并给出课表与解锁', () {
    final fake = PhysicsCatalog.parse(
      jsonEncode({
        'schema': 1,
        'edition': 'x',
        'volume': 'g9a',
        'root': 'assets/x/g9a/',
        'levelsIndex': 'assets/x/g9a/data/levels.json',
        'units': [
          {
            'code': 'u01',
            'title': 'A',
            'lessons': [
              {'title': 'a1'},
              {'title': 'a2'},
            ],
            'review': {'title': 'A 复习'},
            'boss': {'page': 'p', 'title': 'A Boss'},
          },
          {
            'code': 'u02',
            'title': 'B',
            'unlockAfter': ['u01'],
            'lessons': [
              {'title': 'b1'},
            ],
            'levels': [
              {
                'id': 'u02-x',
                'lesson': 1,
                'extraLessons': [1],
              },
            ],
            'review': {'title': 'B 复习'},
            'boss': {'page': 'q', 'title': 'B Boss'},
          },
        ],
      }),
    );
    expect(fake.unitCount, 2);
    expect(fake.unlockChapters(2), [1]);
    expect(fake.chapterOfLevel('u02-x'), 2);
    expect(fake.unit(1).lessons[1].title, 'a2');
  });
}
