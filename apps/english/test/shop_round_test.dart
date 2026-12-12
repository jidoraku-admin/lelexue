import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/choose_question.dart';
import 'package:lelexue_english/domain/judge_listen_choose.dart'
    show JudgeVerdict;
import 'package:lelexue_english/domain/shop_round.dart';

ChooseQuestion _q(String id, {int answer = 0}) => ChooseQuestion(
      id: id,
      stem: 's',
      options: const ['a', 'b', 'c'],
      answerIndex: answer,
      explanation: '',
    );

void main() {
  test('最多取交易数，成交需 2/3', () {
    final r = ShopRound([for (var i = 0; i < 5; i++) _q('$i')]);
    expect(r.questions.length, 3);
    expect(r.dealsNeeded, 2);
  });

  test('全部选对：买卖成功', () {
    final r = ShopRound([_q('1'), _q('2', answer: 2), _q('3')]);
    expect(r.submit(0), JudgeVerdict.correct);
    expect(r.submit(2), JudgeVerdict.correct);
    expect(r.submit(0), JudgeVerdict.correct);
    expect(r.finished, isTrue);
    expect(r.succeeded, isTrue);
  });

  test('未选不消耗次数；错两次交易告吹后进入下一笔', () {
    final r = ShopRound([_q('1'), _q('2')], deals: 2);
    expect(r.submit(null), JudgeVerdict.invalid);
    expect(r.submit(9), JudgeVerdict.invalid);
    expect(r.submit(1), JudgeVerdict.wrong);
    expect(r.currentIndex, 0);
    expect(r.submit(2), JudgeVerdict.wrong);
    expect(r.states.first, ShopDealState.failed);
    expect(r.currentIndex, 1);
  });

  test('成交数不足不成功；空题库不成功', () {
    final r = ShopRound([_q('1'), _q('2')], deals: 2);
    r.submit(0);
    r.submit(1);
    r.submit(1);
    expect(r.finished, isTrue);
    expect(r.doneCount, 1);
    expect(r.succeeded, isFalse);
    expect(ShopRound(const []).succeeded, isFalse);
    expect(ShopRound(const []).submit(0), JudgeVerdict.invalid);
  });
}
