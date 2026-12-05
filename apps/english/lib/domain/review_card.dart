/// 复习卡（WBS 11.2，英语-53）：当天结束时提醒最需要复习的至多 3 个知识点（词）。
///
/// 依据 docs/product/english-v0.16-revision.md §2.1 第 5 条与 features §4：
/// 候选来自当日到期的复习任务（见 [planDailyReview]，强化队列优先、到期更早优先），
/// 复习卡最多 [reviewCardLimit] 个，且所涉题量合计不超过 [spacedReviewDailyCap]。
/// 纯逻辑，不读写存储，不读系统时钟。
library;

import 'spaced_review.dart';

/// 复习卡最多提醒的词数。
const int reviewCardLimit = 3;

/// 一张复习卡。
class ReviewCard {
  const ReviewCard({
    required this.knowledgePointIds,
    required this.questionCount,
    required this.remaining,
  });

  /// 提醒复习的知识点，按紧迫程度排序。
  final List<String> knowledgePointIds;

  /// 这些知识点本次复习的题数合计（不超过每日上限）。
  final int questionCount;

  /// 当天仍到期但未列入卡片的知识点数（顺延，明天自动出现）。
  final int remaining;

  bool get isEmpty => knowledgePointIds.isEmpty;
}

/// 生成复习卡。
///
/// - [questionCounts]：知识点编号 → 该知识点的复习题数；缺省按 [defaultQuestions] 计。
/// - 题数累计超过 [cap] 的知识点整个顺延，不拆开；顺延后仍继续尝试后面更小的知识点。
ReviewCard buildReviewCard({
  required List<ReviewSchedule> schedules,
  required DateTime today,
  Map<String, int> questionCounts = const {},
  int defaultQuestions = 5,
  int limit = reviewCardLimit,
  int cap = spacedReviewDailyCap,
}) {
  final plan = planDailyReview(
    schedules: schedules,
    today: today,
    cap: schedules.length,
  );
  final picked = <String>[];
  var total = 0;
  for (final id in plan.knowledgePointIds) {
    if (picked.length >= limit) break;
    final n = questionCounts[id] ?? defaultQuestions;
    if (total + n > cap) continue;
    picked.add(id);
    total += n;
  }
  return ReviewCard(
    knowledgePointIds: picked,
    questionCount: total,
    remaining: plan.knowledgePointIds.length - picked.length,
  );
}
