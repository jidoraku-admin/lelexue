import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/judge_listen_choose.dart'
    show JudgeVerdict;
import 'package:lelexue_english/domain/ruin_round.dart';
import 'package:lelexue_english/domain/spaced_review.dart';

Ruin _ruin(String kp, int n) => Ruin(
      schedule: ReviewSchedule(
          knowledgePointId: kp, dueDay: DateTime(2026, 12, 5)),
      questions: [
        for (var i = 0; i < n; i++)
          RuinQuestion(id: '$kp-$i', answerIndex: 0, optionCount: 3),
      ],
    );

void main() {
  final today = DateTime(2026, 12, 5);

  test('全对：遗迹修复，进入下一个间隔（第 3 天）', () {
    final r = RuinRound([_ruin('a', 5)]);
    for (var i = 0; i < 5; i++) {
      expect(r.submit(0), JudgeVerdict.correct);
    }
    expect(r.finished, isTrue);
    final res = r.results(today).single;
    expect(res.repaired, isTrue);
    expect(res.next.dueDay, DateTime(2026, 12, 8));
  });

  test('正确率 < 80%：未修复，重置为第 1 天，记录错题', () {
    final r = RuinRound([_ruin('a', 5)]);
    r.submit(0);
    r.submit(0);
    r.submit(0);
    r.submit(1);
    r.submit(2);
    final res = r.results(today).single;
    expect(res.repaired, isFalse);
    expect(res.next.dueDay, DateTime(2026, 12, 6));
    expect(res.wrongQuestionIds, ['a-3', 'a-4']);
  });

  test('未选/越界不推进也不算错', () {
    final r = RuinRound([_ruin('a', 1)]);
    expect(r.submit(null), JudgeVerdict.invalid);
    expect(r.submit(9), JudgeVerdict.invalid);
    expect(r.finished, isFalse);
    expect(r.submit(0), JudgeVerdict.correct);
  });

  test('每日上限：放不下的遗迹整处顺延，其后也顺延', () {
    final r = RuinRound([_ruin('a', 10), _ruin('b', 8), _ruin('c', 2)]);
    expect(r.ruins.map((x) => x.knowledgePointId), ['a']);
    expect(r.overflow, 2);
    expect(r.totalQuestions, 10);
  });

  test('空题遗迹被忽略；未结束时无结果', () {
    final r = RuinRound([_ruin('a', 0), _ruin('b', 2)]);
    expect(r.ruins.length, 1);
    expect(r.results(today), isEmpty);
    expect(RuinRound([]).finished, isTrue);
  });
}
