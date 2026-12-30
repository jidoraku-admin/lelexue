import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// 考试线程移出 23 道题的 5 个点（无学习内容）：补学习屏与每点至少 5 道练习题。
void main() {
  const points = {
    'english.g3.v1.u03.k005': ('assets/learn/pep/unit3.json', 'Listen and do'),
    'english.g3.v1.u04.k008': ('assets/learn/pep/unit4.json', 'give us'),
    'english.g3.v1.u06.k007': ('assets/learn/pep/unit6.json', 'o\'clock'),
    'english.g3.v1.u06.k010': ('assets/learn/pep/unit6.json', 'legs'),
    'english.g3.v1.u06.k011': ('assets/learn/pep/unit6.json', 'odd'),
  };

  test('5 个点各有一屏学习内容', () {
    for (final e in points.entries) {
      final txt = File(e.value.$1).readAsStringSync();
      expect(txt, contains(e.value.$2), reason: e.key);
    }
  });

  test('5 个点各有至少 5 道练习题（v1 标注）', () {
    final counts = <String, int>{};
    for (final u in [3, 4, 6]) {
      final d = jsonDecode(
        File('assets/data/pep/question_bank/unit${u}_choose.json')
            .readAsStringSync(),
      ) as Map<String, dynamic>;
      for (final q in (d['questions'] as List).cast<Map<String, dynamic>>()) {
        for (final k in ((q['knowledgePointsV1'] ?? []) as List)) {
          counts[k as String] = (counts[k] ?? 0) + 1;
        }
      }
    }
    for (final k in points.keys) {
      expect(counts[k] ?? 0, greaterThanOrEqualTo(5), reason: k);
    }
  });
}
