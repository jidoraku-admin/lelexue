import '../core/subject_code.dart';

/// 成长一页的只读汇总（S-51-b，docs/architecture/shared/growth-page.md §2）。
/// 只用掌握事件，不新增个人信息；掌握判定仍由各科与数据平台负责。

/// 数据平台汇总接口返回的一条掌握记录。
class MasteryRecord {
  MasteryRecord({
    required this.knowledgePointId,
    required this.level,
    required this.achievedAt,
  }) {
    if (knowledgePointId.trim().isEmpty) {
      throw ArgumentError.value(knowledgePointId, 'knowledgePointId', 'must not be empty');
    }
    if (level < 1) {
      throw ArgumentError.value(level, 'level', 'must be at least 1');
    }
  }

  final String knowledgePointId;
  final int level;
  final DateTime achievedAt;
}

/// 已学会的一个知识点（取最高星数，只看达到过）。
class LearnedPoint {
  const LearnedPoint({
    required this.knowledgePointId,
    required this.name,
    required this.level,
    required this.achievedAt,
  });

  final String knowledgePointId;
  final String name;
  final int level;

  /// 最近一次达到的时间（UTC），用于「最近学会的在前」。
  final DateTime achievedAt;
}

/// 某一科的成长数据。
class SubjectGrowth {
  const SubjectGrowth({
    required this.subject,
    required this.learned,
    required this.weekNew,
    required this.totalOnline,
    required this.reviewDue,
    this.dataDays = 0,
  });

  final SubjectCode subject;

  /// 已有掌握数据的天数（从最早一次学会到 now，含当天，最多 7）；0 表示没有数据。
  final int dataDays;

  /// 已学会（≥1★）且有名称的知识点，最近学会的在前。
  final List<LearnedPoint> learned;
  final int weekNew;

  /// 该科已上线知识点总数（分母）；0 表示未提供，不显示进度条。
  final int totalOnline;

  /// 今日待复习数；null 表示未接入，不显示。
  final int? reviewDue;

  int get learnedCount => learned.length;

  /// 照最近节奏大约还要几天学完本册（S-60-a，0081「不累」口径）。
  /// 节奏 = 最近 7 天新学会数 ÷ 数据天数（不足 7 天按实际天数）。
  /// 数据不足 3 天、节奏为 0、分母未知或已学完时返回 null，页面只显示已学会数。
  int? get estimatedDays {
    if (dataDays < 3 || weekNew <= 0 || totalOnline <= 0) return null;
    final remaining = totalOnline - learnedCount;
    if (remaining <= 0) return null;
    return (remaining * dataDays / weekNew).ceil();
  }

  /// 总进度 0..1；分母未知时为 null。
  double? get progress =>
      totalOnline <= 0 ? null : (learnedCount / totalOnline).clamp(0.0, 1.0);
}

/// 整页汇总。孩子视图与家长视图共用同一份数据，保证两边看到的一致。
class GrowthSummary {
  const GrowthSummary(this.subjects);

  /// 固定顺序：英语、数学、语文、物理、化学。
  final List<SubjectGrowth> subjects;

  int get learnedTotal => subjects.fold(0, (s, e) => s + e.learnedCount);
  int get weekNewTotal => subjects.fold(0, (s, e) => s + e.weekNew);

  /// 由原始记录构建。
  ///
  /// - 同一知识点取最高 level，不因后续记录回退；
  /// - [names] 查不到名称的知识点不显示（不显示编码），也不计入已学会；
  /// - [totalOnline] 取已上线内容包清单的数量，未给的科不显示进度条；
  /// - 「本周」指 [now] 之前 7 天内（含），按该知识点最早一次达到的时间算。
  factory GrowthSummary.build({
    required Map<SubjectCode, List<MasteryRecord>> records,
    required Map<SubjectCode, Map<String, String>> names,
    required Map<SubjectCode, int> totalOnline,
    Map<SubjectCode, int> reviewDue = const {},
    required DateTime now,
  }) {
    if (!now.isUtc) {
      throw ArgumentError.value(now, 'now', 'must be UTC');
    }
    final weekStart = now.subtract(const Duration(days: 7));
    final out = <SubjectGrowth>[];
    for (final subject in SubjectCode.values) {
      final nameOf = names[subject] ?? const <String, String>{};
      final best = <String, int>{};
      final latest = <String, DateTime>{};
      final first = <String, DateTime>{};
      for (final r in records[subject] ?? const <MasteryRecord>[]) {
        final id = r.knowledgePointId;
        if (!nameOf.containsKey(id)) continue;
        final at = r.achievedAt.toUtc();
        if (r.level > (best[id] ?? 0)) best[id] = r.level;
        final l = latest[id];
        if (l == null || at.isAfter(l)) latest[id] = at;
        final f = first[id];
        if (f == null || at.isBefore(f)) first[id] = at;
      }
      final learned = [
        for (final e in best.entries)
          LearnedPoint(
            knowledgePointId: e.key,
            name: nameOf[e.key]!,
            level: e.value,
            achievedAt: latest[e.key]!,
          ),
      ]..sort((a, b) {
          final c = b.achievedAt.compareTo(a.achievedAt);
          return c != 0 ? c : a.knowledgePointId.compareTo(b.knowledgePointId);
        });
      var dataDays = 0;
      if (first.isNotEmpty) {
        final earliest = first.values.reduce((a, b) => a.isBefore(b) ? a : b);
        dataDays = (now.difference(earliest).inDays + 1).clamp(1, 7);
      }
      var weekNew = 0;
      for (final p in learned) {
        final f = first[p.knowledgePointId]!;
        if (!f.isBefore(weekStart) && !f.isAfter(now)) weekNew++;
      }
      out.add(SubjectGrowth(
        subject: subject,
        learned: learned,
        weekNew: weekNew,
        totalOnline: totalOnline[subject] ?? 0,
        reviewDue: reviewDue[subject],
        dataDays: dataDays,
      ));
    }
    return GrowthSummary(out);
  }
}

/// 汇总读取失败。403 表示令牌无权读该用户（学生读他人、家长读未关联学生）。
class GrowthAccessException implements Exception {
  const GrowthAccessException(this.statusCode);
  final int statusCode;
  bool get forbidden => statusCode == 403;
  @override
  String toString() => 'GrowthAccessException($statusCode)';
}

/// 数据平台只读汇总源：`GET /api/data-platform/mastery/summary?userId=`。
abstract class MasterySummarySource {
  Future<Map<SubjectCode, List<MasteryRecord>>> fetch(String userId);
}

/// 解析汇总接口响应：`{"subjects": {"english": [{knowledgePointId, level, achievedAt}, ...]}}`。
/// 未知学科、格式不对的条目跳过，不让整页失败。
Map<SubjectCode, List<MasteryRecord>> parseMasterySummary(Object? json) {
  final out = <SubjectCode, List<MasteryRecord>>{};
  if (json is! Map) return out;
  final subjects = json['subjects'];
  if (subjects is! Map) return out;
  subjects.forEach((key, value) {
    final SubjectCode code;
    try {
      code = SubjectCode.fromWire('$key');
    } on ArgumentError {
      return;
    }
    if (value is! List) return;
    final list = out.putIfAbsent(code, () => []);
    for (final item in value) {
      if (item is! Map) continue;
      try {
        list.add(MasteryRecord(
          knowledgePointId: item['knowledgePointId'] as String,
          level: item['level'] as int,
          achievedAt: DateTime.parse(item['achievedAt'] as String).toUtc(),
        ));
      } catch (_) {
        continue;
      }
    }
  });
  return out;
}
