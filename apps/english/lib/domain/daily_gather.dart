// 每日集结（features §5；game-design §3 第 1 步）：今天要学的据点、需要复习的据点、一句今日吐槽。
//
// 纯逻辑，不读写存储，不读系统时钟；日期序号由调用方传入。
// 本文件只决定「集结页显示什么」，不改变学习进度，也不生成新的任务记录（任务记录见 daily_plan.dart）。

import 'knowledge_status.dart';

/// 今天最多点亮的据点数（summary-v1 §2：「今天要点亮 3 个据点」）。
const int dailyGatherPointLimit = 3;

/// 今日吐槽，按天轮换，避免每天都一样。文案不承诺结果。
const List<String> dailyGatherQuips = [
  '据点不会自己亮起来哦，我们出发吧！',
  '今天的任务不多，慢慢来，每一个词都算数。',
  '遗迹有点久没人打扫了，复习一下它们吧。',
  '听说今天的门特别喜欢礼貌的句子。',
];

/// 集结页的内容。
class DailyGather {
  const DailyGather({
    required this.headline,
    required this.learnPoints,
    required this.reviewPointNames,
    required this.quip,
  });

  /// 第一句话，例如「今天要点亮 3 个据点，复习 1 个遗迹。」
  final String headline;

  /// 今天要学的据点（未到 2★ 的知识点，按单元顺序，最多 [dailyGatherPointLimit] 个）。
  final List<KpStatus> learnPoints;

  /// 需要复习的据点名称（来自间隔复习的当日任务）。
  final List<String> reviewPointNames;

  /// 一句今日吐槽。
  final String quip;
}

/// 生成集结页内容。
///
/// - [statuses]：本单元每个知识点的学情（见 [knowledgeStatus]）。
/// - [reviewPointIds]：当天要复习的知识点编号（见 planDailyReview）。编号不在 [statuses] 中时直接显示编号。
/// - [dayIndex]：日历日序号，用于轮换吐槽。
DailyGather buildDailyGather({
  required List<KpStatus> statuses,
  required List<String> reviewPointIds,
  required int dayIndex,
}) {
  final learn = [
    for (final s in statuses)
      if (s.state != KpState.mastered2) s,
  ].take(dailyGatherPointLimit).toList();

  final nameById = {for (final s in statuses) s.point.id: s.point.name};
  final reviewNames = [for (final id in reviewPointIds) nameById[id] ?? id];

  return DailyGather(
    headline: _headline(learn.length, reviewNames.length),
    learnPoints: learn,
    reviewPointNames: reviewNames,
    quip: dailyGatherQuips[_wrap(dayIndex, dailyGatherQuips.length)],
  );
}

String _headline(int learnCount, int reviewCount) {
  if (learnCount == 0 && reviewCount == 0) return '今天没有安排新的据点。';
  if (learnCount == 0) return '今天复习 $reviewCount 个遗迹。';
  if (reviewCount == 0) return '今天要点亮 $learnCount 个据点。';
  return '今天要点亮 $learnCount 个据点，复习 $reviewCount 个遗迹。';
}

int _wrap(int index, int length) => ((index % length) + length) % length;
