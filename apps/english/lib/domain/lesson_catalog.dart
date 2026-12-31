/// 按课组织（EN-T-233，依据 docs/product/english-lesson-structure-design.md）。
///
/// 层级：单元 → 课（Lesson 1～3）→ 该课的掌握步骤。题目按课筛选：
/// 认词题按词的课本页码归课，句型题与运用题按知识点归课。
/// 课与页码、知识点的挂接为草案（词表释义待复核），EN-T-232 核对后可直接改下表。
library;

import 'dart:convert';

import 'package:shared/progress/lesson_lamps.dart';
import 'package:shared/widgets/star_rating.dart' show starsForAccuracy;

import 'progress.dart';
import 'unit.dart';
import 'unlock_all.dart';

enum LessonStepKind { word, listen, sentence, dialogue, use, quiz }

String lessonStepLabel(LessonStepKind k) => switch (k) {
  LessonStepKind.word => '认读',
  LessonStepKind.listen => '听选',
  LessonStepKind.sentence => '句型',
  LessonStepKind.dialogue => '补全对话',
  LessonStepKind.use => '运用',
  LessonStepKind.quiz => '本课小测',
};

/// 一课里的一个掌握步骤。[level] 的 id 形如 `lesson-1-word`，进度仍存在单元进度的 stars 中。
class LessonStep {
  const LessonStep({
    required this.kind,
    required this.level,
    this.bankSource,
    this.bankCount = 0,
  });
  final LessonStepKind kind;
  final Level level;

  /// 听选、补全对话步骤：只含本课题目的题库 JSON（题库按 `lesson` 字段筛选）；其余步骤为 null。
  final String? bankSource;
  final int bankCount;

  bool get isBank => bankSource != null;
}

/// 题型题库的 itemType（听选、补全对话步骤用）。
String? lessonBankType(LessonStepKind k) => switch (k) {
  LessonStepKind.listen => 'listen_choose',
  LessonStepKind.dialogue => 'complete_dialogue',
  _ => null,
};

/// 按 `lesson` 字段筛出本课题目，返回（筛后题库 JSON，题数）；无法解析时题数为 0。
///
/// [minCount] 大于 0 时（EN-T-490④）：本课题数不足一组，就从前面已学过的课里由近到远补齐到 [minCount] 题，
/// 不补后面课的题；本课题数够了不补。
(String, int) filterBankByLesson(
  String source,
  int lesson, {
  int? max,
  int minCount = 0,
}) {
  try {
    final root = jsonDecode(source) as Map<String, dynamic>;
    final all = root['questions'] as List? ?? const [];
    final qs = [
      for (final q in all)
        if (q is Map && q['lesson'] == lesson) q,
    ];
    for (var l = lesson - 1; l >= 1 && qs.length < minCount; l--) {
      for (final q in all) {
        if (qs.length >= minCount) break;
        if (q is Map && q['lesson'] == l) qs.add(q);
      }
    }
    // 听选、补全对话也只留少量巩固（EN-T-386）：题多时等距抽样。
    final picked = (max == null || qs.length <= max)
        ? qs
        : [for (var i = 0; i < max; i++) qs[i * qs.length ~/ max]];
    return (jsonEncode({...root, 'questions': picked}), picked.length);
  } catch (_) {
    return ('', 0);
  }
}

/// 作答结果换星级（EN-T-804，掌握审计 v2）：首答正确率 ≥80% 1★、≥90% 2★、全对 3★；
/// 不到 80% 不给星（但不扣血不惩罚，课卡标「还需再练」，已有的星只升不降）。
int bankStepStars(int score, int total) {
  if (total <= 0) return 0;
  final r = score / total;
  if (r >= 1) return 3;
  if (r >= 0.9) return 2;
  return r >= 0.8 ? 1 : 0;
}

/// 听选、补全对话一组至少的题数（EN-T-490④）：本课不够时用前面课的题补。
const lessonBankMin = 3;

/// 认读一组至少的题数（EN-T-490④）：本课新词不足时用本课已学过的词复习补齐。
const lessonWordMin = 3;

/// 本课小测只留少量巩固（EN-T-386）：题多时等距抽样，最多 [lessonQuizMax] 道，动手玩为主。
const lessonQuizMax = 6;

List<Question> lessonQuizPick(List<Question> all) {
  if (all.length <= lessonQuizMax) return all;
  return [
    for (var i = 0; i < lessonQuizMax; i++)
      all[i * all.length ~/ lessonQuizMax],
  ];
}

