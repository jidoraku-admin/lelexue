import '../scoring/chemistry_scoring.dart';
import 'question.dart';

/// 按课组织（C-IN-7，设计 docs/product/chemistry-by-lesson-design.md）。
/// 「课」只是知识点之上的分组层：进度仍按 knowledgePointId 存储，课星级为派生值。
enum LessonKind { lesson, activity, practice }

class ChemistryLesson {
  const ChemistryLesson(
    this.id,
    this.title,
    this.kind, {
    this.points = const [],
    this.plays = const [],
  });

  /// 如 u03.l2。
  final String id;
  final String title;
  final LessonKind kind;

  /// 本课知识点（形如 u03.k004，对应 chemistry.g9.v1.u03.k004）。
  final List<String> points;

  /// 本课的实验玩法条目：预测题 id，或搭建/排序题标题的编号（如 S4-1）。
  final List<String> plays;

  int get unit => int.parse(id.substring(1, 3));

  bool ownsPoint(String knowledgePointId) =>
      points.any((p) => knowledgePointId.endsWith('.$p'));
}

const _l = LessonKind.lesson;
const _a = LessonKind.activity;
const _x = LessonKind.practice;

const List<ChemistryLesson> chemistryLessons = [
  ChemistryLesson('u01.l1', '课题1 物质的变化和性质', _l, points: ['u01.k001']),
  ChemistryLesson(
    'u01.l2',
    '课题2 化学实验与科学探究',
    _l,
    points: ['u01.k002'],
    plays: ['S1-1'],
  ),
  ChemistryLesson('u02.l1', '课题1 我们周围的空气', _l),
  ChemistryLesson('u02.l2', '课题2 氧气', _l, points: ['u02.k001', 'u02.k004']),
  ChemistryLesson(
    'u02.l3',
    '课题3 制取氧气',
    _l,
    points: ['u02.k002', 'u02.k003'],
    plays: ['U2-X2-2-a', 'U2-X2-2-b', 'B2-1', 'B2-2', 'S2-1', 'S2-2'],
  ),
  ChemistryLesson('u02.a1', '实验活动1 氧气的实验室制取与性质', _a),
  ChemistryLesson('u02.x1', '跨学科实践活动1 微型空气质量检测站', _x),
  ChemistryLesson(
    'u03.l1',
    '课题1 分子和原子',
    _l,
    points: ['u03.k001', 'u03.k002', 'u03.k003'],
    plays: ['U3-X3-1-a', 'U3-X3-1-b'],
  ),
  ChemistryLesson(
    'u03.l2',
    '课题2 原子结构',
    _l,
    points: ['u03.k004', 'u03.k005', 'u03.k006'],
  ),
  ChemistryLesson(
    'u03.l3',
    '课题3 元素',
    _l,
    points: ['u03.k007', 'u03.k008', 'u03.k009'],
  ),
  ChemistryLesson('u03.x2', '跨学科实践活动2 模型与科学家历程', _x),
  ChemistryLesson(
    'u04.l1',
    '课题1 水资源及其利用',
    _l,
    points: ['u04.k001', 'u04.k002', 'u04.k003', 'u04.k004'],
    plays: ['X4-1', 'S4-1'],
  ),
  ChemistryLesson(
    'u04.l2',
    '课题2 水的组成',
    _l,
    points: ['u04.k005'],
    plays: ['S4-3'],
  ),
  ChemistryLesson(
    'u04.l3',
    '课题3 物质组成的表示',
    _l,
    points: ['u04.k006', 'u04.k007', 'u04.k008'],
    plays: ['U4-X4-3-a', 'U4-X4-3-b'],
  ),
  ChemistryLesson('u04.a2', '实验活动2 水的组成及变化的探究', _a, plays: ['S4-2']),
  ChemistryLesson('u04.x3', '跨学科实践活动3 水质检测及自制净水器', _x, plays: ['X4-4', 'B4-4']),
  ChemistryLesson(
    'u05.l1',
    '课题1 质量守恒定律',
    _l,
    points: ['u05.k001', 'u05.k002', 'u05.k003'],
  ),
  ChemistryLesson(
    'u05.l2',
    '课题2 化学方程式',
    _l,
    points: [
      'u05.k004',
      'u05.k005',
      'u05.k006',
      'u05.k007',
      'u05.k008',
      'u05.k009',
    ],
  ),
  ChemistryLesson('u05.x4', '跨学科实践活动4 简易供氧器', _x, plays: ['X5-1']),
  ChemistryLesson(
    'u06.l1',
    '课题1 碳单质的多样性',
    _l,
    points: ['u06.k001', 'u06.k002', 'u06.k003'],
    plays: ['U6-X6-1-a', 'U6-X6-1-b'],
  ),
  ChemistryLesson(
    'u06.l2',
    '课题2 碳的氧化物',
    _l,
    points: ['u06.k004', 'u06.k005', 'u06.k007'],
    plays: ['U6-X6-2-a'],
  ),
  ChemistryLesson(
    'u06.l3',
    '课题3 二氧化碳的实验室制取',
    _l,
    points: ['u06.k008'],
    plays: ['B6-1', 'S6-1'],
  ),
  ChemistryLesson('u06.a3', '实验活动3 二氧化碳的实验室制取与性质', _a),
  ChemistryLesson('u06.x5', '跨学科实践活动5 低碳行动方案', _x, points: ['u06.k006']),
  ChemistryLesson(
    'u07.l1',
    '课题1 燃料的燃烧',
    _l,
    points: ['u07.k001', 'u07.k002', 'u07.k003', 'u07.k004', 'u07.k005'],
  ),
  ChemistryLesson(
    'u07.l2',
    '课题2 化石能源的合理利用',
    _l,
    points: ['u07.k006', 'u07.k007', 'u07.k008'],
    plays: ['U7-X7-3-a', 'S7-1'],
  ),
  ChemistryLesson('u07.a4', '实验活动4 燃烧条件的探究', _a),
  ChemistryLesson('u07.x6', '跨学科实践活动6 家用燃料的变迁', _x),
];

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
