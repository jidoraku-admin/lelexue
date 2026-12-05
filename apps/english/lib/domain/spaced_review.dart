// 间隔复习（features §4）：知识点首次达到 2★ 后，在第 1、3、7、15 天安排复习。
//
// 纯逻辑，不读写存储；日期只看日历日（同一天内多次调用结果一致）。
// 调度数值为设计稿初始值，见 features §4；本文件只接收调用方的日期，不读系统时钟。

/// 复习间隔（天）。首次 2★ 后先等第 1 天，之后依次为 3、7、15 天；达到 15 天后保持 15 天。
const List<int> spacedReviewIntervalDays = [1, 3, 7, 15];

/// 复习正确率门槛（≥ 80% 进入下一个间隔）。
const double spacedReviewPassRate = 0.8;

/// 一个知识点累计答错达到此次数，进入强化队列（每天优先出现）。
const int spacedReviewStrengthenThreshold = 3;

/// 每日复习任务上限（题数，约 10 分钟）。超出的顺延到次日。
const int spacedReviewDailyCap = 15;

DateTime _dayOf(DateTime t) => DateTime(t.year, t.month, t.day);

/// 只保存日历日（yyyy-MM-dd），避免时区换算把到期日挪到前一天或后一天。
String _dayString(DateTime t) {
  final d = _dayOf(t);
  String two(int n) => n.toString().padLeft(2, '0');
  return '${d.year.toString().padLeft(4, '0')}-${two(d.month)}-${two(d.day)}';
}

class ReviewSchedule {
  const ReviewSchedule({
    required this.knowledgePointId,
    required this.dueDay,
    this.intervalIndex = 0,
    this.wrongCount = 0,
  });

  /// 首次达到 2★ 的那一天（调用方传入）之后，安排第一次复习。
  factory ReviewSchedule.afterFirstTwoStar({
    required String knowledgePointId,
    required DateTime masteredOn,
  }) => ReviewSchedule(
    knowledgePointId: knowledgePointId,
    dueDay: _dayOf(masteredOn)
        .add(Duration(days: spacedReviewIntervalDays.first)),
  );

  final String knowledgePointId;

  /// 应复习的日历日（只含年月日）。
  final DateTime dueDay;

  /// 当前所在的间隔序号，对应 [spacedReviewIntervalDays]。
  final int intervalIndex;

  /// 累计答错题数。
  final int wrongCount;

  /// 是否进入强化队列。
  bool get strengthen => wrongCount >= spacedReviewStrengthenThreshold;

  bool isDue(DateTime today) => !_dayOf(today).isBefore(_dayOf(dueDay));

  Map<String, dynamic> toJson() => {
    'knowledgePointId': knowledgePointId,
    'dueDay': _dayString(dueDay),
    'intervalIndex': intervalIndex,
    'wrongCount': wrongCount,
  };

  factory ReviewSchedule.fromJson(Map<String, dynamic> json) => ReviewSchedule(
    knowledgePointId: json['knowledgePointId'] as String,
    dueDay: DateTime.parse(json['dueDay'] as String),
    intervalIndex: json['intervalIndex'] as int? ?? 0,
    wrongCount: json['wrongCount'] as int? ?? 0,
  );

  /// 完成一次复习后的新调度。
  ///
  /// - 正确率 ≥ 80%：进入下一个间隔；已在最后一个间隔则保持。
  /// - 正确率 < 80%：重置为第 1 天。
  /// - 答错题数累计进入 [wrongCount]，用于强化队列判断。
  ReviewSchedule review({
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
    final passed = correct / total >= spacedReviewPassRate;
    final nextIndex = passed
        ? (intervalIndex + 1).clamp(0, spacedReviewIntervalDays.length - 1)
        : 0;
    return ReviewSchedule(
      knowledgePointId: knowledgePointId,
      intervalIndex: nextIndex,
      wrongCount: wrongCount + (total - correct),
      dueDay: _dayOf(today)
          .add(Duration(days: spacedReviewIntervalDays[nextIndex])),
    );
  }
}

/// 某一天的复习任务。
class DailyReviewPlan {
  const DailyReviewPlan({
    required this.knowledgePointIds,
    required this.overflow,
  });

  /// 今天要复习的知识点，强化队列优先，其余按到期日先后。
  final List<String> knowledgePointIds;

  /// 因上限顺延到明天的到期知识点数（仍保持到期，明天自动出现）。
  final int overflow;
}

/// 生成每日复习任务：只取已到期的知识点；强化队列优先，其次按到期日（更早的在前）；
/// 总量不超过 [cap]（按知识点计，每个知识点一组题）。
DailyReviewPlan planDailyReview({
  required List<ReviewSchedule> schedules,
  required DateTime today,
  int cap = spacedReviewDailyCap,
}) {
  final due = [
    for (final s in schedules)
      if (s.isDue(today)) s,
  ];
  // List.sort 不稳定，这里用下标保证同优先级、同到期日时保持原有顺序。
  final indexed = [for (var i = 0; i < due.length; i++) (i, due[i])];
  indexed.sort((a, b) {
    final sa = a.$2.strengthen ? 0 : 1;
    final sb = b.$2.strengthen ? 0 : 1;
    if (sa != sb) return sa.compareTo(sb);
    final byDay = a.$2.dueDay.compareTo(b.$2.dueDay);
    if (byDay != 0) return byDay;
    return a.$1.compareTo(b.$1);
  });
  final ordered = [for (final e in indexed) e.$2.knowledgePointId];
  final taken = ordered.take(cap).toList();
  return DailyReviewPlan(
    knowledgePointIds: taken,
    overflow: ordered.length - taken.length,
  );
}

/// 错题本：答错的题自动加入，回做正确后自动移出。
class WrongBook {
  const WrongBook([this.questionIds = const <String>{}]);

  final Set<String> questionIds;

  WrongBook recordAnswer({required String questionId, required bool correct}) {
    final next = {...questionIds};
    if (correct) {
      next.remove(questionId);
    } else {
      next.add(questionId);
    }
    return WrongBook(next);
  }

  bool contains(String questionId) => questionIds.contains(questionId);

  /// 持久化：保持加入顺序。
  Map<String, dynamic> toJson() => {'questionIds': questionIds.toList()};

  factory WrongBook.fromJson(Map<String, dynamic> json) => WrongBook({
        for (final e in (json['questionIds'] as List? ?? const [])) e as String,
      });
}