/// 本课小测的候选题（EN-T-392⑨）：不再取「认读」那一批，只从句型与运用里出，
/// 避免小测和认读是同一批题；句型与运用合起来不足 2 道时才退回含认读题，保证小测仍可出现。
List<Question> lessonQuizCandidates(
  List<Question> words,
  List<Question> sentences,
  List<Question> uses,
) {
  final own = [...sentences, ...uses];
  return own.length > 1 ? own : [...words, ...sentences, ...uses];
}

class Lesson {
  const Lesson({required this.number, required this.steps});

  final int number;

  /// 只含有题的步骤，按 认读 → 句型 → 运用 → 本课小测 排列。
  final List<LessonStep> steps;

  String get title => 'Lesson $number';

  List<Question> get questions => [
    for (final s in steps)
      if (s.kind != LessonStepKind.quiz) ...s.level.questions,
  ];
}

/// 旧关卡 id → 步骤的对应，用来兼容已有进度（只升不降）。
bool _oldLevelFeeds(String oldId, LessonStepKind k) => switch (k) {
  LessonStepKind.word => oldId.startsWith('word-'),
  LessonStepKind.sentence => oldId == 'sentence-1',
  LessonStepKind.listen => false,
  LessonStepKind.dialogue => false,
  LessonStepKind.use => oldId == 'use-1',
  LessonStepKind.quiz => false,
};

/// 按课挂接从单元生成课列表；单元没有挂接定义时返回空。
/// [banks] 为 itemType → 题库原文（听选、补全对话）；不传则这两步不出现。
List<Lesson> lessonsOf(Unit unit, {Map<String, String> banks = const {}}) {
  // 课的挂接只来自单元数据的 lessons；数据没有挂接时返回空（不在代码里写死课本内容）。
  final defs = unit.lessons;
  if (defs.isEmpty) return const [];
  final count = defs.length;
  List<Question> byStage(Stage s) => [
    for (final l in unit.levels)
      if (l.stage == s) ...l.questions,
  ];
  final wordQs = byStage(Stage.word);
  final sentenceQs = byStage(Stage.sentence);
  final useQs = byStage(Stage.use);

  final lessons = <Lesson>[];
  // 数据挂接：每个词只归第一次出现的那一课，认词题不跨课重复。
  final claimed = <String>{};
  String wordOf(Question q) => q.id.substring(q.id.indexOf('-') + 1);
  for (var i = 0; i < count; i++) {
    final n = i + 1;
    final d = defs[i];
    bool inKp(Question q) => d.knowledgePoints.contains(q.knowledgePointId);
    final mine = {
      for (final w in d.words)
        if (claimed.add(w)) w,
    };
    final words = [
      for (final q in wordQs)
        if (mine.contains(wordOf(q))) q,
    ];
    // EN-T-490④：本课词大多已在前面课出现、认读不足一组时，用本课自己列的词复习补齐（词仍出自本课）。
    if (words.length < lessonWordMin) {
      final own = d.words.toSet();
      for (final q in wordQs) {
        if (words.length >= lessonWordMin) break;
        if (own.contains(wordOf(q)) && !words.contains(q)) words.add(q);
      }
    }
    final sentences = [
      for (final q in sentenceQs)
        if (inKp(q)) q,
    ];
    final uses = [
      for (final q in useQs)
        if (inKp(q)) q,
    ];
    LessonStep? step(LessonStepKind k, List<Question> qs, double rate) =>
        qs.isEmpty
        ? null
        : LessonStep(
            kind: k,
            level: Level(
              id: 'lesson-$n-${k.name}',
              stage: switch (k) {
                LessonStepKind.word => Stage.word,
                LessonStepKind.sentence => Stage.sentence,
                _ => Stage.use,
              },
              title: 'Lesson $n ${lessonStepLabel(k)}',
              questions: qs,
              passRate: rate,
            ),
          );
    LessonStep? bankStep(LessonStepKind k) {
      final src = banks[lessonBankType(k)];
      if (src == null) return null;
      final (filtered, count) = filterBankByLesson(
        src,
        n,
        max: lessonQuizMax,
        minCount: lessonBankMin,
      );
      if (count == 0) return null;
      return LessonStep(
        kind: k,
        bankSource: filtered,
        bankCount: count,
        level: Level(
          id: 'lesson-$n-${k.name}',
          stage: Stage.use,
          title: 'Lesson $n ${lessonStepLabel(k)}',
          questions: const [],
          passRate: 0.6,
        ),
      );
    }

    final quizQs = lessonQuizPick(lessonQuizCandidates(words, sentences, uses));
    final steps = [
      step(LessonStepKind.word, words, 0.6),
      bankStep(LessonStepKind.listen),
      step(LessonStepKind.sentence, sentences, 0.6),
      bankStep(LessonStepKind.dialogue),
      step(LessonStepKind.use, uses, 0.6),
      // 本课小测：本课全部题目，至少有两步内容时才出现。
      if (quizQs.length > 1) step(LessonStepKind.quiz, quizQs, 0.7),
    ].whereType<LessonStep>().toList();
    lessons.add(Lesson(number: n, steps: steps));
  }
  return lessons;
}

