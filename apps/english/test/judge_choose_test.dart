import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/judge_choose.dart';
import 'package:lelexue_english/domain/judge_listen_choose.dart'
    show JudgeVerdict;

void main() {
  ChooseJudgement j({int answer = 1, int? chosen = 1, int n = 4}) =>
      judgeChoose(answerIndex: answer, chosen: chosen, optionCount: n);

  test('答对得 1 分', () {
    expect(j().verdict, JudgeVerdict.correct);
    expect(j().score, 1);
  });
  test('答错得 0 分', () {
    expect(j(chosen: 0).verdict, JudgeVerdict.wrong);
    expect(j(chosen: 0).score, 0);
  });
  test('未选或所选越界为 invalid', () {
    expect(j(chosen: null).verdict, JudgeVerdict.invalid);
    expect(j(chosen: -1).verdict, JudgeVerdict.invalid);
    expect(j(chosen: 4).verdict, JudgeVerdict.invalid);
  });
  test('选项数不在 2–6 或答案越界，题目不合格', () {
    expect(j(n: 1).verdict, JudgeVerdict.invalid);
    expect(j(n: 7).verdict, JudgeVerdict.invalid);
    expect(j(answer: 4).verdict, JudgeVerdict.invalid);
    expect(j(answer: -1).verdict, JudgeVerdict.invalid);
  });
  test('两个选项的题也可判', () {
    expect(j(n: 2, answer: 0, chosen: 0).verdict, JudgeVerdict.correct);
  });
}
