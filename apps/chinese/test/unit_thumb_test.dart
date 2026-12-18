// CH-71：每个单元有缩略图（SVG 存在、64×64、无文字），缺图回退学科插画。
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

  test('每个单元都有缩略图文件', () {
    for (final u in toc.units) {
      expect(u.thumb, isNotNull, reason: '单元 ${u.no} 缺 thumb');
      final f = File('$testVolumeDir/${u.thumb}');
      expect(f.existsSync(), isTrue, reason: '${f.path} 不存在');
      final svg = f.readAsStringSync();
      expect(svg, contains('viewBox="0 0 64 64"'));
      expect(svg.contains('<text'), isFalse, reason: '图内不放文字');
    }
  });

  test('资源键带包前缀与不带两种', () {
    expect(toc.thumbAssetKeys(1), [
      'packages/lelexue_chinese/assets/tongbian/g3a/art/unit/u1.svg',
      'assets/tongbian/g3a/art/unit/u1.svg',
    ]);
  });

  test('缺图回退学科插画', () {
    const bare = TextbookUnit(9, []);
    expect(bare.thumb, isNull);
    expect(File(fallbackThumbAsset).existsSync(), isTrue);
    final t = TextbookToc(
      edition: 'x',
      volume: 'y',
      editionName: '',
      volumeName: '',
      units: [bare],
    );
    expect(t.thumbAssetKeys(9), isEmpty);
    expect(t.thumbAssetKeys(99), isEmpty);
  });
}
