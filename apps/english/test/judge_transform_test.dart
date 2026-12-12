import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/judge_listen_choose.dart'
    show JudgeVerdict;
import 'package:lelexue_english/domain/judge_transform.dart';

void main() {
  final acc = ['I like apples.', 'I like apple.'];
  test('文本：忽略大小写、空格、句末标点', () {
    final r = judgeTransformText(
      accepted: acc,
      input: '  i  LIKE apples ',
      level: 2,
    );
    expect(r.verdict, JudgeVerdict.correct);
    expect(r.score, 1);
    expect(
      judgeTransformText(
        accepted: acc,
        input: 'I like apple!',
        level: 3,
      ).verdict,
      JudgeVerdict.correct,
    );
  });
  test('文本：答错 0 分', () {
    final r = judgeTransformText(
      accepted: acc,
      input: 'I likes apples',
      level: 2,
    );
    expect(r.verdict, JudgeVerdict.wrong);
    expect(r.score, 0);
  });
  test('文本：未作答、题目不合格、星级不符为 invalid', () {
    expect(
      judgeTransformText(accepted: acc, input: null, level: 2).verdict,
      JudgeVerdict.invalid,
    );
    expect(
      judgeTransformText(accepted: acc, input: ' . ', level: 2).verdict,
      JudgeVerdict.invalid,
    );
    expect(
      judgeTransformText(accepted: [], input: 'a', level: 2).verdict,
      JudgeVerdict.invalid,
    );
    expect(
      judgeTransformText(accepted: [''], input: 'a', level: 2).verdict,
      JudgeVerdict.invalid,
    );
    expect(
      judgeTransformText(
        accepted: acc,
        input: 'I like apples',
        level: 1,
      ).verdict,
      JudgeVerdict.invalid,
    );
  });
  final order = ['a', 'b', 'c'];
  test('排序：顺序一致得 1 分，否则 0 分', () {
    expect(
      judgeTransformSequence(
        order: order,
        chosen: ['a', 'b', 'c'],
        level: 2,
      ).score,
      1,
    );
    expect(
      judgeTransformSequence(
        order: order,
        chosen: ['b', 'a', 'c'],
        level: 2,
      ).verdict,
      JudgeVerdict.wrong,
    );
    expect(
      judgeTransformSequence(
        order: order,
        chosen: ['a', 'b'],
        level: 3,
      ).verdict,
      JudgeVerdict.wrong,
    );
  });
  test('排序：空作答、题目不合格、星级不符为 invalid', () {
    expect(
      judgeTransformSequence(order: order, chosen: [], level: 2).verdict,
      JudgeVerdict.invalid,
    );
    expect(
      judgeTransformSequence(order: [], chosen: ['a'], level: 2).verdict,
      JudgeVerdict.invalid,
    );
    expect(
      judgeTransformSequence(
        order: ['a', 'a'],
        chosen: ['a', 'a'],
        level: 2,
      ).verdict,
      JudgeVerdict.invalid,
    );
    expect(
      judgeTransformSequence(order: order, chosen: order, level: 1).verdict,
      JudgeVerdict.invalid,
    );
  });
}
