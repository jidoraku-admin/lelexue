import 'dart:io';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/unit_manifest.dart';

const _noThumb = '{"units":[{"unit":1,"title":"t","questionSets":[]}]}';
const _badThumb =
    '{"units":[{"unit":1,"title":"t","questionSets":[],"thumbnail":3}]}';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('每个单元都有缩略图，且文件存在、是 SVG', () async {
    final manifest = await loadUnitManifest(rootBundle);
    for (final u in manifest) {
      expect(u.thumbnail, isNotNull, reason: '单元 ${u.unit} 缺缩略图');
      final text = await rootBundle.loadString(u.thumbnailAssetPath);
      expect(text, contains('<svg'), reason: u.thumbnailAssetPath);
    }
  });

  test('缺图回退学科主插画', () async {
    final m = parseUnitManifest(_noThumb);
    expect(m.single.thumbnailAssetPath, endsWith(chemistryMainIllustration));
    final text = await rootBundle.loadString(m.single.thumbnailAssetPath);
    expect(text, contains('<svg'));
  });

  test('缩略图字段类型不对时报错', () {
    expect(() => parseUnitManifest(_badThumb), throwsFormatException);
  });

  test('SVG 无外链', () {
    final files = Directory('assets/rj/g9a/images')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.svg'));
    expect(files, isNotEmpty);
    for (final f in files) {
      expect(f.readAsStringSync(), isNot(contains('href')), reason: f.path);
    }
  });
}
