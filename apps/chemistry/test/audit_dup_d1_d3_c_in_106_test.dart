import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// C-IN-106：第一轮报告 D1–D3 完全重复题防回归（已删 lq-u04-l1-06、lq-u04-l2-17、lq-u05-l1-02）。
void main() {
  test('D1–D3：被删的重复题不再出现，课题库题干选项不重复', () {
    final raw = File('assets/rj/g9a/data/chemistry_lesson_questions.json')
        .readAsStringSync();
    for (final id in ['lq-u04-l1-06', 'lq-u04-l2-17', 'lq-u05-l1-02']) {
      expect(raw, isNot(contains('"$id"')), reason: id);
    }
    final decoded = jsonDecode(raw);
    final qs = (decoded is Map ? decoded['questions'] : decoded) as List;
    final seen = <String, String>{};
    for (final q in qs) {
      final key = '${q['prompt']}|${(q['options'] as List).join('/')}';
      expect(
        seen.containsKey(key),
        isFalse,
        reason: '${q['id']} 与 ${seen[key]} 题干选项全同',
      );
      seen[key] = q['id'] as String;
    }
  });
}
