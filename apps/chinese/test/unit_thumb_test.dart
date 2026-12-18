// CH-71：每个单元都有缩略图；缺图回退学科主插画（视觉 v2 §4）。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/textbook_toc.dart';

import 'volume_paths.dart';

void main() {
  final toc = TextbookToc.fromJson(
    jsonDecode(File('$testVolumeDir/toc.json').readAsStringSync())
        as Map<String, dynamic>,
  );

  test('每个单元都有缩略图文件，且是无文字的有效 SVG', () {
    for (final u in toc.units) {
      expect(u.thumb, isNotNull, reason: '第 ${u.no} 单元缺 thumb');
      final f = File('$testVolumeDir/${u.thumb}');
      expect(f.existsSync(), isTrue, reason: '${u.thumb} 不存在');
      final svg = f.readAsStringSync();
      expect(svg, startsWith('<svg'));
      expect(svg.contains('<text'), isFalse);
    }
  });

  test('缩略图资源键带包前缀在前', () {
    final keys = toc.unitThumbKeys(1);
    expect(keys.first, startsWith('packages/lelexue_chinese/assets/'));
    expect(keys.last, endsWith('art/unit/u1.svg'));
  });

  test('缺图或未知单元回退学科主插画，兜底图存在', () {
    expect(toc.unitThumbKeys(99), chineseFallbackArtKeys);
    final noThumb = TextbookToc.fromJson({
      'edition': 'e',
      'volume': 'v',
      'editionName': 'E',
      'volumeName': 'V',
      'units': [
        {
          'unit': 1,
          'lessons': [
            {'no': 1, 'title': 't'},
          ],
        },
      ],
    });
    expect(noThumb.unitThumbKeys(1), chineseFallbackArtKeys);
    expect(File('assets/art/subject-chinese.svg').existsSync(), isTrue);
  });
}
