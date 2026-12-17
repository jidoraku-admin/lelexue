import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/core/catalog.dart';
import 'package:lelexue_physics/entry.dart';

// PH-IN-21：目录数据化。结构断言遍历目录，不写死章名、课数。
void main() {
  final cat = PhysicsCatalog.current;

  test('目录与 editions.json 默认册一致，编码唯一', () {
    final ed = jsonDecode(File('assets/editions.json').readAsStringSync())
        as Map<String, dynamic>;
    expect(cat.edition, ed['defaultEdition']);
    expect(cat.volume, ed['defaultVolume']);
    final codes = cat.units.map((u) => u.code).toList();
    expect(codes.toSet().length, codes.length);
    for (final u in cat.units) {
      expect(u.lessons, isNotEmpty);
      expect(u.title, isNotEmpty);
    }
  });

  test('levels.json 里每个关卡都登记在目录里，且所在课存在', () {
    final idx = jsonDecode(File('assets/data/levels.json').readAsStringSync());
    final ids = [
      for (final e in (idx is Map ? idx['levels'] : idx) as List)
        (e as Map)['id'] as String,
    ];
    for (final id in ids) {
      final lv = cat.level(id);
      expect(lv, isNotNull, reason: id);
      final ch = cat.chapterOfLevel(id)!;
      for (final l in [lv!.lesson, ...lv.extraLessons]) {
        expect(l, inInclusiveRange(1, cat.unit(ch).lessons.length));
      }
    }
  });

  test('目录里的页面类型都在注册表中，资源文件都存在', () {
    for (final u in cat.units) {
      expect(physicsBossRegistry.containsKey(u.bossPage), isTrue, reason: u.code);
      if (u.learnAsset != null) {
        expect(File(u.learnAsset!).existsSync(), isTrue, reason: u.learnAsset);
      }
      for (final s in u.steps.where((s) => s.type == 'page')) {
        expect(physicsPageRegistry.containsKey(s.page), isTrue, reason: s.page);
        expect(s.lesson, inInclusiveRange(1, u.lessons.length));
        if (s.asset != null) {
          expect(File(s.asset!).existsSync(), isTrue, reason: s.asset);
        }
      }
    }
  });
}
