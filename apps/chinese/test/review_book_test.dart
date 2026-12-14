import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/chinese_growth.dart';
import 'package:lelexue_chinese/domain/mastery.dart';
import 'package:lelexue_chinese/domain/review_book.dart';
import 'package:shared/core/user_id.dart';
import 'package:shared/progress/progress_store.dart';

/// CH-60-d：3★ 间隔复习接共通调度（S-40-b）。
void main() {
  Map<String, dynamic> load(String n) =>
      jsonDecode(File('mastery-rules/$n').readAsStringSync())
          as Map<String, dynamic>;
  final m = ChineseMastery.fromJson(
    load('chinese.json'),
    load('chinese-xp.json'),
  );
  const kp = 'chinese.g3.v1.u01.k001';
  final d0 = DateTime(2026, 12, 14);
  final d1 = DateTime(2026, 12, 15);

  test('登记后次日到期；当天不计复习', () {
    final b = ChineseReviewBook()..registerMastered(kp, d0);
    expect(b.scheduleOf(kp)!.dueDay, d1);
    expect(b.recordAnswer(kp, true, d0), isNull);
    expect(b.planToday(d0).knowledgePointIds, isEmpty);
  });

  test('到期后答满一批结算一次；通过则进下一档', () {
    final b = ChineseReviewBook()..registerMastered(kp, d0);
    expect(b.recordAnswer(kp, true, d1), isNull);
    expect(b.recordAnswer(kp, true, d1), isNull);
    final r = b.recordAnswer(kp, true, d1)!;
    expect(r.correct, 3);
    expect(r.total, reviewBatch);
    expect(b.passed(r.correct, r.total), isTrue);
    expect(b.scheduleOf(kp)!.intervalIndex, 1);
    expect(b.scheduleOf(kp)!.dueDay, DateTime(2026, 12, 18));
  });

  test('答错未通过回到第 1 档', () {
    final b = ChineseReviewBook()..registerMastered(kp, d0);
    b.recordAnswer(kp, false, d1);
    b.recordAnswer(kp, false, d1);
    final r = b.recordAnswer(kp, true, d1)!;
    expect(b.passed(r.correct, r.total), isFalse);
    expect(b.scheduleOf(kp)!.intervalIndex, 0);
    expect(b.scheduleOf(kp)!.wrongCount, 2);
  });

  test('间隔 7 天的两次复习通过后判 3★，复习时间随成长记录持久化', () {
    final g = ChineseGrowth(states: {kp: const KnowledgeState(stars: 2)});
    final u1 = g.recordReview(
      m,
      kp,
      passed: true,
      at: DateTime.utc(2026, 12, 15),
    );
    expect(u1.newStars, isEmpty);
    final u2 = g.recordReview(
      m,
      kp,
      passed: true,
      at: DateTime.utc(2026, 12, 23),
    );
    expect(u2.newStars, [3]);
    final back = ChineseGrowth.tryParse(g.toJson())!;
    expect(back.states[kp]!.reviewPassTimes.length, 2);
    expect(back.states[kp]!.stars, 3);
  });

  test('调度簿持久化往返；损坏时解析为 null', () async {
    final repo = ChineseReviewBookRepository(
      InMemoryProgressStorage(),
      userId: UserId('u1'),
    );
    await repo.save(ChineseReviewBook()..registerMastered(kp, d0));
    expect((await repo.load()).scheduleOf(kp)!.dueDay, d1);
    expect(ChineseReviewBook.tryParse('not json'), isNull);
  });

  test('2★ 登记后次日到期，重复登记不重置', () {
    final b = ChineseReviewBook();
    b.registerMastered('k101', d0);
    expect(b.planToday(d0).knowledgePointIds, isEmpty);
    expect(b.planToday(d1).knowledgePointIds, ['k101']);
    final again = b.registerMastered('k101', DateTime(2026, 12, 20));
    expect(again.dueDay, d1);
  });

  test('recordReview 通过后间隔拉长，存档往返一致', () {
    final b = ChineseReviewBook()..registerMastered('k101', d0);
    final s = b.recordReview(
      knowledgePointId: 'k101',
      correct: 5,
      total: 5,
      today: d1,
    );
    expect(s.intervalIndex, 1);
    final b2 = ChineseReviewBook.fromJson(b.toJson());
    expect(b2.scheduleOf('k101')!.dueDay, s.dueDay);
  });

  test('未登记知识点 recordReview 抛 StateError', () {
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
