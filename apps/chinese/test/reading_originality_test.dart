import 'package:lelexue_chinese/data/asset_paths.dart';

import 'volume_paths.dart';

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// CH-10-b：阅读题短文与题目须为原创改写，不复制课文原文（0003）。
/// 与 docs/source-texts/chinese-g3a-u01-*.md 比对，最长公共连续片段不得超过 [maxOverlap] 字。
const maxOverlap = 8;

int longestOverlap(String text, String source) {
  var best = 0;
  for (var i = 0; i < text.length; i++) {
    var j = i + best + 1;
    while (j <= text.length && source.contains(text.substring(i, j))) {
      best = j - i;
      j++;
    }
  }
  return best;
}

void main() {
  test('阅读题短文与题目与第 1 单元教材核验文本无长片段重合', () {
    final dir = Directory('../../docs/source-texts');
    final source = dir
        .listSync()
        .whereType<File>()
        .where(
          (f) => f.uri.pathSegments.last.startsWith(
            'chinese-$defaultChineseVolume-u01-',
          ),
        )
        .map((f) => f.readAsStringSync().replaceAll(RegExp(r'\s'), ''))
        .join();
    expect(source, isNotEmpty);
    final reading =
        (jsonDecode(
              File('$testVolumeDir/chinese-unit1.json').readAsStringSync(),
            ) as Map<String, dynamic>)['stepD_reading']
            as Map<String, dynamic>;
    expect(
      longestOverlap(reading['passage'] as String, source),
      lessThanOrEqualTo(maxOverlap),
    );
    for (final q in reading['questions'] as List) {
      final m = q as Map<String, dynamic>;
      final t = (m['question'] as String) + (m['options'] as List).join();
      expect(
        longestOverlap(t, source),
        lessThanOrEqualTo(maxOverlap),
        reason: m['id'] as String,
      );
    }
  });
}
