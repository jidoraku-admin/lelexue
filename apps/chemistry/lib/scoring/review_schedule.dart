import '../content/question.dart';
import 'review_selection.dart';

/// 3★ 间隔复习的到期判断（依据 docs/product/chemistry-3star-draft.md 第五节 A、B、C）。
///
/// - 间隔时长 [interval] 是学科参数，由后台配置传入（见 lib/config.dart）。
///   未配置（null）时 3★ 不启用：任何时间都不会到期，也不会返回复习题。
/// - 到期规则与 ChemistryScoring.recordReview 一致：距 2★ 达到时间不少于 [interval]。
/// - 复习题只来自题库中与 2★ 题目不同的题（见 pickReviewQuestion），不临时复用原题。
/// - 本文件只做学科内的纯计算，不写入任何数据，也不决定调度放在客户端还是服务端。

/// 复习到期时间（UTC）。未配置间隔时返回 null。
DateTime? reviewDueAt({
  required DateTime twoStarAt,
  required Duration? interval,
}) {
  if (interval == null) return null;
  return twoStarAt.toUtc().add(interval);
}

/// 在 [now] 时间复习是否已到期。未配置间隔时恒为 false。
bool isReviewDue({
  required DateTime twoStarAt,
  required Duration? interval,
  required DateTime now,
}) {
  final due = reviewDueAt(twoStarAt: twoStarAt, interval: interval);
  if (due == null) return false;
  return !now.toUtc().isBefore(due);
}

/// 到期时返回应出的复习题；未到期、未配置间隔或题库没有第二道题时返回 null。
Question? nextReviewQuestion({
  required List<Question> pool,
  required String knowledgePointId,
  required String twoStarQuestionId,
  required DateTime twoStarAt,
  required Duration? interval,
  required DateTime now,
}) {
  if (!isReviewDue(twoStarAt: twoStarAt, interval: interval, now: now)) {
    return null;
  }
  return pickReviewQuestion(
    pool: pool,
    knowledgePointId: knowledgePointId,
    twoStarQuestionId: twoStarQuestionId,
  );
}
