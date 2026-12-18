import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/ui/lesson_art.dart';
import 'package:lelexue_chinese/ui/unit_thumb.dart';

// CH-71：每课学习页有配图；未知课号回退学科主插画。
void main() {
  test('26 课每课都有配图文件，且互不相同', () {
    final bodies = <String>{};
    for (var n = 1; n <= 26; n++) {
      final f = File(lessonArtAsset(n));
      expect(f.existsSync(), isTrue, reason: f.path);
      final s = f.readAsStringSync();
      expect(s, contains('<svg'));
      expect(s, isNot(contains('<image')));
      bodies.add(s);
    }
    expect(bodies.length, 26);
  });

  test('配图文件数与课号映射一致', () {
    final n = Directory('assets/tongbian/g3a/lesson').listSync().length;
    expect(n, lessonUnit.length);
  });

  test('未知课号回退学科主插画', () {
    expect(lessonArtAsset(99), unitThumbFallback);
    expect(File(unitThumbFallback).existsSync(), isTrue);
  });
}
