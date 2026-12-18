import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/core/catalog.dart';

// PH-IN-27：每个单元有缩略图（SVG 文件存在），缺图回退学科主插画。
void main() {
  final cat = PhysicsCatalog.current;

  test('每个单元都登记了缩略图且文件存在', () {
    for (var i = 1; i <= cat.unitCount; i++) {
      final path = cat.thumbAsset(i);
      expect(path, isNot(PhysicsCatalog.subjectArt), reason: cat.unit(i).code);
      final f = File(path);
      expect(f.existsSync(), isTrue, reason: path);
      expect(f.readAsStringSync(), contains('<svg'));
    }
    expect(File(PhysicsCatalog.subjectArt).existsSync(), isTrue);
  });

  test('缺图回退学科主插画', () {
    expect(cat.thumbAsset(1, exists: (_) => false), PhysicsCatalog.subjectArt);
  });
}
