import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final dir = Directory('assets/art/concept/001');
  const bgs = ['morning', 'afternoon', 'evening', 'night'];

  test('问候时段动画：四个时段背景与钟面齐全', () {
    for (final b in bgs) {
      expect(File('${dir.path}/bg-$b.svg').existsSync(), isTrue, reason: b);
    }
    expect(File('${dir.path}/clock-four.svg').existsSync(), isTrue);
    for (final b in bgs) {
      expect(File('${dir.path}/icon-$b.svg').existsSync(), isTrue, reason: b);
    }
  });

  test('资产符合美术规范：viewBox、体积、无文字、无位图与外链', () {
    final svgs = dir.listSync().whereType<File>().where(
          (f) => f.path.endsWith('.svg'),
        );
    expect(svgs.length, 9);
    for (final f in svgs) {
      final s = f.readAsStringSync();
      final vb = f.path.contains('bg-') ? '0 0 1280 720' : '0 0 220 220';
      expect(s.contains('viewBox="$vb"'), isTrue, reason: f.path);
      expect(f.lengthSync() <= 5 * 1024, isTrue, reason: f.path);
      expect(s.contains('<text'), isFalse, reason: f.path);
      expect(s.contains('<image'), isFalse, reason: f.path);
      expect(s.contains('href='), isFalse, reason: f.path);
      expect(s.contains('#2b2118'), isTrue, reason: f.path);
    }
  });
}