/// 步骤自己的星级（EN-T-694）：只读本步骤关卡的记录，不借旧关星数。灯与「本课完成」只用它。
int lessonStepOwnStars(Progress p, LessonStep step) =>
    p.stars[step.level.id] ?? 0;

/// 本课自己的星级（各步自有星级的最小值），不借旧关星数。
int lessonOwnStars(Progress p, Lesson lesson) {
  if (lesson.steps.isEmpty) return 0;
  var min = 3;
  for (final s in lesson.steps) {
    final v = lessonStepOwnStars(p, s);
    if (v < min) min = v;
  }
  return min;
}

/// 课卡上的星「单局最佳星」存在进度的 stars 表里的键：`lesson-<课号>#best`（随进度一起存取、上传）。
String lessonBestKey(int lessonNumber) => 'lesson-$lessonNumber#best';

/// 记下这一局的得星（与结算页同一算法 [starsForAccuracy]：按首次正确率 0～3 星）；只升不降。
/// 返回是否有变化（要存盘）。
bool recordLessonBest(
  Progress p,
  Lesson lesson,
  int firstTryCorrect,
  int total,
) {
  if (total <= 0) return false;
  final s = starsForAccuracy(firstTryCorrect, total);
  final key = lessonBestKey(lesson.number);
  if (s <= (p.stars[key] ?? 0)) return false;
  p.stars[key] = s;
  return true;
}

/// 课卡显示的星（0～3）：单局最佳星与旧口径（各步取最小）取较大者，旧用户的星只升不降。
/// 掌握程度（完成与否）不看它，只看灯和进度条。
int lessonBestStars(Progress p, Lesson lesson, {Unit? unit}) {
  final best = p.stars[lessonBestKey(lesson.number)] ?? 0;
  final old = lessonStars(p, lesson, unit: unit);
  return (best > old ? best : old).clamp(0, 3);
}

/// 课星级 ＝ 各步星级的最小值（掌握口径，灯、解锁、完成判定用；课卡显示的星用 [lessonBestStars]）。
int lessonStars(Progress p, Lesson lesson, {Unit? unit}) {
  if (lesson.steps.isEmpty) return 0;
  var min = 3;
  for (final s in lesson.steps) {
    final v = lessonStepStars(p, s, unit);
    if (v < min) min = v;
  }
  return min;
}

/// 课进度 ＝ 已达 ≥1★ 的步数 / 步数。
double lessonProgress(Progress p, Lesson lesson, {Unit? unit}) {
  if (lesson.steps.isEmpty) return 0;
  final done = lesson.steps
      .where((s) => lessonStepStars(p, s, unit) > 0)
      .length;
  return done / lesson.steps.length;
}

/// 单元进度 ＝ 各课进度均值。
double unitLessonProgress(Progress p, List<Lesson> lessons, {Unit? unit}) {
  if (lessons.isEmpty) return 0;
  var sum = 0.0;
  for (final l in lessons) {
    sum += lessonProgress(p, l, unit: unit);
  }
  return sum / lessons.length;
}

/// 步骤星级（兼容已有进度，只升不降）：旧关卡（认词关、句型关、运用关）与本步骤有共同题目时，取旧星级。
int lessonStepStars(Progress p, LessonStep step, Unit? unit) {
  var best = p.stars[step.level.id] ?? 0;
  if (unit == null) return best;
  final ids = {for (final q in step.level.questions) q.id};
  for (final old in unit.levels) {
    if (!_oldLevelFeeds(old.id, step.kind)) continue;
    final s = p.stars[old.id] ?? 0;
    if (s > best && old.questions.any((q) => ids.contains(q.id))) best = s;
  }
  return best;
}

