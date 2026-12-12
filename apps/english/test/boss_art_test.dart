import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final dir = Directory('assets/art/boss');

  test('小雾怪三阶段形象齐全，命名合规', () {
    for (var i = 1; i <= 3; i++) {
      expect(
        File('${dir.path}/xiaowuguai-$i.svg').existsSync(),
        isTrue,
        reason: 'xiaowuguai-$i',
      );
    }
  });

  test('Boss 形象符合美术规范：viewBox、体积、无文字、无外链位图', () {
    final svgs = dir.listSync().whereType<File>().where(
      (f) => f.path.endsWith('.svg'),
    );
    expect(svgs.length, 3);
    for (final f in svgs) {
      final s = f.readAsStringSync();
      expect(s.contains('viewBox="0 0 220 220"'), isTrue, reason: f.path);
      expect(f.lengthSync() <= 5 * 1024, isTrue, reason: f.path);
      expect(s.contains('<text'), isFalse, reason: '${f.path} 图内不放文字');
      expect(s.contains('<image'), isFalse, reason: '${f.path} 不嵌位图');
      expect(s.contains('href='), isFalse, reason: '${f.path} 不用外链');
      expect(s.contains('#2b2118'), isTrue, reason: '${f.path} 描边色');
    }
  });
}
