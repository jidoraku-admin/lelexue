import '../core/subject_code.dart';

/// 一课的目录信息（首页「已学 N / M 课」「继续学」「最近学的」用）。
///
/// 「课」按各科课表里的课计数（数学一般按 lesson），不是知识点：[kpIds] 只用来判断
/// 这一课学没学（挂的知识点全部已学会），可以为空（这一科的知识点不分课，
/// 此时靠学科自己导出的「已学课」键判断）。
class LessonRef {
  const LessonRef({
    required this.unitNo,
    required this.lessonNo,
    required this.name,
    this.kpIds = const [],
  });

  /// 单元序号（从 1 起，与知识点编号里的 uNN 一致）。
  final int unitNo;

  /// 课在单元内的序号（从 1 起）。
  final int lessonNo;

  /// 课名，如「只有加减或只有乘除」。
  final String name;

  /// 本课挂的完整知识点编号；空表示不按知识点判断。
  final List<String> kpIds;

  /// 学科导出「已学课」时用的键：`单元-课`，如 `2-1`。
  String get key => lessonKey(unitNo, lessonNo);

  static String lessonKey(int unitNo, int lessonNo) => '$unitNo-$lessonNo';
}

/// 各科课表汇总：总课数、已学课数、最近学的一课。
class LessonIndex {
  const LessonIndex(this.byLessons);

  /// 科目 → 该科全部课（按单元、课序号）。
  final Map<SubjectCode, List<LessonRef>> byLessons;

  List<LessonRef> of(SubjectCode s) => byLessons[s] ?? const [];

  /// 本册课数；没有课表为 0。
  int total(SubjectCode s) => of(s).length;

  /// 已学课：挂的知识点全部学会（[learnedKps]），或学科自己报了这一课已学（[learnedKeys]）。
  Set<String> learnedKeys(
    SubjectCode s,
    Set<String> learnedKps, {
    Set<String> extra = const {},
  }) {
    final out = <String>{...extra};
    for (final l in of(s)) {
      if (l.kpIds.isNotEmpty && l.kpIds.every(learnedKps.contains)) {
        out.add(l.key);
      }
    }
    return out;
  }

  /// 含这个知识点的课（取序号最靠前的一课）；找不到为 null。
  LessonRef? lessonOfKp(SubjectCode s, String kpId) {
    for (final l in of(s)) {
      if (l.kpIds.contains(kpId)) return l;
    }
    return null;
  }

  LessonRef? lesson(SubjectCode s, int unitNo, int lessonNo) {
    for (final l in of(s)) {
      if (l.unitNo == unitNo && l.lessonNo == lessonNo) return l;
    }
    return null;
  }
}
