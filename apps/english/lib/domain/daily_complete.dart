/// 每日完成页内容（WBS 5.3，EN-T-024，泳道英语-17）。
///
/// 依据：english-game-design §5「完成后显示『今日已完成』与明日预告，不设连胜惩罚」、
/// §9（无连胜惩罚）、§12（完成后提示「今天已完成，明天见」，不引导继续刷）。
/// 纯逻辑，不读写存储、不读时钟；只把当天计划与可选的故事悬念整理成页面要显示的内容，
/// 不产生分数，不改变学习进度。
library;

import 'daily_plan.dart';

/// 完成页内容。
class DailyCompleteSummary {
  const DailyCompleteSummary({
    required this.doneCount,
    required this.totalCount,
    required this.allDone,
    required this.headlineZh,
    required this.carryOverCount,
    required this.weekDays,
    required this.weekBadge,
    required this.tomorrowZh,
  });

  /// 今日已完成任务数与总数。
  final int doneCount;
  final int totalCount;

  /// 当天计划是否全部完成。
  final bool allDone;

  /// 页面标题。
  final String headlineZh;

  /// 明天顺延的未完成任务数（只做说明，不催促）。
  final int carryOverCount;

  /// 本周已完成天数与周徽章（只是鼓励）。
  final int weekDays;
  final bool weekBadge;

  /// 明日预告文案。
  final String tomorrowZh;

  /// 是否引导继续刷：恒为 false（不引导继续刷）。
  bool get offerMore => false;

  /// 完成页不计分。
  int get score => 0;
}

/// 生成完成页内容。[teaserZh] 为下一集故事悬念的预告语（可空）。
///
/// 没有连胜字段：断过天不显示任何惩罚，周徽章只统计本周完成天数。
DailyCompleteSummary buildDailyComplete({
  required DailyPlanDay today,
  required DailyPlanLedger ledger,
  String? teaserZh,
}) {
  final done = today.tasks.where(today.isDone).length;
  final carry = today.unfinished.length;
  final all = today.complete;
  final teaser = teaserZh?.trim();
  final hasTeaser = teaser != null && teaser.isNotEmpty;
  return DailyCompleteSummary(
    doneCount: done,
    totalCount: today.tasks.length,
    allDone: all,
    headlineZh: all ? '今日已完成，明天见' : '今天先到这里，明天接着来',
    carryOverCount: carry,
    weekDays: ledger.weeklyStudyDays(today.day),
    weekBadge: ledger.weeklyBadge(today.day),
    tomorrowZh: hasTeaser
        ? teaser
        : (carry > 0 ? '明天从没做完的 $carry 项接着学' : '明天有新的据点等你'),
  );
}
