import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/daily_complete.dart';
import 'package:lelexue_english/domain/daily_plan.dart';

void main() {
  const a = DailyTask(id: 'a', kind: DailyTaskKind.learn);
  const b = DailyTask(id: 'b', kind: DailyTaskKind.review);
  final day = DateTime(2026, 12, 7);

  DailyCompleteSummary build(Set<String> done, {String? teaser}) {
    final rec = DailyPlanDay(day: day, tasks: [a, b], doneIds: done);
    return buildDailyComplete(
      today: rec,
      ledger: DailyPlanLedger({rec.day: rec}),
      teaserZh: teaser,
    );
  }

  test('全部完成：今日已完成，不引导继续', () {
    final s = build({'a', 'b'});
    expect(s.allDone, true);
    expect(s.headlineZh, '今日已完成，明天见');
    expect(s.doneCount, 2);
    expect(s.offerMore, false);
    expect(s.score, 0);
  });

  test('有悬念时用悬念做明日预告', () {
    expect(build({'a', 'b'}, teaser: '门后有只小箱子').tomorrowZh, '门后有只小箱子');
  });

  test('没悬念：未完成顺延提示，否则通用预告', () {
    final s = build({'a'});
    expect(s.allDone, false);
    expect(s.carryOverCount, 1);
    expect(s.tomorrowZh, contains('1 项'));
    expect(build({'a', 'b'}).tomorrowZh, '明天有新的据点等你');
  });

  test('空白悬念视为没有；周天数只算完成的日子', () {
    expect(build({'a', 'b'}, teaser: '  ').tomorrowZh, '明天有新的据点等你');
    expect(build({'a', 'b'}).weekDays, 1);
    expect(build({'a'}).weekDays, 0);
    expect(build({'a'}).weekBadge, false);
  });
}
