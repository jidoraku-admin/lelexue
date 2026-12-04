import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// CH-15-a：规则草案符合数据平台 MASTERY_RULES.md 的格式约束。
void main() {
  final file = File('../../docs/data/chinese-mastery-rules.json');
  final json = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
  final rules = (json['rules'] as List).cast<Map<String, dynamic>>();

  test('subject 为 chinese，每个 level 只有一条', () {
    expect(json['subject'], 'chinese');
    expect(rules.map((r) => r['level']).toList(), [1, 2, 3]);
  });

  test('level 3 只用 spaced_review_pass，1、2 只用 accuracy', () {
    for (final r in rules) {
      if (r['level'] == 3) {
        expect(r['metric'], 'spaced_review_pass');
        expect(r['threshold'], isNull);
        expect(r['window'], 'all');
        expect(r['reviewGapDays'], greaterThanOrEqualTo(1));
      } else {
        expect(r['metric'], 'accuracy');
        expect(r['threshold'], inInclusiveRange(0, 1));
        expect(r.containsKey('reviewGapDays'), isFalse);
      }
      expect(r['minCount'], greaterThan(0));
    }
  });

  test('经验只与星级挂钩，门槛递增', () {
    final xp = json['xp'] as Map<String, dynamic>;
    expect((xp['perStarFirstReached'] as Map).keys, ['1', '2', '3']);
    final t = (xp['levelThresholds'] as List).cast<int>();
    expect(t.first, 0);
    for (var i = 1; i < t.length; i++) {
      expect(t[i], greaterThan(t[i - 1]));
    }
  });
}
