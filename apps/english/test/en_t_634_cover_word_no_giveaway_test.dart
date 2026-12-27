import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/cover_word_round.dart';
import 'package:lelexue_english/domain/unit.dart';

// EN-T-634：遮英文时题面（中文释义）不得带出答案的英文，如「我们（作宾语，如 help us）」。
void main() {
  for (var n = 1; n <= 6; n++) {
    test('unit$n：遮英文题面不含答案英文', () {
      final u = jsonDecode(
        File('assets/data/pep/unit$n.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      final words = [
        for (final w in u['words'] as List)
          Word(en: '${(w as Map)['en']}', zh: '${w['zh']}'),
      ];
      for (var seed = 0; seed < 20; seed++) {
        final r = CoverWordRound(words, coverZh: false, seed: seed, count: 12);
        while (!r.finished) {
          final en = r.current.en.toLowerCase();
          final shown = r.shown.toLowerCase();
          expect(
            RegExp('\\b${RegExp.escape(en)}\\b').hasMatch(shown),
            isFalse,
            reason: 'unit$n 题面「${r.shown}」带出答案 ${r.current.en}',
          );
          r.pick(r.options.indexOf(r.answer));
          r.next();
        }
      }
    });
  }
}
