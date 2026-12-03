import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/level_run.dart';
import 'package:lelexue_english/domain/progress.dart';
import 'package:lelexue_english/domain/spaced_review.dart';
import 'package:lelexue_english/domain/unit.dart';

const _kp = 'english.g3.v1.u01.k001';
final _today = DateTime(2026, 12, 3, 9);

Question _q(String id, {String? kp = _kp}) => Question(
  id: id,
  prompt: 'p',
  options: const ['a', 'b'],
  answer: 0,
  explanation: 'e',
  knowledgePointId: kp,
);

FirstAnswer _ans(String id, bool correct, {String? kp = _kp}) => FirstAnswer(
  question: _q(id, kp: kp),
  correct: correct,
  stage: Stage.review,
);

QuestionAttempt _use(bool correct, int i) => QuestionAttempt(
  questionId: 'u$i',
  knowledgePointId: _kp,
  levelId: 'use-1',
  correct: correct,
  answeredAt: _today,
  itemType: Stage.use.name,
);

void main() {
  test('ReviewSchedule 的 JSON 往返保留到期日（按日历日）与间隔', () {
    final s = ReviewSchedule(
      knowledgePointId: _kp,
      dueDay: DateTime(2026, 12, 4),
      intervalIndex: 2,
      wrongCount: 1,
    );
    final back = ReviewSchedule.fromJson(s.toJson());
    expect(back.knowledgePointId, _kp);
    expect(back.dueDay, DateTime(2026, 12, 4));
    expect(back.intervalIndex, 2);
    expect(back.wrongCount, 1);
    expect(s.toJson()['dueDay'], '2026-12-04');
  });

  test('旧版进度（没有 reviews 字段）读取为空排程', () {
    final p = Progress.fromJson({
      'stars': {'u1': 2},
    });
    expect(p.reviews, isEmpty);
    expect(p.isPassed('u1'), isTrue);
  });

  test('首次达到 2★ 时登记排程，第 1 天到期，并随进度保存', () {
    final p = Progress(attempts: [for (var i = 0; i < 5; i++) _use(true, i)]);
    p.applyMastery(_today);
    expect(p.reviews, hasLength(1));
    expect(p.reviews.single.knowledgePointId, _kp);
    expect(p.reviews.single.dueDay, DateTime(2026, 12, 4));

    // 再次结算不重复登记。
    p.applyMastery(_today.add(const Duration(days: 1)));
    expect(p.reviews, hasLength(1));

    final back = Progress.fromJson(p.toJson());
    expect(back.reviews.single.dueDay, DateTime(2026, 12, 4));
  });

  test('复习关 ≥ 80% 进入下一间隔（第 3 天），低于 80% 重置为第 1 天', () {
    final pass = Progress(
      reviews: [ReviewSchedule(knowledgePointId: _kp, dueDay: _today)],
    );
    pass.applyReviewRun([
      for (var i = 0; i < 4; i++) _ans('a$i', true),
      _ans('a4', false),
    ], _today);
    expect(pass.reviews.single.intervalIndex, 1);
    expect(pass.reviews.single.dueDay, DateTime(2026, 12, 6));
    expect(pass.reviews.single.wrongCount, 1);

    final fail = Progress(
      reviews: [
        ReviewSchedule(knowledgePointId: _kp, dueDay: _today, intervalIndex: 2),
      ],
    );
    fail.applyReviewRun([
      _ans('b0', true),
      _ans('b1', false),
      _ans('b2', false),
    ], _today);
    expect(fail.reviews.single.intervalIndex, 0);
    expect(fail.reviews.single.dueDay, DateTime(2026, 12, 4));
  });

  test('复习关不改变没有排程的知识点，也不为其登记', () {
    final p = Progress();
    p.applyReviewRun([_ans('c0', true)], _today);
    expect(p.reviews, isEmpty);
  });

  test('到期的排程进入今日复习计划', () {
    final p = Progress(
      reviews: [
        ReviewSchedule(knowledgePointId: _kp, dueDay: DateTime(2026, 12, 3)),
      ],
    );
    final plan = planDailyReview(schedules: p.reviews, today: _today);
    expect(plan.knowledgePointIds, [_kp]);
  });
}
