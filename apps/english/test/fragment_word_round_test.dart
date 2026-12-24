import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/fragment_word_round.dart';

List<FragmentWord> _w() => const [
  FragmentWord(word: 'cat', zh: '猫'),
  FragmentWord(word: 'apple', zh: '苹果'),
  FragmentWord(word: 'teacher', zh: '老师'),
];

void main() {
  test('拆碎片：短词单字母，长词两两一片', () {
    expect(splitFragments('cat'), ['c', 'a', 't']);
    expect(splitFragments('apple'), ['ap', 'pl', 'e']);
    expect(splitFragments(''), isEmpty);
  });

  test('碎片散着摆，错片不扣分、不推进', () {
    final r = FragmentWordRound(words: _w());
    expect(r.pool.join(), isNot('cat'));
    final wrong = r.pool.indexWhere((f) => f != 'c');
    expect(r.pick(wrong), FragmentMove.wrong);
    expect(r.built, '');
    expect(r.pick(99), FragmentMove.ignored);
  });

  test('跟着提示一路拼完：划掉全部词，不会输', () {
    final r = FragmentWordRound(words: _w());
    var guard = 0;
    while (!r.isFinished && guard++ < 100) {
      r.pick(r.hint!);
    }
    expect(r.isFinished, isTrue);
    expect(r.doneWords, 3);
    expect(r.learned.map((e) => e.word), ['cat', 'apple', 'teacher']);
  });

  test('取词：去重、过滤非字母，不足返回 null', () {
    expect(
      fragmentWordsFrom([
        (en: 'cat', zh: '猫'),
        (en: 'Cat', zh: '猫'),
        (en: 'ice cream', zh: '冰淇淋'),
      ]),
      isNull,
    );
    final ok = fragmentWordsFrom([
      (en: 'cat', zh: '猫'),
      (en: 'dog', zh: '狗'),
      (en: 'pig', zh: '猪'),
      (en: 'a b', zh: 'x'),
    ]);
    expect(ok!.length, 3);
  });
}
