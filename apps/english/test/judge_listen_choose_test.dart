import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/judge_listen_choose.dart';

void main() {
  ListenChooseJudgement j({
    int answer = 1,
    int? chosen = 1,
    int n = 3,
    bool audio = true,
  }) => judgeListenChoose(
    answerIndex: answer,
    chosen: chosen,
    optionCount: n,
    hasAudio: audio,
  );

  test('答对得 1 分', () {
    expect(j().verdict, JudgeVerdict.correct);
    expect(j().score, 1);
  });
  test('答错得 0 分', () {
    expect(j(chosen: 0).verdict, JudgeVerdict.wrong);
    expect(j(chosen: 0).score, 0);
  });
  test('无音频的题不合格', () {
    expect(j(audio: false).verdict, JudgeVerdict.invalid);
  });
  test('未选或所选越界为 invalid', () {
    expect(j(chosen: null).verdict, JudgeVerdict.invalid);
    expect(j(chosen: 3).verdict, JudgeVerdict.invalid);
    expect(j(chosen: -1).verdict, JudgeVerdict.invalid);
  });
  test('答案索引或选项数不合格为 invalid', () {
    expect(j(answer: 3).verdict, JudgeVerdict.invalid);
    expect(j(n: 1, answer: 0, chosen: 0).verdict, JudgeVerdict.invalid);
    expect(j(n: 7).verdict, JudgeVerdict.invalid);
  });
}
