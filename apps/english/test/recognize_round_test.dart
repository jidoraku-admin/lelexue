import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/choose_question.dart';
import 'package:lelexue_english/domain/judge_listen_choose.dart'
    show JudgeVerdict;
import 'package:lelexue_english/domain/recognize_round.dart';

ChooseQuestion _q(String id, {int answer = 0}) => ChooseQuestion(
      id: id,
      stem: 's',
      options: const ['a', 'b', 'c'],
      answerIndex: answer,
      explanation: '',
    );

void main() {
  test('最多取题数，过关需 2/3', () {
    final r = RecognizeRound([for (var i = 0; i < 9; i++) _q('$i')]);
    expect(r.questions.length, 5);
    expect(r.needed, 4);
  });

  test('未选与越界不作答、不推进', () {
    final r = RecognizeRound([_q('1')]);
    expect(r.submit(null), JudgeVerdict.invalid);
    expect(r.submit(9), JudgeVerdict.invalid);
    expect(r.currentIndex, 0);
  });

  test('每题只作答一次：答错立即推进并给出正确答案索引', () {
    final r = RecognizeRound([_q('1', answer: 2), _q('2')], count: 2);
    expect(r.submit(0), JudgeVerdict.wrong);
    expect(r.lastRevealIndex, 2);
    expect(r.currentIndex, 1);
    expect(r.states.first, RecognizeState.wrong);
    expect(r.submit(0), JudgeVerdict.correct);
    expect(r.lastRevealIndex, isNull);
  });

  test('达标过关，不达标不过关', () {
    final ok = RecognizeRound([_q('1'), _q('2'), _q('3')], count: 3);
    ok.submit(0);
    ok.submit(0);
    ok.submit(1);
    expect(ok.finished, isTrue);
    expect(ok.passed, isTrue);
    final bad = RecognizeRound([_q('1'), _q('2'), _q('3')], count: 3);
    bad.submit(1);
    bad.submit(1);
    bad.submit(0);
    expect(bad.passed, isFalse);
  });

  test('空题库不过关；结束后提交无效', () {
    final r = RecognizeRound(const []);
    expect(r.finished, isTrue);
    expect(r.passed, isFalse);
    expect(r.submit(0), JudgeVerdict.invalid);
  });

  test('视听常量符合方案 C', () {
    expect(RecognizeRound.wrongRevealMs, 1500);
    expect(RecognizeRound.correctGlowMs, 400);
  });
}
