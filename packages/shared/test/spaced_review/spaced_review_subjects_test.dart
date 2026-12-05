// S-40-c 共通侧：四科（物理、化学、数学、语文）按文档调用调度的联调测试。
import 'dart:convert';

import 'package:shared/spaced_review/spaced_review.dart';
import 'package:test/test.dart';

/// 模拟学科自己的存储：每科一份，互不共享。
class _SubjectStore {
  final Map<String, ReviewSchedule> records = {};
  String dump() => jsonEncode([for (final r in records.values) r.toJson()]);
  void load(String s) {
    records.clear();
    for (final j in (jsonDecode(s) as List).cast<Map<String, dynamic>>()) {
      final r = ReviewSchedule.fromJson(j);
      records[r.knowledgePointId] = r;
    }
  }
}

void main() {
  final scheduler = DefaultSpacedReviewScheduler();
  final day0 = DateTime(2026, 12, 11);

  for (final subject in ['physics', 'chemistry', 'math', 'chinese']) {
    test('$subject: register, review, persist, plan', () {
      final store = _SubjectStore();
      final k1 = '$subject.kp1';
      final k2 = '$subject.kp2';
      store.records[k1] = scheduler.register(knowledgePointId: k1, masteredOn: day0);
      store.records[k2] = scheduler.register(knowledgePointId: k2, masteredOn: day0);

      final day1 = DateTime(2026, 12, 12);
      var plan = scheduler.planDaily(schedules: store.records.values.toList(), today: day1);
      expect(plan.knowledgePointIds, [k1, k2]);

      // kp1 通过（4/5），kp2 未通过（2/5）。
      store.records[k1] = scheduler.recordReview(
          schedule: store.records[k1]!, correct: 4, total: 5, today: day1);
      store.records[k2] = scheduler.recordReview(
          schedule: store.records[k2]!, correct: 2, total: 5, today: day1);

      // 落盘再读回，调度结果不变。
      final copy = _SubjectStore()..load(store.dump());
      expect(copy.records[k1]!.dueDay, DateTime(2026, 12, 15));
      expect(copy.records[k2]!.dueDay, DateTime(2026, 12, 13));
      expect(copy.records[k2]!.intervalIndex, 0);

      plan = scheduler.planDaily(
          schedules: copy.records.values.toList(), today: DateTime(2026, 12, 13));
      expect(plan.knowledgePointIds, [k2]);
      expect(plan.overflow, 0);
    });
  }

  test('ReviewQuestionProvider: 学科实现可被共通封装按约定调用', () {
    List<String> provider({
      required String knowledgePointId,
      required Set<String> wrongQuestionIds,
      required int count,
    }) {
      final all = ['$knowledgePointId.q1', '$knowledgePointId.q2', '$knowledgePointId.q3'];
      return [
        ...all.where(wrongQuestionIds.contains),
        ...all.where((q) => !wrongQuestionIds.contains(q)),
      ].take(count).toList();
    }

    final ReviewQuestionProvider p = provider;
    expect(p(knowledgePointId: 'ph.kp', wrongQuestionIds: {'ph.kp.q3'}, count: 2),
        ['ph.kp.q3', 'ph.kp.q1']);
  });

  test('每日上限在多知识点下顺延并保留强化优先', () {
    final many = [
      for (var i = 0; i < 20; i++)
        ReviewSchedule(knowledgePointId: 'kp$i', dueDay: day0, wrongCount: i == 19 ? 3 : 0),
    ];
    final plan = scheduler.planDaily(schedules: many, today: day0);
    expect(plan.knowledgePointIds.length, 15);
    expect(plan.knowledgePointIds.first, 'kp19');
    expect(plan.overflow, 5);
  });
}
