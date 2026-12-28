import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// CH-207：第八单元第 4 课（全册第 26 课）举一反三不少于 3 题，答案合法、句子不重复。
void main() {
  test('unit8 第 26 课举一反三 ≥3 题且选项合法', () {
    final src = jsonDecode(
            File('assets/tongbian/g3a/chinese-unit8.json').readAsStringSync())
        as Map<String, dynamic>;
    final all = ((src['stepTransfer'] as Map)['questions'] as List)
        .cast<Map<String, dynamic>>();
    final qs = all.where((q) => q['lesson'] == 26).toList();
    expect(qs.length, greaterThanOrEqualTo(3));
    expect(all.map((q) => q['id']).toSet().length, all.length);
    expect(all.map((q) => q['sentence']).toSet().length, all.length);
    for (final q in qs) {
      final o = (q['options'] as List).cast<String>();
      expect(o.toSet().length, o.length);
      expect(q['answerIndex'] as int, inInclusiveRange(0, o.length - 1));
      expect((q['sentence'] as String).contains('___'), isTrue);
    }
    expect(qs.map((q) => q['answerIndex']).toSet().length, greaterThan(1));
  });
}
