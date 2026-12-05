import 'package:shared/spaced_review/spaced_review.dart';
import 'package:test/test.dart';

void main() {
  final s = DefaultSpacedReviewScheduler();
  final d = DateTime(2026, 12, 5);

  group('SpacedReviewParams', () {
    test('defaults match english', () {
      final p = SpacedReviewParams();
      expect(p.intervalDays, [1, 3, 7, 15]);
      expect(p.passRate, 0.8);
      expect(p.strengthenThreshold, 3);
      expect(p.dailyCap, 15);
    });
    test('rejects invalid values', () {
      expect(() => SpacedReviewParams(intervalDays: []), throwsArgumentError);
      expect(() => SpacedReviewParams(intervalDays: [1, 1]), throwsArgumentError);
      expect(() => SpacedReviewParams(intervalDays: [0, 2]), throwsArgumentError);
      expect(() => SpacedReviewParams(passRate: 0), throwsArgumentError);
      expect(() => SpacedReviewParams(passRate: 1.1), throwsArgumentError);
      expect(() => SpacedReviewParams(strengthenThreshold: 0), throwsArgumentError);
      expect(() => SpacedReviewParams(dailyCap: 0), throwsArgumentError);
      expect(SpacedReviewParams(passRate: 1).passRate, 1);
    });
  });

  group('register', () {
    test('first review one day after mastery, ignoring time of day', () {
      final r = s.register(
          knowledgePointId: 'kp', masteredOn: DateTime(2026, 12, 5, 23, 59));
      expect(r.dueDay, DateTime(2026, 12, 6));
      expect(r.intervalIndex, 0);
      expect(r.wrongCount, 0);
    });
    test('keeps existing record', () {
      final old = ReviewSchedule(
          knowledgePointId: 'kp', dueDay: DateTime(2026, 1, 1), intervalIndex: 2);
      expect(
          s.register(knowledgePointId: 'kp', masteredOn: d, existing: old), same(old));
    });
  });

  group('recordReview', () {
    final base = ReviewSchedule(knowledgePointId: 'kp', dueDay: d);
    test('pass advances interval', () {
      final r = s.recordReview(schedule: base, correct: 4, total: 5, today: d);
      expect(r.intervalIndex, 1);
      expect(r.dueDay, DateTime(2026, 12, 8));
      expect(r.wrongCount, 1);
    });
    test('fail resets to first interval', () {
      final adv =
          ReviewSchedule(knowledgePointId: 'kp', dueDay: d, intervalIndex: 2);
      final r = s.recordReview(schedule: adv, correct: 3, total: 5, today: d);
      expect(r.intervalIndex, 0);
      expect(r.dueDay, DateTime(2026, 12, 6));
      expect(r.wrongCount, 2);
    });
    test('stays at last interval', () {
      final last =
          ReviewSchedule(knowledgePointId: 'kp', dueDay: d, intervalIndex: 3);
      final r = s.recordReview(schedule: last, correct: 5, total: 5, today: d);
      expect(r.intervalIndex, 3);
      expect(r.dueDay, DateTime(2026, 12, 20));
    });
    test('crosses month and year boundary', () {
      final r = s.recordReview(
          schedule: base, correct: 5, total: 5, today: DateTime(2026, 12, 31));
      expect(r.dueDay, DateTime(2027, 1, 3));
    });
    test('rejects bad scores', () {
      expect(() => s.recordReview(schedule: base, correct: 0, total: 0, today: d),
          throwsArgumentError);
      expect(() => s.recordReview(schedule: base, correct: 6, total: 5, today: d),
          throwsArgumentError);
      expect(() => s.recordReview(schedule: base, correct: -1, total: 5, today: d),
          throwsArgumentError);
    });
  });

  group('planDaily', () {
    test('only due, strengthen first, then earlier due, stable', () {
      final plan = s.planDaily(today: d, schedules: [
        ReviewSchedule(knowledgePointId: 'late', dueDay: DateTime(2026, 12, 5)),
        ReviewSchedule(knowledgePointId: 'future', dueDay: DateTime(2026, 12, 6)),
        ReviewSchedule(knowledgePointId: 'early', dueDay: DateTime(2026, 12, 1)),
        ReviewSchedule(
            knowledgePointId: 'weak', dueDay: DateTime(2026, 12, 5), wrongCount: 3),
        ReviewSchedule(knowledgePointId: 'late2', dueDay: DateTime(2026, 12, 5)),
      ]);
      expect(plan.knowledgePointIds, ['weak', 'early', 'late', 'late2']);
      expect(plan.overflow, 0);
    });
    test('caps and reports overflow', () {
      final many = [
        for (var i = 0; i < 20; i++)
          ReviewSchedule(knowledgePointId: 'k$i', dueDay: DateTime(2026, 12, 1)),
      ];
      final plan = s.planDaily(schedules: many, today: d);
      expect(plan.knowledgePointIds.length, 15);
      expect(plan.overflow, 5);
      expect(plan.knowledgePointIds.first, 'k0');
    });
    test('same result regardless of time of day', () {
      final sch = [
        ReviewSchedule(knowledgePointId: 'a', dueDay: DateTime(2026, 12, 5))
      ];
      expect(
          s.planDaily(schedules: sch, today: DateTime(2026, 12, 5, 0, 1))
              .knowledgePointIds,
          ['a']);
      expect(
          s.planDaily(schedules: sch, today: DateTime(2026, 12, 5, 23, 59))
              .knowledgePointIds,
          ['a']);
    });
  });

  group('json', () {
    test('round-trips and defaults missing fields', () {
      final r = ReviewSchedule(
          knowledgePointId: 'kp',
          dueDay: DateTime(2026, 12, 6, 9),
          intervalIndex: 2,
          wrongCount: 4);
      expect(r.toJson(), {
        'knowledgePointId': 'kp',
        'dueDay': '2026-12-06',
        'intervalIndex': 2,
        'wrongCount': 4,
      });
      expect(ReviewSchedule.fromJson(r.toJson()).dueDay, DateTime(2026, 12, 6));
      final minimal =
          ReviewSchedule.fromJson({'knowledgePointId': 'kp', 'dueDay': '2026-12-06'});
      expect(minimal.intervalIndex, 0);
      expect(minimal.wrongCount, 0);
    });
  });
}
