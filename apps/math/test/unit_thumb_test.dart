// MA-50-a：每个单元都有缩略图（SVG，目录数据引用），缺图回退学科主插画。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/catalog/math_catalog.dart';

void main() {
  final cat = MathCatalog.parse(
    File('assets/pep/g3a/catalog.json').readAsStringSync(),
  );

  test('每单元有缩略图，放在 assets/<版本>/<册>/ 下且文件存在', () {
    expect(cat.units, isNotEmpty);
    for (final u in cat.units) {
      final f = u.thumbFile;
      expect(f, isNotNull, reason: '单元 ${u.unitNo} 缺缩略图');
      expect(f!.startsWith('${cat.assetBase}/'), isTrue, reason: f);
      final file = File(f);
      expect(file.existsSync(), isTrue, reason: f);
      final text = file.readAsStringSync();
      expect(text.contains('<svg'), isTrue, reason: f);
      expect(text.contains('<image'), isFalse, reason: '不得嵌入位图 $f');
    }
  });

  test('各单元缩略图互不相同', () {
    final texts = {
      for (final u in cat.units) File(u.thumbFile!).readAsStringSync(),
    };
    expect(texts.length, cat.units.length);
  });

  test('学科主插画存在；缺图单元回退主插画', () {
    final art = cat.subjectArt;
    expect(art, isNotNull);
    expect(File(art!).existsSync(), isTrue);
    final bare = MathCatalog.parse(
      File('assets/pep/g3a/catalog.json')
          .readAsStringSync()
          .replaceAll(RegExp(r'\s*"thumb": "[^"]*",'), ''),
    );
    for (final u in bare.units) {
      expect(u.thumbFile, isNull);
      expect(u.thumbOr(art), art);
    }
    expect(cat.units.first.thumbOr(art), cat.units.first.thumbFile);
  });
}
