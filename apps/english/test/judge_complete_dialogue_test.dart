import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/judge_choose.dart';
import 'package:lelexue_english/domain/judge_complete_dialogue.dart';
import 'package:lelexue_english/domain/judge_listen_choose.dart'
    show JudgeVerdict;

void main() {
  ChooseJudgement judge({
    int answer = 1,
    int? chosen = 1,
    int n = 3,
    int level = 2,
  }) => judgeCompleteDialogue(
    answerIndex: answer,
    chosen: chosen,
    optionCount: n,
    level: level,
  );

  test('2、3 星答对得 1 分', () {
    expect(judge().verdict, JudgeVerdict.correct);
    expect(judge(level: 3).score, 1);
  });
  test('答错得 0 分', () {
    expect(judge(chosen: 0).verdict, JudgeVerdict.wrong);
    expect(judge(chosen: 0).score, 0);
  });
  test('星级不是 2、3，题目不合格', () {
    expect(judge(level: 1).verdict, JudgeVerdict.invalid);
    expect(judge(level: 4).verdict, JudgeVerdict.invalid);
  });
  test('未选、越界、选项数不合格为 invalid', () {
    expect(judge(chosen: null).verdict, JudgeVerdict.invalid);
    expect(judge(chosen: 3).verdict, JudgeVerdict.invalid);
    expect(judge(n: 1).verdict, JudgeVerdict.invalid);
    expect(judge(answer: 3).verdict, JudgeVerdict.invalid);
  });
}
