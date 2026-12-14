import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// CH-15-b：mastery-rules/chinese.json 符合数据平台 MASTERY_RULES.md 的格式约束，
/// 且经验规则已拆到 chinese-xp.json。
void main() {
  Map<String, dynamic> load(String name) =>
      jsonDecode(File('mastery-rules/$name').readAsStringSync())
          as Map<String, dynamic>;

  final json = load('chinese.json');
  final rules = (json['rules'] as List).cast<Map<String, dynamic>>();

  test('顶层只有 subject 与 rules（不含 xp、note）', () {
    expect(json.keys.toSet(), {'subject', 'rules'});
    expect(json['subject'], 'chinese');
  });

  test('每条规则只含允许字段，每个 level 一条', () {
    const allowed = {
      'level',
      'itemType',
      'metric',
      'threshold',
      'minCount',
      'window',
      'reviewGapDays',
    };
    for (final r in rules) {
      expect(allowed.containsAll(r.keys), isTrue, reason: '$r');
      expect(r['itemType'], anyOf(isNull, isNotEmpty));
      expect(r['window'], anyOf('all', 'attempt'));
    }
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
        expect(r['threshold'], isA<num>());
        expect(r['threshold'], inInclusiveRange(0, 1));
        expect(r['reviewGapDays'], isNull);
      }
      expect(r['minCount'], isA<int>());
      expect(r['minCount'], greaterThan(0));
    }
  });

  test('经验只与星级挂钩，门槛递增', () {
    final x = load('chinese-xp.json');
    expect(x['subject'], 'chinese');
    final xp = x['xp'] as Map<String, dynamic>;
    expect((xp['perStarFirstReached'] as Map).keys, ['1', '2', '3']);
    final t = (xp['levelThresholds'] as List).cast<int>();
    expect(t.first, 0);
    for (var i = 1; i < t.length; i++) {
      expect(t[i], greaterThan(t[i - 1]));
    }
  });
}
