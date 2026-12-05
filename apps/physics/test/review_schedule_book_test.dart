import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/review/review_schedule_book.dart';

void main() {
  final d0 = DateTime(2026, 12, 10);

  test('首次 2★ 登记：1 天后到期；再次登记不重置', () {
    final book = PhysicsReviewBook();
    final s = book.registerMastered('kp-a', d0);
    expect(s.dueDay, DateTime(2026, 12, 11));
    book.recordReview(
        knowledgePointId: 'kp-a', correct: 2, total: 2, today: DateTime(2026, 12, 11));
    final again = book.registerMastered('kp-a', DateTime(2026, 12, 20));
    expect(again.intervalIndex, 1);
  });

  test('今日任务只含到期知识点', () {
    final book = PhysicsReviewBook()
      ..registerMastered('kp-a', d0)
      ..registerMastered('kp-b', DateTime(2026, 12, 12));
    expect(book.planToday(DateTime(2026, 12, 11)).knowledgePointIds, ['kp-a']);
    expect(book.planToday(DateTime(2026, 12, 10)).knowledgePointIds, isEmpty);
  });

  test('复习通过进入下一档，未通过回到第 1 档并累计答错', () {
    final book = PhysicsReviewBook()..registerMastered('kp-a', d0);
    final pass = book.recordReview(
        knowledgePointId: 'kp-a', correct: 2, total: 2, today: DateTime(2026, 12, 11));
    expect(pass.dueDay, DateTime(2026, 12, 14));
    final fail = book.recordReview(
        knowledgePointId: 'kp-a', correct: 0, total: 2, today: DateTime(2026, 12, 14));
    expect(fail.intervalIndex, 0);
    expect(fail.wrongCount, 2);
    expect(fail.dueDay, DateTime(2026, 12, 15));
  });

  test('累计答错达 3 题进入强化队列，排在前面', () {
    final book = PhysicsReviewBook()
      ..registerMastered('kp-b', DateTime(2026, 12, 9))
      ..registerMastered('kp-a', d0);
    book.recordReview(
        knowledgePointId: 'kp-a', correct: 0, total: 3, today: DateTime(2026, 12, 11));
    final plan = book.planToday(DateTime(2026, 12, 12));
    expect(plan.knowledgePointIds, ['kp-a', 'kp-b']);
  });

  test('未登记知识点复习抛 StateError；题数非法抛 ArgumentError', () {
    final book = PhysicsReviewBook();
    expect(() => book.recordReview(knowledgePointId: 'x', correct: 1, total: 1, today: d0),
        throwsStateError);
    book.registerMastered('kp-a', d0);
    expect(() => book.recordReview(knowledgePointId: 'kp-a', correct: 3, total: 2, today: d0),
        throwsArgumentError);
  });

  test('JSON 往返保持一致', () {
    final book = PhysicsReviewBook()
      ..registerMastered('kp-a', d0)
      ..registerMastered('kp-b', d0);
    final back = PhysicsReviewBook.fromJson(book.toJson());
    expect(back.toJson(), book.toJson());
    expect(back.scheduleOf('kp-b')!.dueDay, DateTime(2026, 12, 11));
  });
}
