import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/pep_extras.dart';

/// EN-T-341：字母页与 Reading time 解析；每篇阅读至少 2 题。
void main() {
  final l = File('assets/learn/pep/letters.json').readAsStringSync();
  final r = File('assets/learn/pep/reading_time.json').readAsStringSync();

  test('六个单元都有字母页与阅读，阅读至少 2 题', () {
    for (var u = 1; u <= 6; u++) {
      final lp = parseLettersPage(l, 'Unit $u');
      final rp = parseReadingPassage(r, 'Unit $u');
      expect(lp, isNotNull, reason: 'letters Unit $u');
      expect(lp!.letters, isNotEmpty);
      expect(rp, isNotNull, reason: 'reading Unit $u');
      expect(rp!.questions.length, greaterThanOrEqualTo(2));
      for (final q in rp.questions) {
        expect(q.answer, inInclusiveRange(0, q.options.length - 1));
      }
    }
  });

  test('字母页合计 26 个字母', () {
    var n = 0;
    for (var u = 1; u <= 6; u++) {
      n += parseLettersPage(l, 'Unit $u')!.letters.length;
    }
    expect(n, 26);
    expect(parseLettersPage(l, 'Unit 9'), isNull);
  });
}
