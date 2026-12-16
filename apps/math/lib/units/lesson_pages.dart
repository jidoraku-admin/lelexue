// 按课入口页面（MA-43-c）：单元 → 课列表（星级、锁）→ 课页（该课掌握步骤按钮）。
// 数据读取与玩法打开由 entry.dart 注入，本文件只负责目录与筛选展示。
import 'package:material_ui/material_ui.dart';

import '../unlock/island_unlock.dart' show mathUnlockAll;
import '../layout/math_layout.dart';
import '../learn/learn_data.dart';
import '../learn/learn_page.dart';
import 'lesson_manifest.dart';
import 'lesson_progress.dart';

/// 一课里可能出现的掌握步骤（只显示有题的步骤）。
enum LessonStepKind {
  observe('基础练习（1★）'),
  apply('应用挑战（2★）'),
  build('方块搭建'),
  occlusion('找出被挡住的方块'),
  length('条块搭长度'),
  fraction('分块拼分数'),
  angle('角卡拼搭');

  const LessonStepKind(this.label);
  final String label;
}

/// 读取某单元某步骤的全部题目数据（未筛选）；该单元没有这种步骤或读取失败时返回 null。
typedef LessonSourceReader = Future<String?> Function(
  int unitNo,
  LessonStepKind kind,
);

/// 读取某课的学习数据；没有则返回 null（该课不显示「学」，也不设先学门槛）。
typedef LessonLearnReader = Future<LearnLesson?> Function(LessonSpec lesson);

/// 打开一个步骤：[filteredSource] 已按本课知识点筛选。
typedef LessonStepOpener = void Function(
  LessonSpec lesson,
  LessonStepKind kind,
  String filteredSource,
);

/// 一个单元的题目数据目录：每种步骤的全文与覆盖的知识点。
class LessonCatalog {
  LessonCatalog._(this.unitNo, this._sources, this._kps);

  final int unitNo;
  final Map<LessonStepKind, String> _sources;
  final Map<LessonStepKind, Set<String>> _kps;

  static Future<LessonCatalog> load(int unitNo, LessonSourceReader read) async {
    final sources = <LessonStepKind, String>{};
    final kps = <LessonStepKind, Set<String>>{};
    // 各步骤的数据并行读取；某类数据读不到只隐藏该步骤，不影响其他步骤。
    Future<String?> safeRead(LessonStepKind kind) async {
      try {
        return await read(unitNo, kind);
      } catch (_) {
        return null;
      }
    }

    final raws = await Future.wait([
      for (final kind in LessonStepKind.values) safeRead(kind),
    ]);
    for (final (i, kind) in LessonStepKind.values.indexed) {
      final raw = raws[i];
      if (raw == null) continue;
      try {
        final s = summarizeItems(raw);
        if (s.count == 0) continue;
        sources[kind] = raw;
        kps[kind] = s.kps;
      } catch (_) {
        continue;
      }
    }
    return LessonCatalog._(unitNo, sources, kps);
  }

  /// 有基础练习题的知识点；星级以它为准。
  Set<String> get kpsWithItems => _kps[LessonStepKind.observe] ?? const {};

  /// 本课有题的步骤，按枚举顺序。
  List<LessonStepKind> stepsOf(LessonSpec lesson) => [
    for (final k in LessonStepKind.values)
      if (_kps[k]?.intersection(lesson.kpIds).isNotEmpty ?? false) k,
  ];

  /// 本课某步骤的筛选后数据。
  String filtered(LessonSpec lesson, LessonStepKind kind) =>
      filterItemsByKnowledgePoints(_sources[kind]!, lesson.kpIds);
}

String starText(int stars) => '★' * stars + '☆' * (2 - stars);

/// 单元页：课列表。
class LessonListPage extends StatefulWidget {
  const LessonListPage({
    super.key,
    required this.unitNo,
    required this.read,
    required this.awardedKeys,
    required this.openStep,
    this.unlockAll = mathUnlockAll,
    this.readLearn,
    this.learnedIds,
    this.onLearned,
  });

  final int unitNo;
  final LessonSourceReader read;

  /// 经验账本已发放的「知识点|级别」键；每次重绘时重新读取，做完一课回来星级即刷新。
  final Set<String> Function() awardedKeys;
  final LessonStepOpener openStep;
  final bool unlockAll;

  /// 学习关（MA-46-b）：读取学习数据、已学课、学完回调；为空则不显示「学」。
  final LessonLearnReader? readLearn;
  final Set<String> Function()? learnedIds;
  final void Function(String lessonId)? onLearned;

  @override
  State<LessonListPage> createState() => _LessonListPageState();
}

class _LessonListPageState extends State<LessonListPage> {
  late final Future<LessonCatalog> _catalog = LessonCatalog.load(
    widget.unitNo,
    widget.read,
  );

