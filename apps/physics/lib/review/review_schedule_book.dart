// 物理复习调度接入（PH-113-a，物理-27）。
//
// 依据：docs/architecture/shared/spaced-review.md、决定 0031 第 2 条
// （判定在数据平台，调度在学科内）。间隔数值全部沿用共通默认值，物理不另立。
// 只管「何时复习哪些知识点」，不给星级；复习题选取与界面属 PH-113-b。

import 'dart:convert';

import 'package:shared/spaced_review/spaced_review.dart';

/// 一名学生在物理学科内的复习调度簿。纯逻辑，不读系统时钟、不读写存储。
class PhysicsReviewBook {
  PhysicsReviewBook({
    SpacedReviewScheduler? scheduler,
    Iterable<ReviewSchedule> schedules = const [],
  }) : _scheduler = scheduler ?? DefaultSpacedReviewScheduler(),
       _schedules = {for (final s in schedules) s.knowledgePointId: s};

  factory PhysicsReviewBook.fromJson(
    String source, {
    SpacedReviewScheduler? scheduler,
  }) {
    final list = jsonDecode(source) as List<dynamic>;
    return PhysicsReviewBook(
      scheduler: scheduler,
      schedules: [
        for (final e in list)
          ReviewSchedule.fromJson(e as Map<String, dynamic>),
      ],
    );
  }

  final SpacedReviewScheduler _scheduler;
  final Map<String, ReviewSchedule> _schedules;

  List<ReviewSchedule> get schedules => List.unmodifiable(_schedules.values);

  ReviewSchedule? scheduleOf(String knowledgePointId) =>
      _schedules[knowledgePointId];

  /// 知识点首次达到 2★ 时登记；已登记则不重置。
  ReviewSchedule registerMastered(
    String knowledgePointId,
    DateTime masteredOn,
  ) {
    final s = _scheduler.register(
      knowledgePointId: knowledgePointId,
      masteredOn: masteredOn,
      existing: _schedules[knowledgePointId],
    );
    _schedules[knowledgePointId] = s;
    return s;
  }

  /// 完成一次复习后更新。知识点未登记时抛 StateError。
  ReviewSchedule recordReview({
    required String knowledgePointId,
    required int correct,
    required int total,
    required DateTime today,
  }) {
    final current = _schedules[knowledgePointId];
    if (current == null) {
      throw StateError('知识点未登记复习：$knowledgePointId');
    }
    final s = _scheduler.recordReview(
      schedule: current,
      correct: correct,
      total: total,
      today: today,
    );
    _schedules[knowledgePointId] = s;
    return s;
  }

  /// 今日复习任务（强化队列优先，其次到期早的在前，不超过每日上限）。
  DailyReviewPlan planToday(DateTime today) =>
      _scheduler.planDaily(schedules: _schedules.values.toList(), today: today);

  String toJson() =>
      jsonEncode([for (final s in _schedules.values) s.toJson()]);
}
