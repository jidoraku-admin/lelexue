import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/judge_listen_choose.dart'
    show JudgeVerdict;
import 'package:lelexue_english/domain/listen_choose_question.dart';
import 'package:lelexue_english/domain/treasure_round.dart';

ListenChooseQuestion _q(String id, {int answer = 0, String audio = 'cat'}) =>
    ListenChooseQuestion(
      id: id,
      audio: audio,
      prompt: '',
      options: const ['a', 'b', 'c'],
      answerIndex: answer,
      explanation: '',
    );

void main() {
  test('EN-T-608：给 seed 洗牌，9 处宝藏，每局出的题不同；不给 seed 保持原顺序', () {
    final bank = [for (var i = 0; i < 12; i++) _q('$i')];
    final a = TreasureRound(bank, spots: 9, seed: 1);
    final b = TreasureRound(bank, spots: 9, seed: 2);
    expect(a.questions.length, 9);
    expect(a.treasuresNeeded, 6);
    expect(
      a.questions.map((q) => q.id).toList(),
      isNot(b.questions.map((q) => q.id).toList()),
    );
    expect(a.questions.map((q) => q.id).toSet().length, 9);
    final plain = TreasureRound(bank, spots: 9);
    expect(plain.questions.map((q) => q.id), [
      for (var i = 0; i < 9; i++) '$i',
    ]);
    // 题库只有 3 题时，有几题挖几处。
    expect(
      TreasureRound(bank.take(3).toList(), spots: 9, seed: 5).questions.length,
      3,
    );
  });

  test('最多取处数，需找到 2/3', () {
    final r = TreasureRound([for (var i = 0; i < 5; i++) _q('$i')]);
    expect(r.questions.length, 3);
    expect(r.treasuresNeeded, 2);
  });

  test('挖宝格：可自选格子，挖过的格不能再选，全挖完才结束', () {
    final r = TreasureRound([_q('1'), _q('2', answer: 2), _q('3')]);
    expect(r.selectSpot(2), isTrue);
    expect(r.currentQuestion!.id, '3');
    expect(r.submit(0), JudgeVerdict.correct);
    expect(r.states[2], TreasureState.found);
    expect(r.selectSpot(2), isFalse);
    expect(r.selectSpot(9), isFalse);
    expect(r.finished, isFalse);
    expect(r.submit(0), JudgeVerdict.correct); // 回到第一个未挖的格
    expect(r.submit(2), JudgeVerdict.correct);
    expect(r.finished, isTrue);
    expect(r.currentQuestion, isNull);
  });

  test('全部选对：寻宝成功', () {
    final r = TreasureRound([_q('1'), _q('2', answer: 2), _q('3')]);
    expect(r.submit(0), JudgeVerdict.correct);
    expect(r.submit(2), JudgeVerdict.correct);
    expect(r.submit(0), JudgeVerdict.correct);
    expect(r.finished, isTrue);
    expect(r.succeeded, isTrue);
  });

  test('未选不消耗次数；错两次宝藏错过并进入下一处', () {
    final r = TreasureRound([_q('1'), _q('2')], spots: 2);
    expect(r.submit(null), JudgeVerdict.invalid);
    expect(r.submit(9), JudgeVerdict.invalid);
    expect(r.submit(1), JudgeVerdict.wrong);
    expect(r.currentIndex, 0);
    expect(r.submit(2), JudgeVerdict.wrong);
    expect(r.states.first, TreasureState.missed);
    expect(r.currentIndex, 1);
  });

  test('找到数不足不成功；空题库不成功；无音频不推进', () {
    final r = TreasureRound([_q('1'), _q('2')], spots: 2);
    r.submit(0);
    r.submit(1);
    r.submit(1);
    expect(r.finished, isTrue);
    expect(r.foundCount, 1);
    expect(r.succeeded, isFalse);
    expect(TreasureRound(const []).succeeded, isFalse);
    final bad = TreasureRound([_q('x', audio: '')]);
    expect(bad.submit(0), JudgeVerdict.invalid);
    expect(bad.currentIndex, 0);
  });

  test('播放默认 2 次，换处重置', () {
    final r = TreasureRound([_q('1'), _q('2', audio: 'dog')]);
    expect(r.play(), 'cat');
    expect(r.play(), 'cat');
    expect(r.play(), isNull);
    r.submit(0);
    expect(r.play(), 'dog');
  });
}
