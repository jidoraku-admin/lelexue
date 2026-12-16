// 3★ 间隔复习的数学侧辅助（MA-18 第三节，MA-34）。
//
// 调度与判定在数据平台（spaced_review_pass，服务端时间戳）；
// 数学只负责：按 UTC 自然日判断是否到期、从 1★ 题与应用题中挑复习题。
import 'mastery_rules.dart';

/// 达到 2★ 的时刻 [reachedLevel2At] 至 [now] 是否已间隔 ≥ 规则天数（UTC 自然日）。
/// 两个时间都应来自服务端时间戳，不用本机时间。
bool isReviewDue(
  DateTime reachedLevel2At,
  DateTime now, {
  SpacedReviewRuleDecl rule = mathLevel3Rule,
}) {
  final a = reachedLevel2At.toUtc();
  final b = now.toUtc();
  final days = DateTime.utc(
    b.year,
    b.month,
    b.day,
  ).difference(DateTime.utc(a.year, a.month, a.day)).inDays;
  return days >= rule.reviewGapDays;
}

/// 从候选题（1★ 题与应用题的 id，按题库顺序）挑 [count] 道复习题：
/// 优先取学生未做过的，不够再补做过的；不新增第三批题目。
List<String> pickReviewItems(
  List<String> candidates,
  Set<String> seen, {
  int count = 1,
}) {
  final unseen = candidates.where((id) => !seen.contains(id));
  final done = candidates.where(seen.contains);
  return [...unseen, ...done].take(count).toList();
}
