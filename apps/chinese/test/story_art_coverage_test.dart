import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'volume_paths.dart';

// CH-71：主路径学习内容不缺图——每章每句剧情都有对应分镜图
// （story_page 按 art/story/chN/N-k.svg 取图）。
void main() {
  test('每章剧情每一句都有分镜图', () {
    for (var n = 1; n <= 10; n++) {
      final j = jsonDecode(
        File('$testVolumeDir/chinese-story-ch$n.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      final lines = j['lines'];
      final count = lines is List ? lines.length : lines as int;
      expect(count, greaterThan(0));
      for (var k = 1; k <= count; k++) {
        final f = File('$testVolumeDir/art/story/ch$n/$n-$k.svg');
        expect(f.existsSync(), isTrue, reason: '第 $n 章第 $k 句缺图');
      }
    }
  });
}
