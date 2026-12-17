import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/review/review_loader.dart';
import 'support/knowledge_fixture.dart';
import 'package:lelexue_physics/review/review_page.dart';
import 'package:lelexue_physics/review/review_schedule_book.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_store.dart';

void main() {
  final today = DateTime(2026, 12, 14);
  final kp = kpNames('ch01').keys.first;
  final user = UserId('u1');

  test('未登记的知识点完成复习后从今天登记，并持久化', () async {
    final book = PhysicsReviewBook();
    applyReviewResults(book, [ReviewCardResult(kp, 2, 2)], today);
    expect(book.scheduleOf(kp)!.dueDay, DateTime(2026, 12, 15));
    final repo = ReviewBookRepository(InMemoryProgressStorage(), userId: user);
    await repo.save(book);
    expect((await repo.load()).scheduleOf(kp)!.dueDay, DateTime(2026, 12, 15));
  });

  test('已登记的知识点记一次复习：答错回到第 1 档', () {
    final book = PhysicsReviewBook()..registerMastered(kp, DateTime(2026, 12, 13));
    applyReviewResults(book, [ReviewCardResult(kp, 0, 2)], today);
    expect(book.scheduleOf(kp)!.wrongCount, 2);
    expect(book.scheduleOf(kp)!.intervalIndex, 0);
  });

  test('存储损坏时退回空簿', () async {
    final storage = InMemoryProgressStorage();
    await storage.write(
        ProgressKey(subject: SubjectCode.physics, userId: user, scope: 'review-book'),
        'not json');
    expect((await ReviewBookRepository(storage, userId: user).load()).schedules, isEmpty);
  });
}
