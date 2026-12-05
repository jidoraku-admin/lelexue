/// 词汇与句型的三级范围标注（WBS 3.2，EN-T-016；english-features.md §1）。
///
/// 三级：本单元目标（进入新学、练习、验收，计入覆盖率）；已学复习（只进入间隔复习
/// 与错题练习）；拓展（只可查看，不进入任何练习与验收，不影响星级）。
/// 每项记录课标级别（课程标准词汇表中的级别，没有则为 null，数值由数据提供）。
library;

enum ScopeLevel { target, reviewed, extension }

class ScopeTag {
  const ScopeTag({
    required this.item,
    required this.level,
    this.curriculumLevel,
  });

  final String item;
  final ScopeLevel level;

  /// 课标级别，例如「二级」；未记录为 null。
  final String? curriculumLevel;

  bool get inPractice => level != ScopeLevel.extension;
  bool get inReview => level != ScopeLevel.extension;
  bool get inAcceptance => level == ScopeLevel.target;
  bool get countsToCoverage => level == ScopeLevel.target;
  bool get affectsStars => level == ScopeLevel.target;
}

class ScopeTagger {
  const ScopeTagger();

  /// 给当前单元的项目标注范围。
  /// - [currentUnit]：本单元目标项；
  /// - [earlierUnits]：本册此前单元的项目（已学复习）；
  /// - [extras]：其他项目视为拓展。
  /// [curriculumLevels] 为各项的课标级别（键为小写项目名）。
  /// 同一项同时出现在多处时，目标优先于复习，复习优先于拓展。
  List<ScopeTag> tag({
    required List<String> currentUnit,
    required List<String> earlierUnits,
    List<String> extras = const [],
    Map<String, String> curriculumLevels = const {},
  }) {
    final seen = <String>{};
    final result = <ScopeTag>[];
    void add(Iterable<String> items, ScopeLevel level) {
      for (final item in items) {
        final key = item.trim().toLowerCase();
        if (key.isEmpty || !seen.add(key)) continue;
        result.add(
          ScopeTag(
            item: item.trim(),
            level: level,
            curriculumLevel: curriculumLevels[key],
          ),
        );
      }
    }

    add(currentUnit, ScopeLevel.target);
    add(earlierUnits, ScopeLevel.reviewed);
    add(extras, ScopeLevel.extension);
    return result;
  }

  /// 没有记录课标级别的项目（供总监核对与补录）。
  List<String> missingCurriculumLevel(List<ScopeTag> tags) => [
    for (final t in tags)
      if (t.curriculumLevel == null) t.item,
  ];
}
