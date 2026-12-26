import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/choose_question.dart';
import 'package:lelexue_english/domain/dialogue_question.dart';
import 'package:lelexue_english/domain/listen_choose_question.dart';

// EN-T-459：本科真题库（PEP U1–6 的选择 / 听选 / 补全对话）洗牌后，
// 正确答案在各位置的占比，防止答案总在第一位或分布不均。
Map<int, int> _count() {
  final counts = <int, int>{};
  void add(int a) => counts[a] = (counts[a] ?? 0) + 1;
  const d = 'assets/data/pep/question_bank';
  String read(int n, String kind) =>
      File('$d/unit${n}_$kind.json').readAsStringSync();
  for (var n = 1; n <= 6; n++) {
    for (final q in parseChooseBank(read(n, 'choose'))) {
      add(q.answerIndex);
    }
    for (final q in parseListenChooseBank(read(n, 'listen_choose'))) {
      add(q.answerIndex);
    }
    for (final q in parseDialogueBank(read(n, 'complete_dialogue'))) {
      add(q.answerIndex);
    }
  }
  return counts;
}

void main() {
  test('本科真题库正确答案位置分布均匀（各位置占比 18%～40%）', () {
    final counts = _count();
    final total = counts.values.fold<int>(0, (a, b) => a + b);
    expect(total, greaterThan(300));
    // 题库为 3 选项为主，理想占比约 33%；上限放到 40%，下限 18%。
    for (final e in counts.entries) {
      final r = e.value / total;
      expect(r, inInclusiveRange(0.18, 0.40), reason: '位置 ${e.key}：$counts');
    }
    expect(counts.length, greaterThanOrEqualTo(3), reason: '$counts');
  });
}
