// PH-206 第二章四段整段静态插图核对（PH-U2-A-001/003/005/007，Refs #2859）。
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('四段静态插图：尺寸、无文字、无动画、有来源记录', () {
    final src = File('assets/art/SOURCES.md').readAsStringSync();
    for (final n in ['seg1-vibration', 'seg2-pitch', 'seg3-echo', 'seg4-quiet']) {
      final f = File('assets/art/story/ch2/$n.svg');
      expect(f.existsSync(), isTrue, reason: n);
      expect(f.lengthSync() < 150 * 1024, isTrue);
      final s = f.readAsStringSync();
      expect(s.contains('viewBox="0 0 1280 720"'), isTrue);
      for (final bad in ['<text', '<animate', '<script', 'href=', '<image']) {
        expect(s.contains(bad), isFalse, reason: '$n $bad');
      }
      expect(src.contains('$n.svg'), isTrue, reason: n);
    }
  });
}
