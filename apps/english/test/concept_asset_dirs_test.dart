import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// S-44-02：知识点动画 001～006 的素材目录在 pubspec.yaml 预先登记，
// 各行（EN-T-036～041）只往自己的目录放文件，不再改 pubspec.yaml，可并行开发。
void main() {
  test('知识点动画 001～006 的美术与配音目录均已登记且存在', () {
    final lines = File('pubspec.yaml')
        .readAsLinesSync()
        .map((l) => l.trim())
        .toSet();
    for (var i = 1; i <= 6; i++) {
      if (i == 2) continue; // 002 含教材外 Goodbye，EN-T-358 已移除
      final n = i.toString().padLeft(3, '0');
      for (final kind in ['art', 'voice']) {
        final dir = 'assets/$kind/concept/$n/';
        expect(
          lines.contains('- $dir'),
          isTrue,
          reason: '$dir 未在 pubspec.yaml 登记',
        );
        expect(Directory(dir).existsSync(), isTrue, reason: '$dir 不存在');
        expect(
          Directory(dir).listSync().whereType<File>().isNotEmpty,
          isTrue,
          reason: '$dir 为空，Flutter 构建会报找不到资源',
        );
      }
    }
  });
}
