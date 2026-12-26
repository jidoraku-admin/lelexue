import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/lesson_question_loader.dart';
import 'package:lelexue_chemistry/content/unit1_question_loader.dart';

/// C-IN-106：本科真题库（走运行时加载器、共通洗牌后）4 选项题正确项位置占比 18%～32%。
void main() {
  test('真题库：洗牌后各位置占比在 1/k±8%（4 选项即 18%～32%）', () {
    // 选项数 k → 各题正确项位置。3 选项题不可能做到 ≤32%（总有一位 ≥33.3%），故按 1/k 取容差。
    final byK = <int, List<int>>{};
    void add(Iterable<dynamic> qs) {
      for (final q in qs) {
        byK
            .putIfAbsent(q.options.length as int, () => [])
            .add(q.answerIndex as int);
      }
    }

    add(
      parseLessonQuestions(
        File('assets/rj/g9a/data/chemistry_lesson_questions.json')
            .readAsStringSync(),
      ).values.expand((e) => e),
    );
    for (final f in Directory('assets/rj/g9a/data').listSync()) {
      if (f is! File || !f.path.endsWith('_questions.json')) continue;
      if (f.path.endsWith('lesson_questions.json')) continue;
      add(
        parseUnitQuestions(f.readAsStringSync()).sets.values.expand((e) => e),
      );
    }
    final total = byK.values.fold<int>(0, (a, b) => a + b.length);
    expect(total, greaterThan(500));
    final main3 = byK[3]!;
    expect(main3.length, greaterThan(500));
    byK.forEach((k, pos) {
      if (pos.length < 100) return; // 样本太少的选项数不做占比判断
      for (var p = 0; p < k; p++) {
        final r = pos.where((i) => i == p).length / pos.length;
        expect(
          r,
          inInclusiveRange(1 / k - 0.08, 1 / k + 0.08),
          reason: '$k 选项 位置 $p 占比 $r',
        );
      }
    });
  });
}
