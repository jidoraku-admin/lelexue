import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'volume_paths.dart';

/// CH-97：ch1–ch7 提前出现的后面单元生字须标注为故事用字（不进考核）。
void main() {
  for (var n = 1; n <= 7; n++) {
    test('第 $n 章 storyOnlyChars 标注完整', () {
      final s = jsonDecode(
        File('$testVolumeDir/chinese-story-ch$n.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      final only = s['storyOnlyChars'] as String;
      final body = (s['lines'] as List).join();
      final newChars = (s['newChars'] as String?) ?? '';
      expect(only, isNotEmpty);
      expect(s['storyOnlyNote'], isNotNull);
      for (final c in only.split('')) {
        expect(body.contains(c), isTrue, reason: '$c 不在正文');
        expect(newChars.contains(c), isFalse, reason: '$c 是本章生字');
      }
    });
  }
}
