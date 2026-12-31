import '../scoring/chemistry_scoring.dart';
import 'chemistry_catalog.dart';
import 'question.dart';

/// 按课组织（C-IN-7，设计 docs/product/chemistry-by-lesson-design.md）。
/// 「课」只是知识点之上的分组层：进度仍按 knowledgePointId 存储，课星级为派生值。
enum LessonKind { lesson, activity, practice }

/// 课内专用玩法入口（H-4）：由目录数据声明，入口按 [kind] 派发。
/// kind：drop、drop2、match、safety、experiment（[page] 指 e1～e4）。
class LessonEntryDef {
  const LessonEntryDef({
    required this.kind,
    required this.label,
    this.introTitle = '',
    this.title = '',
    this.page = '',
  });
  final String kind;
  final String label;
  final String introTitle;
  final String title;
  final String page;
}

class ChemistryLesson {
  const ChemistryLesson(
    this.id,
    this.title,
    this.kind, {
    this.points = const [],
    this.plays = const [],
    this.entries = const [],
    this.coversLevels = const {},
    this.practiceIds = const [],
  });

  /// 如 u03.l2。
  final String id;
  final String title;
  final LessonKind kind;

  /// 本课知识点（形如 u03.k004，对应 chemistry.g9.v1.u03.k004）。
  final List<String> points;

  /// 本课的实验玩法条目：预测题 id，或搭建/排序题标题的编号（如 S4-1）。
  final List<String> plays;

  /// 本课专用玩法入口（按 kind 派发）。
  final List<LessonEntryDef> entries;

  /// 本课已有操作玩法（现象预测、查错、配对、拖拽搭建等）覆盖的知识点与星级，
  /// 键形如 u04.k003。这些星级不再出三选一补题入口（目录数据 coversLevels）。
  final Map<String, List<int>> coversLevels;

  /// 本课里只考记忆、名称与符号配对的玩法关卡 id（碎片拼词、三合一、倒水分类）。
  /// 它们照常存在、照常计分与掌握度，只是单独放在「练一练」区，不算游戏。
  final List<String> practiceIds;

  /// [knowledgePointId] 的 [level] 星是否由本课的操作玩法覆盖。
  bool coversPlay(String knowledgePointId, int level) =>
      coversLevels.entries.any(
        (e) =>
            knowledgePointId.endsWith('.${e.key}') && e.value.contains(level),
      );

  int get unit => int.parse(id.substring(1, 3));

  bool ownsPoint(String knowledgePointId) =>
      points.any((p) => knowledgePointId.endsWith('.$p'));
}

/// 整册课表（教材顺序），来自目录数据 chemistry_catalog.json（C-IN-19）。
List<ChemistryLesson> get chemistryLessons => chemistryCatalog.lessons;

/// 第 [unit] 单元的课（教材顺序）。
List<ChemistryLesson> lessonsOfUnit(int unit) => [
  for (final l in chemistryLessons)
    if (l.unit == unit) l,
];

/// 玩法条目所属课；[key] 为预测题 id，或搭建/排序题标题的首个词（编号）。
ChemistryLesson? lessonOfPlay(int unit, String key) {
  for (final l in lessonsOfUnit(unit)) {
    if (l.plays.contains(key)) return l;
  }
  return null;
}

/// 本课某一步（1–3★）的知识点是否全部达标；没有该级题时返回 null。
bool? lessonStepDone(
  ChemistryLesson lesson,
  int level,
  Iterable<Question> unitQuestions,
  ChemistryScoring scoring,
) {
  final points = {
    for (final q in unitQuestions)
      if (q.level == level && lesson.ownsPoint(q.knowledgePointId))
        q.knowledgePointId,
  };
  if (points.isEmpty) return null;
  return points.every((k) => scoring.isMastered(k, level));
}

/// 「练」灯还差什么：本课第一个没达标的星级，及该级知识点已达标数 / 总数。
/// 全部达标或本课没有题时返回 null。灯的点亮条件 = 1★ 全部知识点达标（见 [lessonStars]）。
({int level, int done, int total})? lessonPracticeNeed(
  ChemistryLesson lesson,
  Iterable<Question> unitQuestions,
  ChemistryScoring scoring,
) {
  for (var level = 1; level <= 3; level++) {
    final points = {
      for (final q in unitQuestions)
        if (q.level == level && lesson.ownsPoint(q.knowledgePointId))
          q.knowledgePointId,
    };
    if (points.isEmpty) continue;
    final done = points.where((k) => scoring.isMastered(k, level)).length;
    if (done < points.length) {
      return (level: level, done: done, total: points.length);
    }
  }
  return null;
}

/// 课星级（0–3）：从 1★ 起连续达标的最高一步。
int lessonStars(
  ChemistryLesson lesson,
  Iterable<Question> unitQuestions,
  ChemistryScoring scoring,
) {
  var stars = 0;
  for (var level = 1; level <= 3; level++) {
    final done = lessonStepDone(lesson, level, unitQuestions, scoring);
    if (done == true) {
      stars = level;
    } else if (done == false) {
      break;
    }
  }
  return stars;
}

/// 课是否开放（设计 §4）：单元内下一课在上一课 1★ 达标后开放；第一课始终开放。
/// 上一课没有 1★ 题（准备中或纯玩法课）时不设门槛，避免永远打不开。
bool lessonUnlocked(
  ChemistryLesson lesson,
  Iterable<Question> unitQuestions,
  ChemistryScoring scoring, {
  bool unlockAll = false,
}) {
  if (unlockAll) return true;
  final lessons = lessonsOfUnit(lesson.unit);
  final i = lessons.indexWhere((l) => l.id == lesson.id);
  if (i <= 0) return true;
  return lessonStepDone(lessons[i - 1], 1, unitQuestions, scoring) != false;
}

/// 去掉「课题N / 实验活动N / 跨学科实践活动N」前缀后的课名。
String lessonShortName(ChemistryLesson lesson) =>
    lesson.title.replaceFirst(RegExp(r'^(课题|实验活动|跨学科实践活动)\d+\s*'), '');

const Map<int, String> _stepName = {1: '认识', 2: '应用', 3: '迁移'};

/// 关卡名（C-IN-8）：按「步骤 星级 · 主题」命名，不带 U1、E1 之类内部代号，
/// 如「认识 1★ · 物理变化与化学变化」。[raw] 是原入口名，用来提取主题。
String stepLabel(int level, String raw) {
  var t = raw.replaceAll(RegExp(r'（\d★）'), '').trim();
  t = t.replaceFirst(RegExp(r'^[A-Z]\d+\s*'), '');
  t = t.replaceAll(RegExp(r'(^|\s)(应用|迁移)\s'), ' ').trim();
  return '${_stepName[level]} $level★ · $t';
}

/// 实验类入口名（预测、搭建、排序、实验页）：「实验 · 主题」，去掉代号。
String experimentLabel(String raw) {
  final t = raw.replaceFirst(RegExp(r'^[A-Z]\d+(-\d+)?\s+'), '').trim();
  return '实验 · $t';
}

/// 补题某步是否还没开放：本步的知识点，在 [lowerPool] 里有 (L−1)★ 题时需先达标。
bool lessonStepLocked(
  int level,
  List<Question> step,
  Iterable<Question> lowerPool,
  ChemistryScoring scoring,
) {
  if (level <= 1) return false;
  for (final q in step) {
    final hasLower = lowerPool.any(
      (y) => y.knowledgePointId == q.knowledgePointId && y.level == level - 1,
    );
    if (hasLower && !scoring.isMastered(q.knowledgePointId, level - 1)) {
      return true;
    }
  }
  return false;
}
