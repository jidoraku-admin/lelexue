import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/analytics_recorder.dart';
import 'package:lelexue_english/data/daily_plan_store.dart';
import 'package:lelexue_english/data/daily_plan_tracker.dart';
import 'package:lelexue_english/domain/analytics.dart';
import 'package:lelexue_english/domain/daily_plan.dart';
import 'package:lelexue_english/domain/daily_plan_completion.dart';
import 'package:shared_preferences/shared_preferences.dart';

DateTime d(int day) => DateTime(2026, 12, day);

const learn1 = DailyTask(id: 'kp-a:learn', kind: DailyTaskKind.learn);
const practice1 = DailyTask(id: 'kp-a:practice', kind: DailyTaskKind.practice);
const review1 = DailyTask(id: 'kp-b:review', kind: DailyTaskKind.review);

class _MemoryQueue implements AnalyticsQueueStore {
  List<String> lines = [];

  @override
  Future<List<String>> read() async => List<String>.from(lines);

  @override
  Future<void> write(List<String> next) async => lines = next;
}

DailyPlanLedger _todayPlan(DateTime today, {Set<String> done = const {}}) {
  final day = planDay(
    today: today,
    newTasks: const [learn1, practice1],
    ledger: DailyPlanLedger(),
  );
  var record = day;
  for (final id in done) {
    record = record.markDone(id);
  }
  return DailyPlanLedger().withDay(record);
}

void main() {
  group('markDailyTaskDone（纯逻辑）', () {
    test('没有当天记录时原样返回，不触发完成', () {
      final result = markDailyTaskDone(
        ledger: DailyPlanLedger(),
        today: d(3),
        taskId: learn1.id,
      );
      expect(result.changed, isFalse);
      expect(result.justCompleted, isFalse);
      expect(result.ledger.completedDays, isEmpty);
    });

    test('任务不在当天计划中时原样返回，不抛异常', () {
      final result = markDailyTaskDone(
        ledger: _todayPlan(d(3)),
        today: d(3),
        taskId: review1.id,
      );
      expect(result.changed, isFalse);
      expect(result.justCompleted, isFalse);
    });

    test('部分完成不算完成计划', () {
      final result = markDailyTaskDone(
        ledger: _todayPlan(d(3)),
        today: d(3),
        taskId: learn1.id,
      );
      expect(result.changed, isTrue);
      expect(result.justCompleted, isFalse);
      expect(result.ledger.completedDays, isEmpty);
    });

    test('最后一项完成时刚刚完成，且只在这一次为真', () {
      final almost = _todayPlan(d(3), done: {learn1.id});
      final first = markDailyTaskDone(
        ledger: almost,
        today: d(3),
        taskId: practice1.id,
      );
      expect(first.justCompleted, isTrue);
      expect(first.ledger.completedDays, {d(3)});

      final again = markDailyTaskDone(
        ledger: first.ledger,
        today: d(3),
        taskId: practice1.id,
      );
      expect(again.changed, isFalse);
      expect(again.justCompleted, isFalse);
    });
  });

  group('DailyPlanTracker（发送端）', () {
    late _MemoryQueue queue;
    late AnalyticsRecorder recorder;

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      queue = _MemoryQueue();
      recorder = AnalyticsRecorder(store: queue, clock: () => d(3));
    });

    test('完成最后一项时记录一次 daily_plan_complete，并保存账本', () async {
      const store = DailyPlanStore();
      await store.save(_todayPlan(d(3), done: {learn1.id}));
      final tracker = DailyPlanTracker(
        store: store,
        recorder: recorder,
        clock: () => d(3),
      );

      final justCompleted = await tracker.markTaskDone(
        taskId: practice1.id,
        unitCode: 'Unit 1',
      );
      expect(justCompleted, isTrue);
      expect((await store.load()).completedDays, {d(3)});

      final events = await recorder.pending();
      expect(events.length, 1);
      expect(events.single.type, AnalyticsEventType.dailyPlanComplete);
      expect(events.single.unitCode, 'Unit 1');
      expect(events.single.props, {'total': 2});
    });

    test('部分完成时不记录埋点', () async {
      const store = DailyPlanStore();
      await store.save(_todayPlan(d(3)));
      final tracker = DailyPlanTracker(
        store: store,
        recorder: recorder,
        clock: () => d(3),
      );

      expect(await tracker.markTaskDone(taskId: learn1.id), isFalse);
      expect(await recorder.pending(), isEmpty);
      expect((await store.load()).completedDays, isEmpty);
    });

    test('重复标记不会重复记录埋点', () async {
      const store = DailyPlanStore();
      await store.save(_todayPlan(d(3), done: {learn1.id}));
      final tracker = DailyPlanTracker(
        store: store,
        recorder: recorder,
        clock: () => d(3),
      );

      await tracker.markTaskDone(taskId: practice1.id);
      expect(await tracker.markTaskDone(taskId: practice1.id), isFalse);
      expect(await recorder.pending(), hasLength(1));
    });

    test('存储损坏时返回 false，不抛异常', () async {
      SharedPreferences.setMockInitialValues({
        DailyPlanStore.key: 'not-json',
      });
      final tracker = DailyPlanTracker(
        recorder: recorder,
        clock: () => d(3),
      );
      expect(await tracker.markTaskDone(taskId: learn1.id), isFalse);
      expect(await recorder.pending(), isEmpty);
    });
  });
}