/// 步骤是否解锁：课内按步骤顺序，上一步 ≥1★；第 N 课需上一课最后一步 ≥1★。
/// [englishUnlockAll] 打开时全部解锁，不改变星级判定。
bool lessonStepUnlocked(
  Progress p,
  List<Lesson> lessons,
  int lessonIndex,
  int stepIndex, {
  Unit? unit,
  bool firstLessonLocked = false,
  bool unlockAll = englishUnlockAll,
}) {
  if (unlockAll) return true;
  if (lessonIndex == 0 && stepIndex == 0) return !firstLessonLocked;
  if (stepIndex > 0) {
    final prev = lessons[lessonIndex].steps[stepIndex - 1];
    return !firstLessonLocked && lessonStepStars(p, prev, unit) > 0;
  }
  // 本课第一步：往前找最近一个有步骤的课，其最后一步须已通过。
  for (var j = lessonIndex - 1; j >= 0; j--) {
    final steps = lessons[j].steps;
    if (steps.isEmpty) continue;
    return !firstLessonLocked && lessonStepStars(p, steps.last, unit) > 0;
  }
  return !firstLessonLocked;
}

/// 本课学习关是否已学（EN-T-244，依据 docs/product/english-learn-first-design.md 第 3 节）。
/// 有学习记录，或老用户该课已有星级，视为已学。
bool lessonLearned(Progress p, Lesson lesson, {Unit? unit}) {
  if (p.hasLearned(lesson.number)) return true;
  // 灯只认本课自己的事实：不借同单元旧关的星数（EN-T-694）。
  return lessonOwnStars(p, lesson) > 0;
}

/// 练习是否要先去学：该单元有学习内容、本课未学，且未开 LELEXUE_UNLOCK_ALL。
bool lessonNeedsLearnFirst(
  Progress p,
  Lesson lesson, {
  Unit? unit,
  required bool hasLearnContent,
  bool unlockAll = englishUnlockAll,
}) {
  if (unlockAll || !hasLearnContent) return false;
  return !lessonLearned(p, lesson, unit: unit);
}

/// 课站点三盏灯：学、练、闯（EN-T-247，设计 §4）。灯只显示状态，不阻挡进入。
class LessonLights {
  const LessonLights({
    required this.learn,
    required this.practice,
    required this.challenge,
  });

  /// 学：学习关已完成（或老用户该课已有星级）。
  final bool learn;

  /// 练：本课各练习步骤均 ≥1★。
  final bool practice;

  /// 闯：本课对话闯关已通关。
  final bool challenge;

  int get litCount => [learn, practice, challenge].where((e) => e).length;
}

LessonLights lessonLights(Progress p, Lesson lesson, {Unit? unit}) {
  // 走共享统一判定（S-81-b）；事实只来自本课自己的记录。
  final j = judgeLessonLamps(
    LessonLampFacts(
      learned: lessonLearned(p, lesson, unit: unit),
      practiced: lessonOwnStars(p, lesson) > 0,
      dared: p.hasChallenged(lesson.number),
    ),
  );
  return LessonLights(learn: j.learn, practice: j.practice, challenge: j.dare);
}

/// 课页「下一步」（EN-T-455）：学 → 玩一个 → 本课小测，取第一个未完成的。
enum LessonNext { learn, play, quiz, done }

/// 「玩一个」的完成口径：本课任一非小测步骤已有星级。
bool lessonPlayDone(Progress p, Lesson lesson, {Unit? unit}) => lesson.steps
    .any((s) => s.kind != LessonStepKind.quiz && lessonStepOwnStars(p, s) > 0);

/// 小测完成：小测步骤已有星级。
bool lessonQuizDone(Progress p, Lesson lesson, {Unit? unit}) => lesson.steps
    .any((s) => s.kind == LessonStepKind.quiz && lessonStepOwnStars(p, s) > 0);

/// 下一步：无学习内容的单元跳过「学」；无小测的课玩完即 [LessonNext.done]。
LessonNext lessonNext(
  Progress p,
  Lesson lesson, {
  Unit? unit,
  required bool hasLearnContent,
}) {
  if (hasLearnContent && !lessonLearned(p, lesson, unit: unit)) {
    return LessonNext.learn;
  }
  final hasPlay = lesson.steps.any((s) => s.kind != LessonStepKind.quiz);
  if (hasPlay && !lessonPlayDone(p, lesson, unit: unit)) return LessonNext.play;
  final hasQuiz = lesson.steps.any((s) => s.kind == LessonStepKind.quiz);
  if (hasQuiz && !lessonQuizDone(p, lesson, unit: unit)) return LessonNext.quiz;
  return LessonNext.done;
}
