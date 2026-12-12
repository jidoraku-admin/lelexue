import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/choose_question.dart';
import 'package:lelexue_english/domain/first_outpost.dart';

ChooseQuestion q(String id, List<String> opts, int ans) => ChooseQuestion(
  id: id,
  stem: 's',
  options: opts,
  answerIndex: ans,
  explanation: '',
);

void main() {
  test('选最易词：选项少者优先，其次答案词短', () {
    final bank = [
      q('a', ['apple', 'pear', 'plum', 'fig'], 0),
      q('b', ['elephant', 'cat', 'dog'], 0),
      q('c', ['hi', 'hello', 'bye'], 0),
      q('bad', ['x'], 0),
      q('oob', ['x', 'y'], 5),
    ];
    expect(pickEasiestWord(bank)!.id, 'c');
    expect(pickEasiestWord(const []), isNull);
    expect(
      pickEasiestWord([
        q('bad', ['x'], 0),
      ]),
      isNull,
    );
  });

  test('一次答对即点亮，在预算内', () {
    final s = FirstOutpostSession(q('a', ['x', 'y', 'z'], 1));
    expect(s.submit(1, seconds: 20), isTrue);
    expect(s.lit, isTrue);
    expect(s.attempts, 1);
    expect(s.withinBudget, isTrue);
  });

  test('第 2 次答错后收窄为两项，第 3 次必能完成', () {
    final s = FirstOutpostSession(q('a', ['x', 'y', 'z', 'w'], 2));
    expect(s.submit(0), isFalse);
    expect(s.revealIndex, 2);
    expect(s.visibleOptions, [0, 1, 2, 3]);
    expect(s.submit(3), isFalse);
    expect(s.visibleOptions, [0, 2]);
    expect(s.submit(1), isFalse); // 已被隐藏，不计次数
    expect(s.attempts, 2);
    expect(s.submit(2), isTrue);
    expect(s.attempts, firstOutpostMaxAttempts);
    expect(s.lit, isTrue);
  });

  test('超过 5 分钟不算预算内；点亮后不再计次', () {
    final s = FirstOutpostSession(q('a', ['x', 'y'], 0));
    s.submit(0, seconds: firstOutpostBudgetSeconds + 1);
    expect(s.withinBudget, isFalse);
    expect(s.submit(1), isFalse);
    expect(s.attempts, 1);
  });

  test('越界选项不计次，不合格题目拒绝建会话', () {
    final s = FirstOutpostSession(q('a', ['x', 'y'], 0));
    expect(s.submit(9), isFalse);
    expect(s.attempts, 0);
    expect(() => FirstOutpostSession(q('b', ['x'], 0)), throwsArgumentError);
  });
}