  Future<void> _openLesson(LessonCatalog catalog, LessonSpec lesson) async {
    LearnLesson? learn;
    try {
      learn = await widget.readLearn?.call(lesson);
    } catch (_) {
      learn = null;
    }
    if (!mounted) return;
    await Navigator.of(context)
        .push(
          MaterialPageRoute(
            builder: (_) => LessonStepsPage(
              lesson: lesson,
              catalog: catalog,
              openStep: widget.openStep,
              learn: learn,
              learnedIds: widget.learnedIds,
              onLearned: widget.onLearned,
              unlockAll: widget.unlockAll,
            ),
          ),
        );
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<LessonCatalog>(
      future: _catalog,
      builder: (context, snap) {
        if (snap.hasError) {
          return const Center(child: Text('题目数据读取失败'));
        }
        final catalog = snap.data;
        if (catalog == null) {
          return const Center(child: CircularProgressIndicator());
        }
        final awarded = widget.awardedKeys();
        int starsOf(LessonSpec l) =>
            lessonStars(l, awarded, kpsWithItems: catalog.kpsWithItems);
        return MathContentWidth(
          child: ListView(
            key: Key('lesson-list-${widget.unitNo}'),
            padding: const EdgeInsets.all(16),
            children: [
              for (final lesson in lessonsOfUnit(widget.unitNo))
                if (catalog.stepsOf(lesson).isNotEmpty)
                  _tile(catalog, lesson, starsOf, awarded),
            ],
          ),
        );
      },
    );
  }

  Widget _tile(
    LessonCatalog catalog,
    LessonSpec lesson,
    int Function(LessonSpec) starsOf,
    Set<String> awarded,
  ) {
    final open = isLessonUnlocked(lesson, starsOf, unlockAll: widget.unlockAll);
    final stars = starsOf(lesson);
    return MathEntryCard(
      key: Key('math-lesson-${lesson.unitNo}-${lesson.lessonNo}'),
      leading: open ? Icons.menu_book : Icons.lock,
      title: '第 ${lesson.lessonNo} 课 ${lesson.name}',
      subtitle: open ? '点开选择练习步骤' : '先拿到上一课的 1★ 再来',
      trailing: open ? starText(stars) : null,
      trailingKey: Key('lesson-stars-${lesson.unitNo}-${lesson.lessonNo}'),
      onTap: () {
        if (!open) {
          ScaffoldMessenger.maybeOf(context)?.showSnackBar(
            const SnackBar(
              key: Key('lesson-locked-toast'),
              content: Text('先拿到上一课的 1★，这一课就开放啦。'),
            ),
          );
          return;
        }
        _openLesson(catalog, lesson);
      },
    );
  }
}

/// 课页：第一项固定为「学」（有学习数据时），其后是该课的掌握步骤按钮（有题才显示）。
/// 首次未学完时练习步骤先提示「先去学」；LELEXUE_UNLOCK_ALL 打开时不拦。
class LessonStepsPage extends StatefulWidget {
  const LessonStepsPage({
    super.key,
    required this.lesson,
    required this.catalog,
    required this.openStep,
    this.learn,
    this.learnedIds,
    this.onLearned,
    this.unlockAll = false,
  });

  final LessonSpec lesson;
  final LessonCatalog catalog;
  final LessonStepOpener openStep;
  final LearnLesson? learn;
  final Set<String> Function()? learnedIds;
  final void Function(String lessonId)? onLearned;
  final bool unlockAll;

  @override
  State<LessonStepsPage> createState() => _LessonStepsPageState();
}

class _LessonStepsPageState extends State<LessonStepsPage> {
  final Set<String> _learnedHere = {};

  String get _id => lessonIdOf(widget.lesson.unitNo, widget.lesson.lessonNo);

  bool get _learned =>
      _learnedHere.contains(_id) ||
      (widget.learnedIds?.call().contains(_id) ?? false);

  void _openLearn() {
    final learn = widget.learn!;
    Navigator.of(context)
        .push(
          MaterialPageRoute(
            builder: (_) => LearnPage(
              lesson: learn,
              title: widget.lesson.name,
              onFinished: () {
                _learnedHere.add(_id);
                widget.onLearned?.call(_id);
              },
            ),
          ),
        )
        .then((_) {
          if (mounted) setState(() {});
        });
  }

  @override
  Widget build(BuildContext context) {
    final lesson = widget.lesson;
    final steps = widget.catalog.stepsOf(lesson);
    final hasLearn = widget.learn != null;
    final gated = hasLearn && !_learned && !widget.unlockAll;
    return Scaffold(
      appBar: AppBar(title: Text('第 ${lesson.lessonNo} 课 ${lesson.name}')),
      body: MathContentWidth(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (hasLearn)
              MathEntryCard(
                key: const Key('lesson-step-learn'),
                leading: Icons.lightbulb_outline,
                title: _learned ? '学（可重看）' : '学：先看一看再练',
                trailing: _learned ? '✓' : null,
                onTap: _openLearn,
              ),
            for (final kind in steps)
              MathEntryCard(
                key: Key('lesson-step-${kind.name}'),
                leading: gated ? Icons.lock_outline : Icons.play_circle_outline,
                title: kind.label,
                subtitle: gated ? '先去学' : null,
                onTap: () {
                  if (gated) {
                    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
                      const SnackBar(
                        key: Key('lesson-learn-first-toast'),
                        content: Text('先去「学」一遍，练习就开放啦。'),
                      ),
                    );
                    return;
                  }
                  _openPractice(kind);
                },
              ),
          ],
        ),
      ),
    );
  }

  void _openPractice(LessonStepKind kind) => widget.openStep(
    widget.lesson,
    kind,
    widget.catalog.filtered(widget.lesson, kind),
  );
}
