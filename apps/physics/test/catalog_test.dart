import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/core/lessons.dart';

import 'catalog_helper.dart';

// PH-IN-21：目录数据化。结构断言遍历目录，不写死课本内容。
void main() {
  test('默认册目录：单元、课、关卡登记结构完整', () async {
    final cat = await loadTestCatalog();
    expect(cat.unitCount, greaterThan(0));
    final ids = <String>{};
    for (var ch = 1; ch <= cat.unitCount; ch++) {
      expect(cat.chapterName(ch), isNotEmpty);
      expect(cat.unit(ch).bossLabel, isNotEmpty);
      expect(cat.lessonCount(ch), greaterThan(0));
      for (final l in cat.unit(ch).levels) {
        expect(ids.add(l.id), isTrue, reason: '关卡 id 唯一：${l.id}');
        for (final n in [l.lesson, ...l.extraLessons]) {
          expect(n, inInclusiveRange(1, cat.lessonCount(ch)));
        }
      }
    }
  });

  test('章开放：缺省按上一章 Boss，可由 unlockAfter 改写', () {
    const cat = PhysicsCatalog([
      CatalogUnit(code: 'u01', title: 'A', bossLabel: 'a', lessons: ['x']),
      CatalogUnit(code: 'u02', title: 'B', bossLabel: 'b', lessons: ['x']),
      CatalogUnit(
        code: 'u03',
        title: 'C',
        bossLabel: 'c',
        lessons: ['x'],
        unlockAfter: 1,
      ),
    ]);
    expect(cat.unitUnlocked(1, {}), isTrue);
    expect(cat.unitUnlocked(2, {}), isFalse);
    expect(cat.unitUnlocked(2, {1}), isTrue);
    expect(cat.unitUnlocked(3, {1}), isTrue);
  });

  test('未知版本与册回落到默认册', () async {
    final def = await loadTestCatalog();
    final other = await loadPhysicsCatalog(
      read: (a) async => File(a).readAsStringSync(),
      edition: 'nope',
      volume: 'g0z',
    );
    expect(other.volume, def.volume);
  });
}
