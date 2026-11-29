import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/spaced_review.dart';

DateTime d(int day) => DateTime(2026, 12, day);

void main() {
  group('调度间隔（第 1、3、7、15 天）', () {
    test('首次 2★ 后第 1 天复习', () {
      final s = ReviewSchedule.afterFirstTwoStar(
        knowledgePointId: 'kp',
        masteredOn: d(1),
      );
      expect(s.dueDay, d(2));
      expect(s.isDue(d(1)), isFalse);
      expect(s.isDue(d(2)), isTrue);
    });

    test('连续通过依次进入 3、7、15 天，之后保持 15 天', () {
      var s = ReviewSchedule.afterFirstTwoStar(
        knowledgePointId: 'kp',
        masteredOn: d(1),
      );
      s = s.review(correct: 5, total: 5, today: d(2));
      expect(s.dueDay, d(5)); // 2 + 3
      s = s.review(correct: 5, total: 5, today: d(5));
      expect(s.dueDay, d(12)); // 5 + 7
      s = s.review(correct: 5, total: 5, today: d(12));
      expect(s.dueDay, d(27)); // 12 + 15
      s = s.review(correct: 5, total: 5, today: d(27));
      expect(s.dueDay, d(42)); // 保持 15 天
    });

    test('复习错误重置为第 1 天', () {
      var s = ReviewSchedule.afterFirstTwoStar(
        knowledgePointId: 'kp',
        masteredOn: d(1),
      );
      s = s.review(correct: 5, total: 5, today: d(2)); // 进入 3 天
      s = s.review(correct: 2, total: 5, today: d(5)); // 40%，重置
      expect(s.intervalIndex, 0);
      expect(s.dueDay, d(6));
    });
  });

  group('通过门槛 80%', () {
    test('4/5 通过，3/4（75%）不通过', () {
      final base = ReviewSchedule.afterFirstTwoStar(
        knowledgePointId: 'kp',
        masteredOn: d(1),
      );
      expect(
        base.review(correct: 4, total: 5, today: d(2)).intervalIndex,
        1,
      );
      expect(
        base.review(correct: 3, total: 4, today: d(2)).intervalIndex,
        0,
      );
    });

    test('总题数为 0 或得分越界时抛出异常', () {
      final base = ReviewSchedule.afterFirstTwoStar(
        knowledgePointId: 'kp',
        masteredOn: d(1),
      );
      expect(
        () => base.review(correct: 0, total: 0, today: d(2)),
        throwsArgumentError,
      );
      expect(
        () => base.review(correct: 6, total: 5, today: d(2)),
        throwsArgumentError,
      );
    });
  });

  test('错误累计 3 次进入强化队列', () {
    var s = ReviewSchedule.afterFirstTwoStar(
      knowledgePointId: 'kp',
      masteredOn: d(1),
    );
    s = s.review(correct: 4, total: 5, today: d(2)); // 1 次错
    expect(s.strengthen, isFalse);
    s = s.review(correct: 3, total: 5, today: d(5)); // 累计 3 次错
    expect(s.wrongCount, 3);
    expect(s.strengthen, isTrue);
  });

  group('每日上限与排序', () {
    test('只取到期的知识点', () {
      final plan = planDailyReview(
        schedules: [
          ReviewSchedule(knowledgePointId: 'a', dueDay: d(3)),
          ReviewSchedule(knowledgePointId: 'b', dueDay: d(5)),
        ],
        today: d(4),
      );
      expect(plan.knowledgePointIds, ['a']);
      expect(plan.overflow, 0);
    });

    test('强化队列优先，其次按到期日先后', () {
      final plan = planDailyReview(
        schedules: [
          ReviewSchedule(knowledgePointId: 'late', dueDay: d(1)),
          ReviewSchedule(knowledgePointId: 'early', dueDay: d(1)),
          ReviewSchedule(
            knowledgePointId: 'strong',
            dueDay: d(4),
            wrongCount: 3,
          ),
        ],
        today: d(5),
      );
      expect(plan.knowledgePointIds, ['strong', 'late', 'early']);
    });

    test('超过上限的顺延，仍保持到期', () {
      final schedules = [
        for (var i = 0; i < 17; i++)
          ReviewSchedule(knowledgePointId: 'k$i', dueDay: d(1)),
      ];
      final today = planDailyReview(schedules: schedules, today: d(1));
      expect(today.knowledgePointIds.length, spacedReviewDailyCap);
      expect(today.overflow, 2);

      final tomorrow = planDailyReview(schedules: schedules, today: d(2));
      expect(tomorrow.overflow, 2);
    });
  });

  test('错题本：答错加入，回做正确后移出', () {
    var book = const WrongBook();
    book = book.recordAnswer(questionId: 'q1', correct: false);
    expect(book.contains('q1'), isTrue);
    book = book.recordAnswer(questionId: 'q1', correct: true);
    expect(book.contains('q1'), isFalse);
  });
}
