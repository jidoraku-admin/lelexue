// PH-206 段 1 分镜插画核对（PH-U2-A-001，Refs #2859）：静态、无文字、有来源记录。
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const files = [
    'e1-s1-string.svg',
    'e1-s2-vacuum-bell.svg',
    'e1-s3-media.svg',
    'e2-s1-strings.svg',
    'e2-s2-tension.svg',
    'e2-s3-summary.svg',
    'e3-s1-reflect.svg',
    'e3-s2-overlap.svg',
    'e3-s3-sonar.svg',
    'e4-s1-decibel.svg',
    'e4-s2-three-places.svg',
    'e4-s3-quiet-valley.svg',
  ];
  for (final f in files) {
    test('$f 合规', () {
      final file = File('assets/art/story/ch2/$f');
      expect(file.existsSync(), isTrue);
      expect(file.lengthSync() < 150 * 1024, isTrue);
      final s = file.readAsStringSync();
      expect(s.contains('viewBox="0 0 1280 720"'), isTrue);
      for (final bad in ['<text', '<animate', '<script', 'href=', '<image']) {
        expect(s.contains(bad), isFalse, reason: bad);
      }
      expect(File('assets/art/SOURCES.md').readAsStringSync().contains(f), isTrue);
    });
  }
}
