import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/review_card.dart';
import 'package:lelexue_english/domain/spaced_review.dart';

ReviewSchedule _s(String id, DateTime due, {int wrong = 0}) =>
    ReviewSchedule(knowledgePointId: id, dueDay: due, wrongCount: wrong);

void main() {
  final today = DateTime(2026, 12, 5);
  final d = DateTime(2026, 12, 4);

  test('最多 3 个，其余计入顺延', () {
    final c = buildReviewCard(
      schedules: [
        for (final k in ['a', 'b', 'c', 'd', 'e']) _s(k, d),
      ],
      today: today,
      defaultQuestions: 2,
    );
    expect(c.knowledgePointIds, ['a', 'b', 'c']);
    expect(c.remaining, 2);
    expect(c.questionCount, 6);
  });

  test('强化队列优先，其次到期更早', () {
    final c = buildReviewCard(
      schedules: [
        _s('late', DateTime(2026, 12, 4)),
        _s('early', DateTime(2026, 12, 1)),
        _s('weak', DateTime(2026, 12, 4), wrong: 3),
      ],
      today: today,
    );
    expect(c.knowledgePointIds, ['weak', 'early', 'late']);
  });

  test('未到期不出现；无到期则为空卡', () {
    final c = buildReviewCard(
      schedules: [_s('a', DateTime(2026, 12, 6))],
      today: today,
    );
    expect(c.isEmpty, isTrue);
    expect(c.remaining, 0);
  });

  test('题量合计不超过 15：超出的整个顺延，后面更小的仍可入选', () {
    final c = buildReviewCard(
      schedules: [_s('a', d), _s('b', d), _s('c', d)],
      today: today,
      questionCounts: {'a': 10, 'b': 8, 'c': 5},
    );
    expect(c.knowledgePointIds, ['a', 'c']);
    expect(c.questionCount, 15);
    expect(c.remaining, 1);
  });
}
