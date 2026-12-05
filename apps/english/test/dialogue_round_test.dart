import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/dialogue_question.dart';
import 'package:lelexue_english/domain/dialogue_round.dart';
import 'package:lelexue_english/domain/judge_listen_choose.dart'
    show JudgeVerdict;

DialogueQuestion _q(String id, {int answer = 0, int level = 2}) =>
    DialogueQuestion(
      id: id,
      lineBefore: 'Hi!',
      lineAfter: '',
      options: const ['a', 'b', 'c'],
      answerIndex: answer,
      level: level,
      explanation: '',
    );

void main() {
  test('最多取句数，顺利需 2/3', () {
    final r = DialogueRound([for (var i = 0; i < 5; i++) _q('$i')]);
    expect(r.questions.length, 3);
    expect(r.turnsNeeded, 2);
  });

  test('全部选对：聊天成功', () {
    final r = DialogueRound([_q('1'), _q('2', answer: 2), _q('3')]);
    expect(r.submit(0), JudgeVerdict.correct);
    expect(r.submit(2), JudgeVerdict.correct);
    expect(r.submit(0), JudgeVerdict.correct);
    expect(r.finished, isTrue);
    expect(r.succeeded, isTrue);
  });

  test('未选不消耗次数；错两次走入岔路后进入下一句', () {
    final r = DialogueRound([_q('1'), _q('2')], turns: 2);
    expect(r.submit(null), JudgeVerdict.invalid);
    expect(r.submit(9), JudgeVerdict.invalid);
    expect(r.submit(1), JudgeVerdict.wrong);
    expect(r.currentIndex, 0);
    expect(r.submit(2), JudgeVerdict.wrong);
    expect(r.states.first, DialogueTurnState.detour);
    expect(r.currentIndex, 1);
  });

  test('顺利数不足不成功；空题库不成功；星级不合格不推进', () {
    final r = DialogueRound([_q('1'), _q('2')], turns: 2);
    r.submit(0);
    r.submit(1);
    r.submit(1);
    expect(r.finished, isTrue);
    expect(r.smoothCount, 1);
    expect(r.succeeded, isFalse);
    expect(DialogueRound(const []).succeeded, isFalse);
    final bad = DialogueRound([_q('x', level: 1)]);
    expect(bad.submit(0), JudgeVerdict.invalid);
    expect(bad.currentIndex, 0);
  });
}
