import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// 统一名文件必须真实存在：避免运行时先 404 再回退到带册码旧名（试用门槛：线上资源 404 为 0）。
void main() {
  test('四个册内数据文件按统一名存在，旧带册码名不再保留', () {
    const dir = 'assets/tongbian/g3a';
    for (final stem in [
      'after-class-items',
      'garden-cards',
      'spot-items',
      'textbook-point-items',
    ]) {
      expect(
        File('$dir/chinese-$stem.json').existsSync(),
        isTrue,
        reason: stem,
      );
      expect(
        File('$dir/chinese-g3a-$stem.json').existsSync(),
        isFalse,
        reason: '旧名 $stem 不应保留',
      );
    }
  });
}
