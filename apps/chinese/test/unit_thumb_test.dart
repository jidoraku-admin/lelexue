import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/textbook_toc.dart';
import 'package:lelexue_chinese/ui/unit_thumb.dart';

import 'toc_fixture.dart';
import 'volume_paths.dart';

// CH-71：每个单元有缩略图（视觉 v2 §4）；缺图回退学科主插画。
void main() {
  test('目录每个单元都有 thumb，文件存在且为 64×64 SVG', () {
    final toc = testToc();
    for (final u in toc.units) {
      expect(u.thumb, isNotNull, reason: '单元 ${u.no} 缺 thumb');
      final f = File('$testVolumeDir/${u.thumb}');
      expect(f.existsSync(), isTrue, reason: f.path);
      final s = f.readAsStringSync();
      expect(s, contains('viewBox="0 0 64 64"'));
      expect(s, isNot(contains('<image')));
    }
  });

  test('各单元缩略图互不相同', () {
    final toc = testToc();
    final bodies = {
      for (final u in toc.units)
        File('$testVolumeDir/${u.thumb}').readAsStringSync(),
    };
    expect(bodies.length, toc.unitCount);
  });

  test('缺 thumb 或未知单元回退学科主插画', () {
    expect(unitThumbAsset(const TextbookUnit(9, [])), unitThumbFallback);
    expect(unitThumbAsset(null), unitThumbFallback);
    expect(File(unitThumbFallback).existsSync(), isTrue);
    expect(
      unitThumbAsset(const TextbookUnit(1, [], 'thumb/unit1.svg')),
      'assets/tongbian/g3a/thumb/unit1.svg',
    );
  });
}
