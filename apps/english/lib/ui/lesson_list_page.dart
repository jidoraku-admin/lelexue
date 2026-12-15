import 'package:material_ui/material_ui.dart';

import '../data/progress_store.dart';
import '../data/question_type_bank.dart';
import '../data/unit_repository.dart';
import '../domain/lesson_catalog.dart';
import '../domain/progress.dart';
import '../domain/unit.dart';
import 'level_page.dart';
import 'question_type_page.dart';
import 'unit_map_page.dart';

/// 单元 → 课：列出 Lesson 1～3，每课下是该课的掌握步骤按钮（EN-T-233）。
/// 单元 Boss、验收、小游戏等沿用「单元总览」（[UnitMapPage]）。
class LessonListPage extends StatefulWidget {
  const LessonListPage({
    super.key,
    required this.assetPath,
    this.firstLevelLocked = false,
  });

  final String assetPath;
  final bool firstLevelLocked;

  @override
  State<LessonListPage> createState() => _LessonListPageState();
}

class _Loaded {
  const _Loaded(this.unit, this.progress, this.store, this.banks);
  final Map<String, String> banks;
  final Unit unit;
  final Progress progress;
  final ProgressStore store;
}

class _LessonListPageState extends State<LessonListPage> {
  late Future<_Loaded> _future = _load();

  Future<_Loaded> _load() async {
    final unit = await const UnitRepository().load(widget.assetPath);
    final store = ProgressStore(unitCode: unit.code);
    Map<String, String> banks = const {};
    try {
      banks = await const QuestionTypeBankRepository().load(widget.assetPath);
    } catch (_) {}
    return _Loaded(unit, await store.load(), store, banks);
  }

  void _reload() {
    final next = _load();
    setState(() {
      _future = next;
    });
  }

  Future<void> _openBankStep(_Loaded d, int lesson, LessonStep step) async {
    final itemType = lessonStepItemType(step.kind)!;
    final src = filterBankByLesson(d.banks[itemType]!, lesson);
    var saved = false;
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => QuestionTypeRunPage(
          itemType: itemType,
          title: 'Lesson $lesson ${lessonStepLabel(step.kind)}',
          bankSource: src,
          onFinished: (score, total) {
            d.progress.record(step.level.id, starsForScore(score, total));
            d.store.save(d.progress);
            saved = true;
          },
        ),
      ),
    );
    if (saved && mounted) _reload();
  }

  Future<void> _openStep(_Loaded d, LessonStep step) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => LevelPage(
          level: step.level,
          progress: d.progress,
          store: d.store,
          characters: d.unit.characters,
          knowledgePoints: d.unit.knowledgePoints,
          unitAssetPath: widget.assetPath,
        ),
      ),
    );
    if (changed == true) _reload();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_Loaded>(
      future: _future,
      builder: (context, snap) {
        final d = snap.data;
        return Scaffold(
          appBar: AppBar(
            title: Text(d == null ? '' : '${d.unit.code} ${d.unit.title}'),
            actions: [
              TextButton(
                key: const ValueKey<String>('open-unit-overview'),
                onPressed: () async {
                  await Navigator.of(context).push<void>(
                    MaterialPageRoute(
                      builder: (_) => UnitMapPage(
                        assetPath: widget.assetPath,
                        firstLevelLocked: widget.firstLevelLocked,
                      ),
                    ),
                  );
                  if (mounted) _reload();
                },
                child: const Text('单元总览'),
              ),
            ],
          ),
          body: _body(snap, d),
        );
      },
    );
  }

  Widget _body(AsyncSnapshot<_Loaded> snap, _Loaded? d) {
    if (snap.hasError) return Center(child: Text('加载失败：${snap.error}'));
    if (d == null) return const Center(child: CircularProgressIndicator());
    final lessons = lessonsOf(d.unit, bankSteps: bankStepsOf(d.banks));
    if (lessons.isEmpty) {
      // 该单元没有按课挂接：直接用单元总览。
      return UnitMapPage(
        assetPath: widget.assetPath,
        firstLevelLocked: widget.firstLevelLocked,
      );
    }
    final pct = (unitLessonProgress(d.progress, lessons, unit: d.unit) * 100)
        .round();
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('单元进度 $pct%', key: const ValueKey<String>('unit-progress')),
        const SizedBox(height: 8),
        for (var i = 0; i < lessons.length; i++) _lessonCard(d, lessons, i),
      ],
    );
  }

  Widget _lessonCard(_Loaded d, List<Lesson> lessons, int i) {
    final lesson = lessons[i];
    final stars = lessonStars(d.progress, lesson, unit: d.unit);
    return Card(
      key: ValueKey<String>('lesson-${lesson.number}'),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  lesson.title,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const Spacer(),
                for (var s = 1; s <= 3; s++)
                  Icon(
                    Icons.star,
                    size: 18,
                    color: s <= stars ? Colors.amber : Colors.grey.shade300,
                  ),
              ],
            ),
            const SizedBox(height: 8),
            if (lesson.steps.isEmpty)
              const Text('本课题目待补充')
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (var j = 0; j < lesson.steps.length; j++)
                    _stepButton(d, lessons, i, j),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _stepButton(_Loaded d, List<Lesson> lessons, int i, int j) {
    final step = lessons[i].steps[j];
    final unlocked = lessonStepUnlocked(
      d.progress,
      lessons,
      i,
      j,
      unit: d.unit,
      firstLessonLocked: widget.firstLevelLocked,
    );
    final done = lessonStepStars(d.progress, step, d.unit) > 0;
    return FilledButton.tonalIcon(
      key: ValueKey<String>('step-${lessons[i].number}-${step.kind.name}'),
      icon: Icon(
        !unlocked ? Icons.lock : (done ? Icons.check_circle : Icons.play_arrow),
      ),
      label: Text(lessonStepLabel(step.kind)),
      onPressed: !unlocked
          ? null
          : (lessonStepItemType(step.kind) != null
                ? () => _openBankStep(d, lessons[i].number, step)
                : () => _openStep(d, step)),
    );
  }
}
