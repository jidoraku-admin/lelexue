// 按课入口页面（MA-43-c）：单元 → 课列表（星级、锁）→ 课页（该课掌握步骤按钮）。
// 数据读取与玩法打开由 entry.dart 注入，本文件只负责目录与筛选展示。
import 'package:material_ui/material_ui.dart';

import '../unlock/island_unlock.dart' show mathUnlockAll;
import '../layout/math_layout.dart';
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
  });

  final int unitNo;
  final LessonSourceReader read;

  /// 经验账本已发放的「知识点|级别」键；每次重绘时重新读取，做完一课回来星级即刷新。
  final Set<String> Function() awardedKeys;
  final LessonStepOpener openStep;
  final bool unlockAll;

  @override
  State<LessonListPage> createState() => _LessonListPageState();
}

class _LessonListPageState extends State<LessonListPage> {
  late final Future<LessonCatalog> _catalog = LessonCatalog.load(
    widget.unitNo,
    widget.read,
  );

  void _openLesson(LessonCatalog catalog, LessonSpec lesson) {
    Navigator.of(context)
        .push(
          MaterialPageRoute(
            builder: (_) => LessonStepsPage(
              lesson: lesson,
              catalog: catalog,
              openStep: widget.openStep,
            ),
          ),
        )
        .then((_) {
          if (mounted) setState(() {});
        });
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

/// 课页：该课的掌握步骤按钮（有题才显示）。
class LessonStepsPage extends StatelessWidget {
  const LessonStepsPage({
    super.key,
    required this.lesson,
    required this.catalog,
    required this.openStep,
  });

  final LessonSpec lesson;
  final LessonCatalog catalog;
  final LessonStepOpener openStep;

  @override
  Widget build(BuildContext context) {
    final steps = catalog.stepsOf(lesson);
    return Scaffold(
      appBar: AppBar(title: Text('第 ${lesson.lessonNo} 课 ${lesson.name}')),
      body: MathContentWidth(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            for (final kind in steps)
              MathEntryCard(
                key: Key('lesson-step-${kind.name}'),
                leading: Icons.play_circle_outline,
                title: kind.label,
                onTap: () =>
                    openStep(lesson, kind, catalog.filtered(lesson, kind)),
              ),
          ],
        ),
      ),
    );
  }
}
