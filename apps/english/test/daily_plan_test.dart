import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/daily_plan_store.dart';
import 'package:lelexue_english/domain/daily_plan.dart';
import 'package:shared_preferences/shared_preferences.dart';

DateTime d(int day) => DateTime(2026, 12, day);

const learn1 = DailyTask(id: 'kp-a:learn', kind: DailyTaskKind.learn);
const practice1 = DailyTask(id: 'kp-a:practice', kind: DailyTaskKind.practice);
const review1 = DailyTask(id: 'kp-b:review', kind: DailyTaskKind.review);

void main() {
  group('英语段时长与时间分配（features §5）', () {
    test('学段时长：小学 15、初中 20、高中 25 分钟', () {
      expect(englishSegmentMinutes(SchoolStage.primary), 15);
      expect(englishSegmentMinutes(SchoolStage.junior), 20);
      expect(englishSegmentMinutes(SchoolStage.senior), 25);
    });

    test('集结 1 分钟，余下给据点与复习段', () {
      final t = EnglishSegmentTime.forStage(SchoolStage.primary);
      expect(t.totalMinutes, 15);
      expect(t.gatherMinutes, 1);
      expect(t.outpostAndReviewMinutes, 14);
    });
  });

  group('当天计划与顺延', () {
    test('没有历史记录时，计划只含今天的新任务', () {
      final plan = planDay(
        today: d(3),
        newTasks: const [learn1, practice1],
        ledger: DailyPlanLedger(),
      );
      expect(plan.day, d(3));
      expect(plan.tasks, [learn1, practice1]);
      expect(plan.complete, isFalse);
    });

    test('完成全部任务即为 complete，未完成的任务顺延到次日且不重复', () {
      var day1 = planDay(
        today: d(3),
        newTasks: const [learn1, practice1, review1],
        ledger: DailyPlanLedger(),
      ).markDone(learn1.id);
      expect(day1.complete, isFalse);
      expect(day1.unfinished, [practice1, review1]);

      final ledger = DailyPlanLedger().withDay(day1);
      final day2 = planDay(
        today: d(4),
        newTasks: const [review1],
        ledger: ledger,
      );
      // 顺延的 practice1 在前；review1 同时出现在新任务中，只保留一次。
      expect(day2.tasks, [practice1, review1]);
      expect(day2.doneIds, isEmpty);
    });

    test('前一天全部完成时没有顺延', () {
      final done = planDay(
        today: d(3),
        newTasks: const [learn1],
        ledger: DailyPlanLedger(),
      ).markDone(learn1.id);
      final next = planDay(
        today: d(4),
        newTasks: const [practice1],
        ledger: DailyPlanLedger().withDay(done),
      );
      expect(next.tasks, [practice1]);
    });

    test('隔了几天未完成的任务仍然顺延（不扣分、不累计惩罚）', () {
      final old = planDay(
        today: d(1),
        newTasks: const [learn1],
        ledger: DailyPlanLedger(),
      );
      final ledger = DailyPlanLedger().withDay(old);
      final plan = planDay(
        today: d(8),
        newTasks: const [practice1],
        ledger: ledger,
      );
      expect(plan.tasks, [learn1, practice1]);
    });

    test('标记不在计划中的任务抛出异常', () {
      final plan = planDay(
        today: d(3),
        newTasks: const [learn1],
        ledger: DailyPlanLedger(),
      );
      expect(() => plan.markDone('no-such-task'), throwsArgumentError);
    });
  });

  group('每周学习天数与周徽章', () {
    DailyPlanLedger completedOn(List<int> days) {
      var ledger = DailyPlanLedger();
      for (final day in days) {
        final p = planDay(
          today: d(day),
          newTasks: const [learn1],
          ledger: ledger,
        ).markDone(learn1.id);
        ledger = ledger.withDay(p);
      }
      return ledger;
    }

    // 2026-12-03 是周四；12-07 是周一、12-13 是周日（周一起算）。
    test('同一自然周（周一至周日）内完成的天数', () {
      final ledger = completedOn([7, 8, 9, 10, 11, 13, 14]);
      // 周三查询：本周 12-07 至 12-13 内完成 7、8、9、10、11、13 共 6 天。
      expect(ledger.weeklyStudyDays(d(9)), 6);
      expect(ledger.weeklyStudyDays(d(13)), 6); // 周日仍属本周
      expect(ledger.weeklyStudyDays(d(14)), 1); // 下一周周一只有 12-14
    });

    test('每周 5 天以上显示徽章，4 天不显示', () {
      expect(completedOn([7, 8, 9, 10]).weeklyBadge(d(10)), isFalse);
      expect(completedOn([7, 8, 9, 10, 11]).weeklyBadge(d(10)), isTrue);
    });

    test('未完成的天不计入学习天数', () {
      final partial = planDay(
        today: d(7),
        newTasks: const [learn1, practice1],
        ledger: DailyPlanLedger(),
      ).markDone(learn1.id);
      final ledger = DailyPlanLedger().withDay(partial);
      expect(ledger.completedDays, isEmpty);
      expect(ledger.weeklyStudyDays(d(7)), 0);
    });
  });

  group('账本序列化', () {
    test('往返保存后内容一致', () {
      final p = planDay(
        today: d(3),
        newTasks: const [learn1, review1],
        ledger: DailyPlanLedger(),
      ).markDone(review1.id);
      final ledger = DailyPlanLedger().withDay(p);
      final back = DailyPlanLedger.fromJson(ledger.toJson());
      final day = back.dayRecord(d(3))!;
      expect(day.tasks, [learn1, review1]);
      expect(day.doneIds, {review1.id});
      expect(day.unfinished, [learn1]);
    });
  });

  group('DailyPlanStore', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('保存后可读回；数据损坏时按空账本处理', () async {
      const store = DailyPlanStore();
      final ledger = DailyPlanLedger().withDay(
        planDay(
          today: d(3),
          newTasks: const [learn1],
          ledger: DailyPlanLedger(),
        ).markDone(learn1.id),
      );
      await store.save(ledger);
      final loaded = await store.load();
      expect(loaded.completedDays, {d(3)});

      SharedPreferences.setMockInitialValues({
        DailyPlanStore.key: 'not-json',
      });
      final broken = await const DailyPlanStore().load();
      expect(broken.completedDays, isEmpty);
    });
  });
}
