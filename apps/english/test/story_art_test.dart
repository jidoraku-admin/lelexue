import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final dir = Directory('assets/art/story/u1');

  test('第 1 段 6 镜分镜图齐全，命名合规', () {
    for (var i = 1; i <= 6; i++) {
      expect(File('${dir.path}/1-$i.svg').existsSync(), isTrue, reason: '1-$i');
    }
  });

  test('第 2 段 6 镜分镜图齐全，命名合规', () {
    for (var i = 1; i <= 6; i++) {
      expect(File('${dir.path}/2-$i.svg').existsSync(), isTrue, reason: '2-$i');
    }
  });

  test('第 3 段 6 镜分镜图齐全，命名合规', () {
    for (var i = 1; i <= 6; i++) {
      expect(File('${dir.path}/3-$i.svg').existsSync(), isTrue, reason: '3-$i');
    }
  });

  test('第 4 段 6 镜分镜图齐全，命名合规', () {
    for (var i = 1; i <= 6; i++) {
      expect(File('${dir.path}/4-$i.svg').existsSync(), isTrue, reason: '4-$i');
    }
  });

  test('第 5 段 5 镜分镜图齐全，命名合规', () {
    for (var i = 1; i <= 5; i++) {
      expect(File('${dir.path}/5-$i.svg').existsSync(), isTrue, reason: '5-$i');
    }
  });

  test('分镜图符合美术规范：viewBox、体积、无文字、无外链位图', () {
    final svgs = dir.listSync().whereType<File>().where(
          (f) => f.path.endsWith('.svg'),
        );
    expect(svgs, isNotEmpty);
    for (final f in svgs) {
      final s = f.readAsStringSync();
      expect(s.contains('viewBox="0 0 1280 720"'), isTrue, reason: f.path);
      expect(f.lengthSync() <= 150 * 1024, isTrue, reason: f.path);
      expect(s.contains('<text'), isFalse, reason: '${f.path} 图内不放文字');
      expect(s.contains('<image'), isFalse, reason: '${f.path} 不嵌位图');
      expect(s.contains('href='), isFalse, reason: '${f.path} 不用外链');
    }
  });
}
