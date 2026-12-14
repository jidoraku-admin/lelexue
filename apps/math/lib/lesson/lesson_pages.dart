// 按课入口（MA-43-c）：单元页列出课，课页列出该课的掌握步骤按钮。
// 星级由已有的按知识点发放记录推出（旧进度自动兼容）；`LELEXUE_UNLOCK_ALL` 打开时所有课开放。
import 'package:material_ui/material_ui.dart';

import '../mastery/mastery_tracker.dart';
import '../unit01/items_loader.dart';
import '../unit01/unit01_loader.dart';
import '../units/lesson_manifest.dart';
import '../units/unit_manifest.dart';

/// 单元页：该单元的课列表（课名、星级、锁）。
class UnitLessonsPage extends StatelessWidget {
  const UnitLessonsPage({
    super.key,
    required this.unitNo,
    required this.awarded,
    required this.changes,
    required this.unlockAll,
    required this.onOpenLesson,
    required this.onOpenWholeUnit,
    this.actions = const [],
  });

  final List<Widget> actions;

  final int unitNo;

  /// 当前已发放的 `知识点|级别` 集合。
  final Set<String> Function() awarded;

  /// 进度变化通知（获得经验后刷新星级）。
  final Listenable changes;
  final bool unlockAll;
  final void Function(LessonSpec lesson) onOpenLesson;

  /// 整单元连续练习（保留原有整单元玩法，题目不按课筛选）。
  final VoidCallback onOpenWholeUnit;

