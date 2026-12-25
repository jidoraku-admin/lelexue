import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/crossword_round.dart';
import 'package:lelexue_english/domain/fragment_word_round.dart';
import 'package:lelexue_english/domain/lesson_scope.dart';
import 'package:lelexue_english/domain/unit_loader.dart';

// EN-T-473：碎片拼词、交叉填字按课过滤——第 N 课只出本课和已学过各课的词，不出后面课的词。
void main() {
  for (var u = 1; u <= 6; u++) {
    for (var n = 1; n <= 3; n++) {
      test('Unit $u 第 $n 课：碎片拼词、交叉填字的词都在本课及前面各课内，且够一局', () {
        final unit = const UnitLoader().parse(
          File('assets/data/pep/unit$u.json').readAsStringSync(),
        );
        final allowed = {
          for (var i = 0; i < n; i++)
            ...unit.lessons[i].words.map((w) => w.toLowerCase()),
        };
        final later = {
          for (var i = n; i < unit.lessons.length; i++)
            ...unit.lessons[i].words.map((w) => w.toLowerCase()),
        }..removeAll(allowed);

        final words = unitWordsForLesson(unit, n);
        expect(words, isNotEmpty);
        for (final w in words) {
          expect(allowed, contains(w.en.toLowerCase()), reason: '词表 ${w.en}');
        }
        // 本课词排在最前。
        final own = unit.lessons[n - 1].words;
        final ownCount = words.where((w) => own.contains(w.en)).length;
        expect(
          words.take(ownCount).every((w) => own.contains(w.en)),
          isTrue,
          reason: '本课词应在前',
        );

        final frag = fragmentWordsFrom(words);
        expect(frag, isNotNull, reason: '碎片拼词够一局');
        for (final f in frag!) {
          expect(later, isNot(contains(f.word)), reason: '碎片拼词 ${f.word}');
          expect(allowed, contains(f.word));
        }
        for (var off = 0; off < 6; off++) {
          final placed = crosswordFrom(words, offset: off * 3);
          expect(placed, isNotNull, reason: '交叉填字 offset $off 能排出');
          for (final p in placed!) {
            expect(allowed, contains(p.word.word), reason: p.word.word);
            expect(later, isNot(contains(p.word.word)));
          }
        }
      });
    }
  }

  test('不给课号时取整个单元词表（原行为）', () {
    final unit = const UnitLoader().parse(
      File('assets/data/pep/unit1.json').readAsStringSync(),
    );
    expect(unitWordsForLesson(unit, null).length, unit.words.length);
  });
}
