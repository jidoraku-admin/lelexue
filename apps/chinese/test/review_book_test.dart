import 'package:lelexue_chinese/domain/review_book.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final d0 = DateTime(2026, 12, 14);

  test('2★ 登记后次日到期，重复登记不重置', () {
    final b = ChineseReviewBook();
    b.registerMastered('k101', d0);
    expect(b.planToday(d0).knowledgePointIds, isEmpty);
    expect(b.planToday(DateTime(2026, 12, 15)).knowledgePointIds, ['k101']);
    final again = b.registerMastered('k101', DateTime(2026, 12, 20));
    expect(again.dueDay, DateTime(2026, 12, 15));
  });

  test('复习通过后间隔拉长，存档往返一致', () {
    final b = ChineseReviewBook()..registerMastered('k101', d0);
    final s = b.recordReview(
      knowledgePointId: 'k101',
      correct: 5,
      total: 5,
      today: DateTime(2026, 12, 15),
    );
    expect(s.intervalIndex, 1);
    final b2 = ChineseReviewBook.fromJson(b.toJson());
    expect(b2.scheduleOf('k101')!.dueDay, s.dueDay);
  });

  test('未登记知识点复习抛 StateError', () {
    expect(
      () => ChineseReviewBook().recordReview(
        knowledgePointId: 'k1',
        correct: 1,
        total: 1,
        today: d0,
      ),
      throwsStateError,
    );
  });
}
