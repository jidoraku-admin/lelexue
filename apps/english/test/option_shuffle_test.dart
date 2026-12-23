import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/choose_question.dart';
import 'package:lelexue_english/domain/listen_choose_question.dart';
import 'package:lelexue_english/domain/option_shuffle.dart';

void main() {
  test('同题顺序稳定且答案仍可判定', () {
    const opts = ['a', 'b', 'c', 'd'];
    final x = shuffleOptions('q1', opts, 0);
    final y = shuffleOptions('q1', opts, 0);
    expect(x.options, y.options);
    expect(x.answerIndex, y.answerIndex);
    expect(x.options[x.answerIndex], 'a');
    expect(x.options.toSet(), opts.toSet());
  });

  test('非法答案下标原样返回', () {
    final r = shuffleOptions('q', ['a', 'b'], 5);
    expect(r.options, ['a', 'b']);
  });

  test('题库各位置答案占比不超 50%', () {
    final dir = Directory('assets/data/pep/question_bank');
    final counts = <int, int>{};
    var total = 0;
    for (final f in dir.listSync().whereType<File>()) {
      final name = f.path.split('/').last;
      final src = f.readAsStringSync();
      if (name.endsWith('_choose.json')) {
        for (final q in parseChooseBank(src)) {
          counts[q.answerIndex] = (counts[q.answerIndex] ?? 0) + 1;
          total++;
          expect(q.options[q.answerIndex].isNotEmpty, isTrue);
        }
      } else if (name.endsWith('_listen_choose.json')) {
        for (final q in parseListenChooseBank(src)) {
          counts[q.answerIndex] = (counts[q.answerIndex] ?? 0) + 1;
          total++;
        }
      }
    }
    expect(total, greaterThan(100));
    for (final c in counts.values) {
      expect(c / total, lessThanOrEqualTo(0.5));
    }
  });
}
