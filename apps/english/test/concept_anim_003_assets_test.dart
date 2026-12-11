import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final dir = Directory('assets/art/concept/003');
  const bgs = ['bg-path', 'bg-tree'];
  const icons = ['icon-wave', 'icon-smile', 'icon-meet', 'icon-part'];

  test('打招呼动画：两个场景与四个图标齐全', () {
    for (final n in [...bgs, ...icons]) {
      expect(File('${dir.path}/$n.svg').existsSync(), isTrue, reason: n);
    }
  });

  test('资产符合美术规范：viewBox、体积、无文字、无位图与外链', () {
    final svgs = dir.listSync().whereType<File>().where(
          (f) => f.path.endsWith('.svg'),
        );
    expect(svgs.length, 6);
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
