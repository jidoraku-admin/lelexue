import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final dir = Directory('assets/art/concept/005');
  const names = [
    'bg-square',
    'avatar-ayuan',
    'avatar-tuantuan',
    'avatar-xiaoli',
    'blocks',
    'bubble-point',
    'nameplate',
  ];

  test('自我介绍动画：场景与图标齐全', () {
    for (final n in names) {
      expect(File('${dir.path}/$n.svg').existsSync(), isTrue, reason: n);
    }
  });

  test('资产符合美术规范：viewBox、体积、无文字、无位图与外链', () {
    final svgs = dir.listSync().whereType<File>().where(
          (f) => f.path.endsWith('.svg'),
        );
    expect(svgs.length, names.length);
    for (final f in svgs) {
      final s = f.readAsStringSync();
      expect(s.contains('viewBox="'), isTrue, reason: f.path);
      if (f.path.contains('bg-')) {
        expect(s.contains('viewBox="0 0 1280 720"'), isTrue, reason: f.path);
      }
      expect(f.lengthSync() <= 5 * 1024, isTrue, reason: f.path);
      expect(s.contains('<text'), isFalse, reason: f.path);
      expect(s.contains('<image'), isFalse, reason: f.path);
      expect(s.contains('href='), isFalse, reason: f.path);
      expect(s.contains('#2b2118'), isTrue, reason: f.path);
    }
  });
}
