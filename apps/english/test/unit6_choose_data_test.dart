import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/content_entry.dart';

/// Unit 6 选择题数据检查（WBS 3.3，EN-T-017）：每个知识点不少于 20 题。
void main() {
  final bank = jsonDecode(
    File('assets/data/question_bank/unit6_choose.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final unit = jsonDecode(
    File('assets/data/unit6.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final kpIds = [
    for (final k in unit['knowledgePoints'] as List) (k as Map)['id'] as String,
  ];
  final qs = (bank['questions'] as List).cast<Map<String, dynamic>>();

  test('id 唯一，题型为 choose', () {
    expect(qs.map((q) => q['id']).toSet().length, qs.length);
    for (final q in qs) {
      expect(q['itemType'], 'choose');
    }
  });

  test('每个知识点不少于 20 题，且 1、2、3 星都有题', () {
    expect(kpIds.length, 5);
    for (final kp in kpIds) {
      final mine = qs
          .where((q) => (q['knowledgePoints'] as List).contains(kp))
          .toList();
      expect(mine.length, greaterThanOrEqualTo(20), reason: kp);
      for (final lv in [1, 2, 3]) {
        expect(
          mine.where((q) => q['level'] == lv),
          isNotEmpty,
          reason: '$kp $lv★',
        );
      }
    }
  });

  test('字段、选项数、答案合法', () {
    for (final q in qs) {
      final id = q['id'] as String;
      for (final kp in q['knowledgePoints'] as List) {
        expect(
          kKnowledgeCodePattern.hasMatch(kp as String),
          isTrue,
          reason: id,
        );
        expect(kpIds, contains(kp));
      }
      final opts = [
        for (final o in q['options'] as List) (o as Map)['text'] as String,
      ];
      expect(opts.toSet().length, opts.length, reason: id);
      final lv = q['level'] as int;
      if (lv == 1) expect(opts.length, 3, reason: id);
      if (lv == 3) expect(opts.length, 4, reason: id);
      final idx = (q['answer'] as Map)['index'] as int;
      expect(idx, inInclusiveRange(0, opts.length - 1), reason: id);
      expect(q['status'], 'draft');
      expect(q['validation'], 'not_checked');
    }
  });
}
