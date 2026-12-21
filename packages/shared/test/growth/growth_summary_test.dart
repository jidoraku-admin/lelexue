import 'package:flutter_test/flutter_test.dart';
import 'package:shared/core/subject_code.dart';
import 'package:shared/growth/growth_summary.dart';

DateTime d(int day) => DateTime.utc(2026, 12, day);
MasteryRecord r(String id, int level, DateTime at) =>
    MasteryRecord(knowledgePointId: id, level: level, achievedAt: at);

void main() {
  final now = d(16);
  const names = {
    SubjectCode.english: {'e1': '问候', 'e2': '颜色', 'e3': '数字'},
    SubjectCode.math: {'m1': '加法'},
  };

  test('同一知识点取最高星数，后续低星记录不回退', () {
    final s = GrowthSummary.build(
      records: {
        SubjectCode.english: [r('e1', 2, d(10)), r('e1', 1, d(15))],
      },
      names: names,
      totalOnline: const {SubjectCode.english: 4},
      now: now,
    );
    final en = s.subjects.first;
    expect(en.learned.single.level, 2);
    expect(en.learnedCount, 1);
    expect(en.progress, 0.25);
  });

  test('无名称的知识点不显示也不计入', () {
    final s = GrowthSummary.build(
      records: {SubjectCode.english: [r('zzz', 1, d(15)), r('e2', 1, d(15))]},
      names: names,
      totalOnline: const {},
      now: now,
    );
    expect(s.subjects.first.learned.map((e) => e.name), ['颜色']);
    expect(s.subjects.first.progress, isNull);
  });

  test('本周新学会按最早达到时间；最近学会的在前', () {
    final s = GrowthSummary.build(
      records: {
        SubjectCode.english: [
          r('e1', 1, d(1)),
          r('e1', 2, d(15)), // 早就学会，只是升星，不算本周新学会
          r('e2', 1, d(14)),
          r('e3', 1, d(16)),
        ],
      },
      names: names,
      totalOnline: const {},
      now: now,
    );
    final en = s.subjects.first;
    expect(en.weekNew, 2);
    expect(en.learned.map((e) => e.knowledgePointId), ['e3', 'e1', 'e2']);
    expect(s.learnedTotal, 3);
  });

  test('五科顺序固定，空数据累计为 0', () {
    final s = GrowthSummary.build(
        records: const {}, names: names, totalOnline: const {}, now: now);
    expect(s.subjects.map((e) => e.subject), SubjectCode.values);
    expect(s.learnedTotal, 0);
    expect(s.weekNewTotal, 0);
  });

  test('待复习数原样带出，未接入为 null', () {
    final s = GrowthSummary.build(
        records: const {},
        names: names,
        totalOnline: const {},
        reviewDue: const {SubjectCode.math: 3},
        now: now);
    expect(s.subjects[1].reviewDue, 3);
    expect(s.subjects[0].reviewDue, isNull);
  });

  test('now 非 UTC 抛 ArgumentError', () {
    expect(
        () => GrowthSummary.build(
            records: const {},
            names: names,
            totalOnline: const {},
            now: DateTime(2026, 12, 16)),
        throwsArgumentError);
  });

  test('parseMasterySummary 跳过未知学科与坏条目', () {
    final m = parseMasterySummary({
      'subjects': {
        'english': [
          {'knowledgePointId': 'e1', 'level': 1, 'achievedAt': '2026-12-15T01:00:00Z'},
          {'knowledgePointId': 'e2', 'level': 'x', 'achievedAt': 'bad'},
        ],
        'biology': [
          {'knowledgePointId': 'b1', 'level': 1, 'achievedAt': '2026-12-15T01:00:00Z'},
        ],
      },
    });
    expect(m.keys, [SubjectCode.english]);
    expect(m[SubjectCode.english]!.single.knowledgePointId, 'e1');
    expect(parseMasterySummary('oops'), isEmpty);
  });

  test('GrowthAccessException 403 判定', () {
    expect(const GrowthAccessException(403).forbidden, isTrue);
    expect(const GrowthAccessException(500).forbidden, isFalse);
  });

  group('estimatedDays（S-60-a）', () {
    const nm = {
      SubjectCode.english: {'a': 'A', 'b': 'B', 'c': 'C', 'd': 'D'},
    };
    GrowthSummary build(List<MasteryRecord> recs, int total) =>
        GrowthSummary.build(
          records: {SubjectCode.english: recs},
          names: nm,
          totalOnline: {SubjectCode.english: total},
          now: d(16),
        );
    SubjectGrowth en(GrowthSummary g) => g.subjects.first;

    test('7 天内学会 2 个、还剩 8 个 → 大约 28 天', () {
      final g = en(build([r('a', 1, d(10)), r('b', 1, d(12))], 10));
      expect(g.dataDays, 7);
      expect(g.estimatedDays, 28);
    });
    test('数据不足 3 天只显示已学会数', () {
      final g = en(build([r('a', 1, d(15)), r('b', 1, d(16))], 10));
      expect(g.dataDays, 2);
      expect(g.estimatedDays, isNull);
    });
    test('节奏为 0、无分母、已学完都不估算', () {
      expect(en(build([r('a', 1, d(1))], 10)).estimatedDays, isNull);
      expect(en(build([r('a', 1, d(10)), r('b', 1, d(12))], 0)).estimatedDays,
          isNull);
      expect(en(build([r('a', 1, d(10)), r('b', 1, d(12))], 2)).estimatedDays,
          isNull);
    });
    test('没有记录时天数为 0', () {
      expect(en(build([], 10)).dataDays, 0);
    });
  });
}
