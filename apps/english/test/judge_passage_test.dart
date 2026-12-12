import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/judge_listen_choose.dart'
    show JudgeVerdict;
import 'package:lelexue_english/domain/judge_passage.dart';

void main() {
  test('答对得 1 分，答错 0 分', () {
    final ok = judgeJudgePassage(
      answerIndex: 1,
      chosen: 1,
      optionCount: 3,
      level: 3,
    );
    expect(ok.verdict, JudgeVerdict.correct);
    expect(ok.score, 1);
    final bad = judgeJudgePassage(
      answerIndex: 1,
      chosen: 0,
      optionCount: 3,
      level: 3,
    );
    expect(bad.verdict, JudgeVerdict.wrong);
    expect(bad.score, 0);
  });
  test('星级不是 3 为 invalid', () {
    expect(
      judgeJudgePassage(
        answerIndex: 0,
        chosen: 0,
        optionCount: 3,
        level: 1,
      ).verdict,
      JudgeVerdict.invalid,
    );
    expect(
      judgeJudgePassage(
        answerIndex: 0,
        chosen: 0,
        optionCount: 3,
        level: 2,
      ).verdict,
      JudgeVerdict.invalid,
    );
  });
  test('未作答、越界、题目不合格为 invalid', () {
    expect(
      judgeJudgePassage(
        answerIndex: 0,
        chosen: null,
        optionCount: 3,
        level: 3,
      ).verdict,
      JudgeVerdict.invalid,
    );
    expect(
      judgeJudgePassage(
        answerIndex: 0,
        chosen: 5,
        optionCount: 3,
        level: 3,
      ).verdict,
      JudgeVerdict.invalid,
    );
    expect(
      judgeJudgePassage(
        answerIndex: 3,
        chosen: 0,
        optionCount: 3,
        level: 3,
      ).verdict,
      JudgeVerdict.invalid,
    );
    expect(
      judgeJudgePassage(
        answerIndex: 0,
        chosen: 0,
        optionCount: 1,
        level: 3,
      ).verdict,
      JudgeVerdict.invalid,
    );
  });
}
