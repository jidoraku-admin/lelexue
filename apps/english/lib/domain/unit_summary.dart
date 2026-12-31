import 'lesson_catalog.dart';
import 'progress.dart';
import 'unit.dart';

/// 单元总结（纯领域规则）：星星、学会的词、错题本剩余，以及单元是否通关。
/// 通关 = 单元 Boss 通过。
class UnitSummary {
  const UnitSummary({
    required this.starsEarned,
    required this.starsTotal,
    required this.wordsLearned,
    required this.wordsTotal,
    required this.missedLeft,
    required this.complete,
    this.lessonsTotal = 0,
    this.lessonsLearned = 0,
    this.lessonsDone = 0,
    this.lessonStarsSum = 0,
    this.lessonLearnedFlags = const [],
  });

  final int starsEarned;
  final int starsTotal;
  final int wordsLearned;
  final int wordsTotal;
  final int missedLeft;
  final bool complete;

  /// 课进度（学完且练到 1★ 才算一课完成；只学过的算已学）。首页单元卡据此显示进行中/已完成。
  final int lessonsTotal;
  final int lessonsLearned;
  final int lessonsDone;

  /// 各课星级之和（每课 0～3）。
  final int lessonStarsSum;

  /// 每课是否已学（按课序，给学科页右侧进度卡打对勾）。
  final List<bool> lessonLearnedFlags;

  factory UnitSummary.of(
    Unit unit,
    Progress progress, {
    Map<String, String> banks = const {},
  }) {
    var earned = 0;
    for (final level in unit.levels) {
      earned += progress.stars[level.id] ?? 0;
    }
    var learned = 0;
    var total = 0;
    for (final level in unit.levels.where((l) => l.stage == Stage.word)) {
      total += level.questions.length;
      if (progress.isPassed(level.id)) {
        learned += level.questions.length;
      }
    }
    final complete = unit.levels
        .where((l) => l.isBoss)
        .any((l) => progress.isPassed(l.id));
    final lessons = lessonsOf(unit, banks: banks);
    var lessonsLearned = 0;
    var lessonsDone = 0;
    var lessonStarsSum = 0;
    final flags = <bool>[];
    for (final l in lessons) {
      final x = lessonLights(progress, l, unit: unit);
      final st = lessonStars(progress, l, unit: unit);
      // 完成＝学完且练到 1 星（五科同口径）；打对勾的也按完成算。
      final completed = x.learn && st >= 1;
      flags.add(completed);
      if (x.learn) lessonsLearned++;
      if (completed) lessonsDone++;
      lessonStarsSum += st;
    }
    return UnitSummary(
      lessonsTotal: lessons.length,
      lessonsLearned: lessonsLearned,
      lessonsDone: lessonsDone,
      lessonStarsSum: lessonStarsSum,
      lessonLearnedFlags: flags,
      starsEarned: earned,
      starsTotal: unit.levels.length * 3,
      wordsLearned: learned,
      wordsTotal: total,
      missedLeft: progress.missed.length,
      complete: complete,
    );
  }
}
