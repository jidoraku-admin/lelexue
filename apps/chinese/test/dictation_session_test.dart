import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/dictation_session.dart';

void main() {
  test('每组至多 5 个且只含给定会写字，去重', () {
    final g = ['坡', '球', '招', '呼', '飘', '扬', '读', '坡'];
    expect(pickDictationChars(g), ['坡', '球', '招', '呼', '飘']);
    final r = pickDictationChars(g, rng: Random(1));
    expect(r.length, 5);
    expect(r.toSet().difference(g.toSet()), isEmpty);
    expect(r.toSet().length, 5);
    expect(pickDictationChars(['清', '晴']), ['清', '晴']);
  });

  test('听音词含该字，缺省回退字本身', () {
    expect(dictationClue('清', ['清水', '清楚']), '清水');
    expect(dictationClue('清', ['水']), '清');
    expect(dictationClue('清', const []), '清');
  });

  test('再看看的字在末尾重现且仅一轮', () {
    final s = DictationSession(['a', 'b', 'c']);
    expect(s.total, 3);
    s.answer(correct: false);
    s.answer(correct: true);
    s.answer(correct: true);
    expect(s.current, 'a');
    expect(s.total, 3);
    s.answer(correct: false);
    expect(s.isFinished, isTrue);
    expect(s.current, isNull);
    expect(s.lookAgainChars, {'a'});
  });

  test('全部写对则不重听', () {
    final s = DictationSession(['a', 'b']);
    s.answer(correct: true);
    s.answer(correct: true);
    expect(s.isFinished, isTrue);
    expect(s.lookAgainChars, isEmpty);
  });
}
