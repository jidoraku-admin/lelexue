// PH-306 雾凇工坊底图素材核对（PH-U3-A-009，Refs #5）：静态、无文字、有来源记录。
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final svg = File('assets/art/story/ch3/frost-bg.svg');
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
    expect(s.contains('frost-bg.svg'), isTrue);
    expect(s.contains('PH-U3-A-009'), isTrue);
  });

  test('四段分镜静态插图：尺寸、无文字、无动画、有来源记录', () {
    final src = File('assets/art/SOURCES.md').readAsStringSync();
    for (final n in ['seg1-thermometer', 'seg2-melting', 'seg3-boiling', 'seg4-hoarfrost']) {
      final f = File('assets/art/story/ch3/$n.svg');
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
  test('段1 关键帧静态、无文字、有来源记录', () {
    final src = File('assets/art/SOURCES.md').readAsStringSync();
    for (final n in ['f1-s1', 'f1-s2', 'f1-s3', 'f2-s1', 'f2-s2', 'f2-s3', 'f3-s1', 'f3-s2', 'f3-s3', 'f4-s1', 'f4-s2', 'f4-s3']) {
      final f = File('assets/art/story/ch3/$n.svg');
      expect(f.existsSync(), isTrue, reason: n);
      final s = f.readAsStringSync();
      expect(s.contains('viewBox="0 0 1280 720"'), isTrue);
      for (final bad in ['<text', '<animate', '<script', 'href=', '<image']) {
        expect(s.contains(bad), isFalse, reason: '$n $bad');
      }
      expect(src.contains('$n.svg'), isTrue, reason: n);
    }
  });
}
