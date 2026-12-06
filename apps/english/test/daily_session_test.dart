import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/daily_plan.dart';
import 'package:lelexue_english/domain/daily_session.dart';

void main() {
  const learn = DailyTask(id: 'k1', kind: DailyTaskKind.learn);
  const practice = DailyTask(id: 'p1', kind: DailyTaskKind.practice);
  const review = DailyTask(id: 'r1', kind: DailyTaskKind.review);

  test('完整编排：集结、故事、新学练习、复习、完成', () {
    final plan = planSession(
      tasks: [learn, practice, review],
      storyAvailable: true,
    );
    expect(plan.phases, [
      SessionPhase.gather,
      SessionPhase.story,
      SessionPhase.learn,
      SessionPhase.review,
      SessionPhase.complete,
    ]);
  });

  test('没有内容的段被略去', () {
    final plan = planSession(tasks: [review], storyAvailable: false);
    expect(plan.phases, [
      SessionPhase.gather,
      SessionPhase.review,
      SessionPhase.complete,
    ]);
    final empty = planSession(tasks: [], storyAvailable: false);
    expect(empty.phases, [SessionPhase.gather, SessionPhase.complete]);
  });

  test('练习任务归入新学练习段', () {
    final plan = planSession(tasks: [practice], storyAvailable: false);
    expect(plan.hasLearn, isTrue);
    expect(plan.hasReview, isFalse);
  });

  test('故事结束前新学不开放，结束后可进入', () {
    final s = DailySession(planSession(tasks: [learn], storyAvailable: true));
    expect(s.current, SessionPhase.gather);
    expect(s.advance(), isTrue);
    expect(s.current, SessionPhase.story);
    expect(s.isUnlocked(SessionPhase.learn), isFalse);
    expect(s.advance(), isFalse);
    expect(s.current, SessionPhase.story);
    s.finishStory();
    expect(s.isUnlocked(SessionPhase.learn), isTrue);
    expect(s.advance(), isTrue);
    expect(s.current, SessionPhase.learn);
  });

  test('跳过故事等价于看完，且不计分', () {
    final s = DailySession(planSession(tasks: [learn], storyAvailable: true))
      ..advance();
    expect(s.skipStory(), isTrue);
    expect(s.current, SessionPhase.learn);
    expect(s.storyDone, isTrue);
    expect(s.canReplayStory, isTrue);
    expect(s.storyScore, 0);
  });

  test('无故事时新学直接开放，走到完成后不再前进', () {
    final s = DailySession(
      planSession(tasks: [learn, review], storyAvailable: false),
    );
    expect(s.storyDone, isTrue);
    expect(s.canReplayStory, isFalse);
    while (s.advance()) {
      // 一路前进到完成
    }
    expect(s.isComplete, isTrue);
    expect(s.advance(), isFalse);
    expect(s.contentPhaseCount, 2);
  });
}
