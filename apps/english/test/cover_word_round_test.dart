import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/cover_word_round.dart';
import 'package:lelexue_english/domain/unit.dart';

const _words = [
  Word(en: 'cat', zh: '猫'),
  Word(en: 'dog', zh: '狗'),
  Word(en: 'pig', zh: '猪'),
  Word(en: 'duck', zh: '鸭子'),
  Word(en: 'bird', zh: '鸟'),
  Word(en: 'fish', zh: '鱼'),
  Word(en: 'bear', zh: '熊'),
];

int _right(CoverWordRound r) => r.options.indexOf(r.answer);
int _wrong(CoverWordRound r) =>
    List.generate(r.options.length, (i) => i).firstWhere((i) => i != _right(r));

void main() {
  test('EN-T-604：一局 6 个词，每题 3 个互不相同的选项，含答案', () {
    for (final cz in [true, false]) {
      final r = CoverWordRound(_words, coverZh: cz, seed: 3);
      expect(r.total, 6);
      for (var n = 0; n < r.total; n++) {
        expect(r.options.length, 3);
        expect(r.options.toSet().length, 3);
        expect(r.options, contains(r.answer));
        expect(r.pick(_right(r)), isTrue);
        r.next();
      }
      expect(r.finished, isTrue);
      expect(r.firstTry, 6);
    }
  });

  test('选错给提示可再选；一次对才算一次做对；错满亮出答案', () {
    final r = CoverWordRound(_words, coverZh: false, seed: 1);
    expect(r.pick(_wrong(r)), isFalse);
    expect(r.revealed, isFalse);
    expect(r.hint, contains('开头'));
    expect(r.pick(_right(r)), isTrue);
    expect(r.firstTry, 0);
    r.next();
    expect(r.pick(_wrong(r)), isFalse);
    expect(r.pick(_wrong(r)), isFalse);
    expect(r.revealed, isTrue, reason: '错满两次亮出答案');
    r.next();
    expect(r.pick(_right(r)), isTrue);
    expect(r.firstTry, 1);
  });

  test('词少于 3 个时选项数不超过词数；没选对不能跳到下一题', () {
    final r = CoverWordRound(_words.take(2).toList(), coverZh: true);
    expect(r.options.length, 2);
    final before = r.index;
    r.next();
    expect(r.index, before);
  });
}
