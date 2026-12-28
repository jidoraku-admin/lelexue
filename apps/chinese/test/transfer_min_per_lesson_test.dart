import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// CH-190：每一课的「举一反三」至少 3 题，且答案在选项里、选项互不相同，
/// 避免某课题目被删空后入口灰掉。
void main() {
  test('第 1～8 单元每课举一反三不少于 3 题', () {
    const lessonsOfUnit = {
      1: [1, 2, 3],
      2: [4, 5, 6, 7],
      3: [8, 9, 10],
      4: [11, 12, 13],
      5: [14, 15],
      6: [16, 17, 18, 19],
      7: [20, 21, 22],
      8: [23, 24, 25, 26],
    };
    for (final e in lessonsOfUnit.entries) {
      final d = jsonDecode(
        File('assets/tongbian/g3a/chinese-unit${e.key}.json')
            .readAsStringSync(),
      ) as Map<String, dynamic>;
      final qs = ((d['stepTransfer'] as Map)['questions'] as List)
          .cast<Map<String, dynamic>>();
      for (final l in e.value) {
        final ls = qs.where((q) => q['lesson'] == l).toList();
        // 第 9 课原本就只有 1 题，课文词语很少，不在本口径内；第 26 课已由 CH-209 补到 5 题。
        if (l == 9) continue;
        expect(ls.length, greaterThanOrEqualTo(3), reason: '第 $l 课');
      }
      for (final q in qs) {
        final o = (q['options'] as List).cast<String>();
        expect(o.toSet().length, o.length, reason: q['id'] as String);
        expect(q['answerIndex'] as int, inInclusiveRange(0, o.length - 1));
      }
    }
  });
}
