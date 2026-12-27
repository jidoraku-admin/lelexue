import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/gate_round.dart';
import 'package:lelexue_english/domain/judge_listen_choose.dart'
    show JudgeVerdict;
import 'package:lelexue_english/domain/transform_question.dart';

TransformQuestion _text(String id, String ans, {int level = 2}) =>
    TransformQuestion(
      id: id,
      stem: 's',
      level: level,
      explanation: '',
      accepted: [ans],
    );

TransformQuestion _seq(String id) => TransformQuestion(
  id: id,
  stem: 's',
  level: 2,
  explanation: '',
  tokens: const [('a', 'Hi'), ('b', 'Tom')],
  order: const ['a', 'b'],
);

void main() {
  test('只取 2★ 题，最多守卫数', () {
    final r = GateRound([
      _text('1', 'a', level: 3),
      _text('2', 'b'),
      _text('3', 'c'),
      _text('4', 'd'),
      _text('5', 'e'),
    ]);
    expect(r.questions.map((q) => q.id), ['2', '3', '4']);
    expect(r.passNeeded, 2);
  });

  test('全部答对：门打开', () {
    final r = GateRound([_text('1', 'Hello'), _seq('2'), _text('3', 'Bye')]);
    expect(r.submit(text: ' hello. '), JudgeVerdict.correct);
    expect(r.submit(chosen: ['a', 'b']), JudgeVerdict.correct);
    expect(r.submit(text: 'bye'), JudgeVerdict.correct);
    expect(r.finished, isTrue);
    expect(r.gateOpen, isTrue);
  });

  test('未作答不消耗次数；错两次被拦下后进入下一位', () {
    final r = GateRound([_text('1', 'Hello'), _text('2', 'Bye')], guards: 2);
    expect(r.submit(text: ' '), JudgeVerdict.invalid);
    expect(r.submit(text: 'x'), JudgeVerdict.wrong);
    expect(r.currentIndex, 0);
    expect(r.submit(text: 'y'), JudgeVerdict.wrong);
    expect(r.states.first, GateGuardState.blocked);
    expect(r.currentIndex, 1);
  });

  test('EN-T-598：错一次再对的守卫放行但不算一次做对', () {
    final r = GateRound([_text('1', 'a'), _text('2', 'b'), _text('3', 'c')]);
    expect(r.submit(text: 'a'), JudgeVerdict.correct);
    expect(r.submit(text: 'x'), JudgeVerdict.wrong);
    expect(r.submit(text: 'b'), JudgeVerdict.correct);
    expect(r.submit(text: 'c'), JudgeVerdict.correct);
    expect(r.passedCount, 3);
    expect(r.firstTryCount, 2);
  });

  test('通过数不足门不开；空题库不开', () {
    final r = GateRound([_text('1', 'a'), _text('2', 'b')], guards: 2);
    r.submit(text: 'a');
    r.submit(text: 'x');
    r.submit(text: 'x');
    expect(r.finished, isTrue);
    expect(r.passedCount, 1);
    expect(r.passNeeded, 2);
    expect(r.gateOpen, isFalse);
    expect(GateRound(const []).gateOpen, isFalse);
    expect(GateRound(const []).submit(text: 'a'), JudgeVerdict.invalid);
  });
}
