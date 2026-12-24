@TestOn('vm || browser')
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/option_shuffle.dart';

// EN-T-372：不依赖 dart:io，可用 flutter test --platform chrome 运行。
void main() {
  test('位置占比：2000 题答案各位置不超 40%，答案重映射正确', () {
    final counts = <int, int>{};
    for (var i = 0; i < 2000; i++) {
      final r = shuffleOptions('en_q_$i', ['a', 'b', 'c', 'd'], 0);
      expect(r.options[r.answerIndex], 'a');
      counts[r.answerIndex] = (counts[r.answerIndex] ?? 0) + 1;
    }
    expect(counts.length, 4);
    for (final c in counts.values) {
      expect(c / 2000, lessThanOrEqualTo(0.4), reason: '$counts');
    }
  });
}
