/// 间隔复习调度（S-40-b）。依据 docs/architecture/shared/spaced-review.md。
///
/// 纯逻辑：不读系统时钟、不读写存储、不读题库；日期只看日历日。
/// 数值与 JSON 格式沿用英语 apps/english/lib/domain/spaced_review.dart。
/// 只决定「何时复习哪些知识点」，不给星级（星级只来自 MasteryChanged）。
library spaced_review;

DateTime _dayOf(DateTime t) => DateTime(t.year, t.month, t.day);

String _dayString(DateTime t) {
  final d = _dayOf(t);
  String two(int n) => n.toString().padLeft(2, '0');
  return '${d.year.toString().padLeft(4, '0')}-${two(d.month)}-${two(d.day)}';
}

/// 用日历日加天数（DateTime 构造器处理进位），避免夏令时 Duration 偏差。
DateTime _addDays(DateTime t, int days) => DateTime(t.year, t.month, t.day + days);

/// 间隔参数。各科只用默认值（文档第 2 节）。
class SpacedReviewParams {
  SpacedReviewParams({
    this.intervalDays = const [1, 3, 7, 15],
    this.passRate = 0.8,
    this.strengthenThreshold = 3,
    this.dailyCap = 15,
  }) {
    if (intervalDays.isEmpty) {
      throw ArgumentError.value(intervalDays, 'intervalDays', 'must not be empty');
    }
    for (var i = 0; i < intervalDays.length; i++) {
      if (intervalDays[i] <= 0 || (i > 0 && intervalDays[i] <= intervalDays[i - 1])) {
        throw ArgumentError.value(
            intervalDays, 'intervalDays', 'must be positive and strictly increasing');
      }
    }
    if (!(passRate > 0 && passRate <= 1)) {
      throw ArgumentError.value(passRate, 'passRate', 'must be in (0, 1]');
    }
    if (strengthenThreshold <= 0) {
      throw ArgumentError.value(strengthenThreshold, 'strengthenThreshold', 'must be positive');
    }
    if (dailyCap <= 0) {
      throw ArgumentError.value(dailyCap, 'dailyCap', 'must be positive');
    }
  }

  final List<int> intervalDays;
  final double passRate;
  final int strengthenThreshold;
  final int dailyCap;
}

/// 调度记录。JSON 键与英语现有序列化一致。
class ReviewSchedule {
  const ReviewSchedule({
    required this.knowledgePointId,
    required this.dueDay,
    this.intervalIndex = 0,
    this.wrongCount = 0,
  });

  factory ReviewSchedule.fromJson(Map<String, dynamic> json) => ReviewSchedule(
        knowledgePointId: json['knowledgePointId'] as String,
        dueDay: _dayOf(DateTime.parse(json['dueDay'] as String)),
        intervalIndex: json['intervalIndex'] as int? ?? 0,
        wrongCount: json['wrongCount'] as int? ?? 0,
      );

  final String knowledgePointId;

  /// 应复习的日历日（只含年月日）。
  final DateTime dueDay;
  final int intervalIndex;
  final int wrongCount;

  Map<String, dynamic> toJson() => {
        'knowledgePointId': knowledgePointId,
        'dueDay': _dayString(dueDay),
        'intervalIndex': intervalIndex,
        'wrongCount': wrongCount,
      };
}

/// 某一天的复习任务。
class DailyReviewPlan {
  const DailyReviewPlan({required this.knowledgePointIds, required this.overflow});

  /// 今天要复习的知识点。
  final List<String> knowledgePointIds;

  /// 因上限顺延的数量。
  final int overflow;
}

/// 复习题接口：各科实现，共通封装只调用。返回题目编号列表。
typedef ReviewQuestionProvider = List<String> Function({
  required String knowledgePointId,
  required Set<String> wrongQuestionIds,
  required int count,
});

abstract interface class SpacedReviewScheduler {
  SpacedReviewParams get params;

  /// 知识点首次达到 2★ 后登记；已有记录则返回原记录，不重置。
  ReviewSchedule register({
    required String knowledgePointId,
    required DateTime masteredOn,
    ReviewSchedule? existing,
  });

  /// 完成一次复习后更新。total ≤ 0 或 correct 不在 [0, total] 抛 ArgumentError。
  ReviewSchedule recordReview({
    required ReviewSchedule schedule,
    required int correct,
    required int total,
    required DateTime today,
  });

  /// 今日复习任务：强化队列优先，其次到期日更早的在前，同级保持输入顺序。
  DailyReviewPlan planDaily({
    required List<ReviewSchedule> schedules,
    required DateTime today,
  });
}

class DefaultSpacedReviewScheduler implements SpacedReviewScheduler {
  DefaultSpacedReviewScheduler({SpacedReviewParams? params})
      : params = params ?? SpacedReviewParams();

  @override
  final SpacedReviewParams params;

  bool _strengthen(ReviewSchedule s) => s.wrongCount >= params.strengthenThreshold;

  bool _isDue(ReviewSchedule s, DateTime today) =>
      !_dayOf(today).isBefore(_dayOf(s.dueDay));

  @override
  ReviewSchedule register({
    required String knowledgePointId,
    required DateTime masteredOn,
    ReviewSchedule? existing,
  }) {
    if (existing != null) return existing;
    return ReviewSchedule(
      knowledgePointId: knowledgePointId,
      dueDay: _addDays(masteredOn, params.intervalDays.first),
    );
  }

  @override
  ReviewSchedule recordReview({
    required ReviewSchedule schedule,
    required int correct,
    required int total,
    required DateTime today,
  }) {
    if (total <= 0) {
      throw ArgumentError.value(total, 'total', '复习题数必须大于 0');
    }
    if (correct < 0 || correct > total) {
      throw ArgumentError.value(correct, 'correct', '得分必须在 0 与题数之间');
    }
    final passed = correct / total >= params.passRate;
    final last = params.intervalDays.length - 1;
    final next = passed ? (schedule.intervalIndex + 1).clamp(0, last) : 0;
    return ReviewSchedule(
      knowledgePointId: schedule.knowledgePointId,
      intervalIndex: next,
      wrongCount: schedule.wrongCount + (total - correct),
      dueDay: _addDays(today, params.intervalDays[next]),
    );
  }

  @override
  DailyReviewPlan planDaily({
    required List<ReviewSchedule> schedules,
    required DateTime today,
  }) {
    final due = [
      for (var i = 0; i < schedules.length; i++)
        if (_isDue(schedules[i], today)) (i, schedules[i]),
    ];
    // List.sort 不稳定，用下标保证同级同到期日保持输入顺序。
    due.sort((a, b) {
      final pa = _strengthen(a.$2) ? 0 : 1;
      final pb = _strengthen(b.$2) ? 0 : 1;
      if (pa != pb) return pa.compareTo(pb);
      final byDay = _dayOf(a.$2.dueDay).compareTo(_dayOf(b.$2.dueDay));
      if (byDay != 0) return byDay;
      return a.$1.compareTo(b.$1);
    });
    final ids = [for (final e in due) e.$2.knowledgePointId];
    final taken = ids.take(params.dailyCap).toList();
    return DailyReviewPlan(knowledgePointIds: taken, overflow: ids.length - taken.length);
  }
}
