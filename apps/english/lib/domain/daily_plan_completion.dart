// 每日计划完成判定（features §13 埋点「每日计划完成」）。
//
// 纯逻辑，不读写存储，不读系统时钟。只判断一次任务标记是否让当天计划
// 由「未完成」变为「完成」；同一天只会在这一次标记时为真，重复标记不会重复触发。

import 'daily_plan.dart';

/// 标记任务完成的结果。
class DailyTaskMarkResult {
  const DailyTaskMarkResult({
    required this.ledger,
    required this.changed,
    required this.justCompleted,
  });

  /// 标记之后的账本（未变化时与输入相同）。
  final DailyPlanLedger ledger;

  /// 本次是否真的新增了一项完成记录。
  final bool changed;

  /// 本次标记使当天计划刚刚完成（由未完成变为完成）。
  final bool justCompleted;
}

/// 在 [today] 的计划中标记 [taskId] 完成。
///
/// 没有当天记录、任务不在当天计划中、或任务已完成时，账本原样返回，不抛异常，
/// 学习流程不因此中断。
DailyTaskMarkResult markDailyTaskDone({
  required DailyPlanLedger ledger,
  required DateTime today,
  required String taskId,
}) {
  final record = ledger.dayRecord(today);
  if (record == null) {
    return DailyTaskMarkResult(
      ledger: ledger,
      changed: false,
      justCompleted: false,
    );
  }
  final inPlan = record.tasks.any((t) => t.id == taskId);
  if (!inPlan || record.doneIds.contains(taskId)) {
    return DailyTaskMarkResult(
      ledger: ledger,
      changed: false,
      justCompleted: false,
    );
  }
  final wasComplete = record.complete;
  final updated = record.markDone(taskId);
  return DailyTaskMarkResult(
    ledger: ledger.withDay(updated),
    changed: true,
    justCompleted: !wasComplete && updated.complete,
  );
}