  @override
  Widget build(BuildContext context) {
    final spec = unitSpecFor(unitNo)!;
    return Scaffold(
      appBar: AppBar(
        title: Text('${mathUnitLabel(unitNo)} ${spec.title}'),
        actions: actions,
      ),
      body: ListenableBuilder(
        listenable: changes,
        builder: (context, _) {
          final got = awarded();
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(spec.guideOpening),
              const SizedBox(height: 12),
              OutlinedButton(
                key: const Key('unit-whole'),
                onPressed: onOpenWholeUnit,
                child: const Text('整单元连续练习'),
              ),
              const SizedBox(height: 12),
              for (final l in lessonsOfUnit(unitNo)) ...[
                _LessonTile(
                  lesson: l,
                  stars: lessonStars(l, got),
                  open: lessonUnlocked(l, got, unlockAll: unlockAll),
                  onTap: () => onOpenLesson(l),
                ),
                const SizedBox(height: 8),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _LessonTile extends StatelessWidget {
  const _LessonTile({
    required this.lesson,
    required this.stars,
    required this.open,
    required this.onTap,
  });

  final LessonSpec lesson;
  final int stars;
  final bool open;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final starText = '★' * stars + '☆' * (3 - stars);
    return ElevatedButton(
      key: Key('lesson-${lesson.id}'),
      onPressed: open ? onTap : null,
      child: Row(
        children: [
          Icon(open ? Icons.menu_book : Icons.lock),
          const SizedBox(width: 8),
          Expanded(child: Text('第 ${lesson.no} 课 ${lesson.name}')),
          Text(starText, key: Key('lesson-stars-${lesson.id}')),
        ],
      ),
    );
  }
}

/// 课页：该课有题的掌握步骤按钮。步骤是否出现由题库数据决定（有题才显示）。
class LessonPage extends StatefulWidget {
  const LessonPage({
    super.key,
    required this.lesson,
    required this.awarded,
    required this.changes,
    required this.loadAsset,
    this.loadUnit01Source,
    required this.onOpenObserve,
    required this.onOpenApply,
    required this.onOpenBuild,
  });

  final LessonSpec lesson;
  final Set<String> Function() awarded;
  final Listenable changes;

  /// 按资源路径读取题库数据（用于判断各步骤是否有题）。
  final Future<String> Function(String dataFile) loadAsset;

  /// 第 1 单元观察选择题的注入读取方式（hub 包路径）。
  final Future<String> Function()? loadUnit01Source;
  final VoidCallback onOpenObserve;
  final VoidCallback onOpenApply;
  final void Function(BuildStep step) onOpenBuild;

  @override
  State<LessonPage> createState() => _LessonPageState();
}

class _LessonPageState extends State<LessonPage> {
  late final Future<({int observe, int apply})> _counts = _load();

  Future<({int observe, int apply})> _load() async {
    final spec = unitSpecFor(widget.lesson.unitNo)!;
    final ids = lessonKpIds(widget.lesson);
    final l1 = widget.lesson.unitNo;
    Future<int> count(Future<String> Function() read) async {
      try {
        final items = parseUnit01Items(
          await read(),
          allowedGames: spec.allowedGames,
        );
        return items.where((i) => ids.contains(i.id)).length;
      } catch (_) {
        return 0;
      }
    }

    final observe = await count(
      (l1 == 1 ? widget.loadUnit01Source : null) ??
          () => widget.loadAsset(spec.dataFile!),
    );
    final applyFile = spec.applyDataFile;
    final apply = applyFile == null
        ? 0
        : await count(() => widget.loadAsset(applyFile));
    return (observe: observe, apply: apply);
  }

  @override
  Widget build(BuildContext context) {
    final l = widget.lesson;
    return Scaffold(
      appBar: AppBar(title: Text('第 ${l.no} 课 ${l.name}')),
      body: FutureBuilder(
        future: _counts,
        builder: (context, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final c = snap.data!;
          return ListenableBuilder(
            listenable: widget.changes,
            builder: (context, _) {
              final stars = lessonStars(l, widget.awarded());
              final hasAny =
                  c.observe > 0 || c.apply > 0 || l.buildSteps.isNotEmpty;
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Text(
                    '本课星级：${'★' * stars}${'☆' * (3 - stars)}',
                    key: const Key('lesson-page-stars'),
                  ),
                  const SizedBox(height: 12),
                  if (!hasAny)
                    const Text(
                      '这一课的题目正在补充中，先去别的课看看吧。',
                      key: Key('lesson-empty'),
                    ),
                  if (c.observe > 0)
                    _step(
                      const Key('step-observe'),
                      '观察选择（${c.observe} 题）',
                      widget.onOpenObserve,
                    ),
                  if (c.apply > 0)
                    _step(
                      const Key('step-apply'),
                      '应用题（2★，${c.apply} 题）',
                      widget.onOpenApply,
                    ),
                  for (final b in l.buildSteps)
                    _step(
                      Key('step-build-${b.name}'),
                      buildStepName(b),
                      () => widget.onOpenBuild(b),
                    ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  Widget _step(Key key, String text, VoidCallback onTap) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: ElevatedButton(key: key, onPressed: onTap, child: Text(text)),
  );
}

/// 课内题目页：观察选择或应用题，题目按课筛选。
class LessonPlayPage extends StatelessWidget {
  const LessonPlayPage({
    super.key,
    required this.lesson,
    required this.apply,
    required this.loadAsset,
    this.loadUnit01Source,
    this.onMasteryDrafts,
  });

  final LessonSpec lesson;
  final bool apply;
  final Future<String> Function(String dataFile) loadAsset;
  final Future<String> Function()? loadUnit01Source;
  final void Function(List<MasteryDraft> drafts)? onMasteryDrafts;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          '第 ${lesson.no} 课 ${lesson.name}'
          '${apply ? '·应用题' : '·观察选择'}',
        ),
      ),
      body: Unit01Loader(
        unitNo: lesson.unitNo,
        loadSource: apply || lesson.unitNo != 1 ? null : loadUnit01Source,
        loadAsset: loadAsset,
        knowledgePoints: lessonKpIds(lesson),
        applyOnly: apply,
        onMasteryDrafts: onMasteryDrafts,
      ),
    );
  }
}
