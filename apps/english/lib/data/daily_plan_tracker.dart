import '../domain/analytics.dart';
import '../domain/daily_plan_completion.dart';
import 'analytics_recorder.dart';
import 'daily_plan_store.dart';

/// 每日计划任务完成的发送端：保存账本，并在当天计划刚刚完成时记录一次埋点。
///
/// 任何错误都只吞掉并返回 false，不影响学习流程。
class DailyPlanTracker {
  DailyPlanTracker({
    this.store = const DailyPlanStore(),
    this.recorder,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final DailyPlanStore store;

  /// 为空时使用全局记录器 [AnalyticsRecorder.instance]。
  final AnalyticsRecorder? recorder;
  final DateTime Function() _clock;

  /// 标记今天的任务 [taskId] 完成。返回本次是否使当天计划刚刚完成。
  Future<bool> markTaskDone({required String taskId, String? unitCode}) async {
    try {
      final today = _clock();
      final ledger = await store.load();
      final result = markDailyTaskDone(
        ledger: ledger,
        today: today,
        taskId: taskId,
      );
      if (!result.changed) return false;
      await store.save(result.ledger);
      if (result.justCompleted) {
        final total = result.ledger.dayRecord(today)?.tasks.length ?? 0;
        await (recorder ?? AnalyticsRecorder.instance).track(
          AnalyticsEventType.dailyPlanComplete,
          unitCode: unitCode,
          props: {'total': total},
        );
      }
      return result.justCompleted;
    } catch (_) {
      return false;
    }
  }
}
