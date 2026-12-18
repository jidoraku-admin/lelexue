// MA-50-a：每个单元有缩略图（原创扁平 SVG，目录数据引用）；
// 目录没写 thumb 时 thumbFile 为 null，由界面回退学科主插画。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/catalog/math_catalog.dart';

void main() {
  final text = File('assets/pep/g3a/catalog.json').readAsStringSync();

  test('每个单元都有缩略图：文件存在、64×64 SVG、在本册 images 目录下', () {
    final cat = MathCatalog.parse(text);
    for (final u in cat.units) {
      final f = u.thumbFile;
      expect(f, isNotNull, reason: '单元 ${u.unitNo} 缺缩略图');
      expect(f!.startsWith('${cat.assetBase}/images/'), isTrue, reason: f);
      expect(File(f).existsSync(), isTrue, reason: f);
      final svg = File(f).readAsStringSync();
      expect(svg.contains('<svg'), isTrue, reason: f);
      expect(svg.contains('viewBox="0 0 64 64"'), isTrue, reason: f);
    }
  });

  test('目录未写 thumb 的单元 thumbFile 为 null（回退学科主插画）', () {
    final c = MathCatalog.parse(text.replaceAll('"thumb"', '"thumbX"'));
    expect(c.units.every((u) => u.thumbFile == null), isTrue);
  });
}
