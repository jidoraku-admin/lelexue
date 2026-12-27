import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/cover_word_round.dart';
import 'package:lelexue_english/domain/unit.dart';

Word w(String en, String zh) => Word(en: en, zh: zh);

void main() {
  final words = [
    w('mother', '母亲'),
    w('mum', '妈妈'),
    w('father', '父亲'),
    w('dad', '爸爸'),
    w('good', '好的'),
    w('nice', '好的；令人愉快的'),
    w('cat', '猫'),
    w('dog', '狗'),
    w('Miss', '小姐'),
    w('bird', '鸟'),
  ];
  test('同一道三选一里不出现近义词，也不拿首字母大写的词遮英文', () {
    for (var seed = 0; seed < 60; seed++) {
      for (final zh in [true, false]) {
        final r = CoverWordRound(words, coverZh: zh, seed: seed, count: 10);
        for (final it in r.items) {
          final ens = [
            for (final o in it.options)
              words.firstWhere((x) => (zh ? x.zh : x.en) == o).en,
          ];
          for (final g in [
            {'mother', 'mum'},
            {'father', 'dad'},
            {'good', 'nice'},
          ]) {
            expect(ens.where(g.contains).length, lessThan(2), reason: '$ens');
          }
          if (!zh) expect(it.word.en, isNot('Miss'));
        }
      }
    }
  });
  test('单字答案的提示不直接给答案', () {
    final r = CoverWordRound(
      [w('cat', '猫'), w('dog', '狗'), w('bird', '鸟')],
      coverZh: true,
      count: 3,
    );
    final wrong = r.options.indexWhere((o) => o != r.answer);
    r.pick(wrong);
    expect(r.hint, isNot(contains(r.answer)));
  });
}
