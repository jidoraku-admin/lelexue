// PH-206 回声山谷底图素材核对（PH-U2-A-009，Refs #5）：静态、无文字、有来源记录。
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final svg = File('assets/art/story/ch2/valley-bg.svg');
  test('底图存在、尺寸 1280x720、无文字与外部引用、无动画', () {
    expect(svg.existsSync(), isTrue);
    expect(svg.lengthSync() < 150 * 1024, isTrue);
    final s = svg.readAsStringSync();
    expect(s.contains('viewBox="0 0 1280 720"'), isTrue);
    for (final bad in ['<text', '<animate', '<script', 'href=', '<image']) {
      expect(s.contains(bad), isFalse, reason: bad);
    }
  });
  test('SOURCES.md 记录底图', () {
    final s = File('assets/art/SOURCES.md').readAsStringSync();
    expect(s.contains('valley-bg.svg'), isTrue);
    expect(s.contains('PH-U2-A-009'), isTrue);
  });
}
