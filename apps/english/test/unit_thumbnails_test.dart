import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/unit_index.dart';

void main() {
  test('PEP 目录每个单元都有缩略图文件且为 SVG', () {
    final index =
        jsonDecode(File('assets/data/pep/index.json').readAsStringSync())
            as Map<String, dynamic>;
    final units = index['units'] as List;
    expect(units, isNotEmpty);
    for (final u in units) {
      final thumb = (u as Map)['thumb'] as String?;
      expect(thumb, isNotNull, reason: '${u['code']} 缺 thumb');
      final f = File(thumb!);
      expect(f.existsSync(), isTrue, reason: thumb);
      expect(f.readAsStringSync(), contains('<svg'));
    }
  });

  test('缺图回退学科主插画，且该文件存在', () {
    const e = UnitIndexEntry(
      assetPath: 'a',
      code: 'Unit X',
      title: 't',
      validation: 'not_checked',
    );
    expect(e.thumb, fallbackThumbAsset);
    expect(File(fallbackThumbAsset).existsSync(), isTrue);
  });
}
