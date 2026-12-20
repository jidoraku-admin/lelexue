import 'package:material_ui/material_ui.dart';

import '../data/progress_store.dart';
import '../data/question_type_bank.dart';
import '../data/speech_player.dart';
import '../data/unit_repository.dart';
import '../data/english_assets.dart';
import '../domain/learn_content.dart';
import '../domain/learn_script.dart';
import '../domain/lesson_catalog.dart';
import '../domain/lesson_challenge.dart';
import '../domain/progress.dart';
import '../domain/unit.dart';
import 'learn_cards_page.dart';
import 'learn_flow_page.dart';
import 'knowledge_album_page.dart';
import 'lesson_challenge_page.dart';
import 'level_page.dart';
import 'question_router.dart';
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
  const _Loaded(
    this.unit,
    this.progress,
    this.store,
    this.banks, [
    this.scripts = const {},
  ]);
  final Map<int, LessonScript> scripts;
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
    await loadLearnContent(unit.code);
    final banks = await const QuestionTypeBankRepository().load(
      widget.assetPath,
    );
    var scripts = const <int, LessonScript>{};
    final asset = learnScriptAsset(unit.code);
    if (asset != null) {
      try {
        scripts = parseLearnScripts(await englishBundle.loadString(asset));
      } catch (_) {}
    }
    return _Loaded(unit, await store.load(), store, banks, scripts);
  }

  void _reload() {
    final next = _load();
    setState(() {
      _future = next;
    });
  }

  /// 回链落点：取该类型第一屏，找不到回首屏。
  int _screenIndexOf(LessonScript s, LearnScreenType? t) {
    if (t == null) return 0;
    final i = s.screens.indexWhere((e) => e.type == t);
    return i < 0 ? 0 : i;
  }

  /// 打开本课学习关；点「学完了」后记录课号并刷新。
  Future<void> _openLearn(
    _Loaded d,
    Lesson lesson, {
    LearnScreenType? startAt,
  }) async {
    final content = learnContentForUnit(d.unit.code);
    if (content == null) return;
    Future<void> done() async {
      d.progress.markLearned(lesson.number);
      await d.store.save(d.progress);
    }

    // 有分屏学习数据的单元走学习关播放；没有就退回讲解卡。
    LessonScript? script;
    final asset = learnScriptAsset(d.unit.code);
    if (asset != null) {
      try {
        script = parseLearnScripts(
          await englishBundle.loadString(asset),
        )[lesson.number];
      } catch (_) {
        script = null;
      }
    }
    if (!mounted) return;
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => script != null
            ? LearnFlowPage(
                script: script,
                onComplete: done,
                initialScreen: _screenIndexOf(script, startAt),
              )
            : LearnCardsPage(content: content, onComplete: done),
      ),
    );
    if (mounted) _reload();
  }

  /// 打开本课对话闯关；通关记录课号并刷新（点亮「闯」灯）。
  Future<void> _openChallenge(_Loaded d, LessonChallenge c) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => LessonChallengePage(
          challenge: c,
          onComplete: () async {
            d.progress.markChallenged(c.lessonNumber);
            await d.store.save(d.progress);
          },
        ),
      ),
    );
    if (mounted) _reload();
  }

  List<KnowledgeCard> _albumCards(_Loaded d) {
    final lessons = lessonsOf(d.unit, banks: d.banks);
    return [
      for (final l in lessons)
        if (d.scripts[l.number] != null)
          KnowledgeCard(
            lessonNumber: l.number,
            keyPoints: d.scripts[l.number]!.keyPoints,
            learned: lessonLearned(d.progress, l, unit: d.unit),
          ),
    ];
  }

  String _albumLabel(_Loaded d) {
    final cards = _albumCards(d);
    final star = knowledgeAlbumComplete(cards) ? ' ★' : '';
    return '卡册 ${knowledgeCardsCollected(cards)}/${cards.length}$star';
  }

  Future<void> _openAlbum(_Loaded d) => Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (_) => KnowledgeAlbumPage(
        unitTitle: '${d.unit.code} ${d.unit.title}',
        cards: _albumCards(d),
      ),
    ),
  );

  Future<void> _openStep(_Loaded d, Lesson lesson, LessonStep step) async {
    if (lessonNeedsLearnFirst(
      d.progress,
      lesson,
      unit: d.unit,
      hasLearnContent: learnContentForUnit(d.unit.code) != null,
    )) {
      // 首次进课先学（设计 §3）：先开学习关，学完再点练习。
      await _openLearn(d, lesson);
      return;
    }
    if (step.isBank) {
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => _BankStepPage(
            step: step,
            onFinished: (score, total) async {
              d.progress.record(step.level.id, bankStepStars(score, total));
              await d.store.save(d.progress);
            },
          ),
        ),
      );
      if (mounted) _reload();
      return;
    }
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => LevelPage(
          level: step.level,
          progress: d.progress,
          store: d.store,
          characters: d.unit.characters,
          knowledgePoints: d.unit.knowledgePoints,
          unitAssetPath: widget.assetPath,
          onGoLearn: learnContentForUnit(d.unit.code) == null
              ? null
              : () => _openLearn(d, lesson),
          // 词题回单词屏，句型与运用题回句型屏（设计 §3）。
          onBackToLearn: (stage) => _openLearn(
            d,
            lesson,
            startAt: stage == Stage.word
                ? LearnScreenType.vocab
                : LearnScreenType.pattern,
          ),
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
              if (d != null && d.scripts.isNotEmpty)
                TextButton(
                  key: const ValueKey<String>('open-knowledge-album'),
                  onPressed: () => _openAlbum(d),
                  child: Text(_albumLabel(d)),
                ),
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
    final lessons = lessonsOf(d.unit, banks: d.banks);
    if (lessons.isEmpty) {
      // 该单元没有按课挂接：直接用单元总览。
      return UnitMapPage(
        assetPath: widget.assetPath,
        firstLevelLocked: widget.firstLevelLocked,
      );
    }
    final pct = (unitLessonProgress(d.progress, lessons, unit: d.unit) * 100)
        .round();
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 840),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              '单元进度 $pct%',
              key: const ValueKey<String>('unit-progress'),
              style: const TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 8),
            for (var i = 0; i < lessons.length; i++) _lessonCard(d, lessons, i),
          ],
        ),
      ),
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
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontSize: 18),
                ),
                const SizedBox(width: 12),
                _lights(lesson, lessonLights(d.progress, lesson, unit: d.unit)),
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
            if (learnContentForUnit(d.unit.code) != null) ...[
              FilledButton.icon(
                key: ValueKey<String>('learn-${lesson.number}'),
                icon: Icon(
                  lessonLearned(d.progress, lesson, unit: d.unit)
                      ? Icons.check_circle
                      : Icons.menu_book,
                ),
                label: const Text('学'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size(120, 48),
                  textStyle: const TextStyle(fontSize: 16),
                ),
                onPressed: () => _openLearn(d, lesson),
              ),
              const SizedBox(height: 8),
            ],
            if (lessonChallengeFor(d.unit.code, lesson.number)
                case final c?) ...[
              FilledButton.icon(
                key: ValueKey<String>('challenge-${lesson.number}'),
                icon: Icon(
                  d.progress.hasChallenged(lesson.number)
                      ? Icons.check_circle
                      : Icons.forum,
                ),
                label: const Text('闯'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size(120, 48),
                  textStyle: const TextStyle(fontSize: 16),
                ),
                onPressed: () => _openChallenge(d, c),
              ),
              const SizedBox(height: 8),
            ],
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

  /// 三盏灯（学、练、闯）：亮灯用图标与文字区分，不只靠颜色，静态不闪烁（0043）。
  Widget _lights(Lesson lesson, LessonLights l) {
    Widget lamp(String name, bool on) => Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            on ? Icons.lightbulb : Icons.lightbulb_outline,
            size: 18,
            color: on ? Colors.amber.shade700 : Colors.grey,
          ),
          const SizedBox(width: 2),
          Text(name, style: const TextStyle(fontSize: 13)),
        ],
      ),
    );
    return Row(
      key: ValueKey<String>('lights-${lesson.number}'),
      children: [
        lamp('学', l.learn),
        lamp('练', l.practice),
        lamp('闯', l.challenge),
      ],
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
      style: FilledButton.styleFrom(
        minimumSize: const Size(120, 48),
        textStyle: const TextStyle(fontSize: 16),
      ),
      onPressed: unlocked ? () => _openStep(d, lessons[i], step) : null,
    );
  }
}

/// 听选、补全对话步骤的作答页：题目只含本课题，作答完成后回写本步骤星级。
class _BankStepPage extends StatefulWidget {
  const _BankStepPage({required this.step, required this.onFinished});
  final LessonStep step;
  final Future<void> Function(int score, int total) onFinished;

  @override
  State<_BankStepPage> createState() => _BankStepPageState();
}

class _BankStepPageState extends State<_BankStepPage> {
  final SpeechPlayer _speech = SpeechPlayer();

  @override
  void dispose() {
    _speech.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final type = lessonBankType(widget.step.kind)!;
    Widget? page;
    try {
      page = buildQuestionPage(
        type,
        widget.step.bankSource!,
        onFinished: (s, t) => widget.onFinished(s, t),
        onSpeak: (audioKey, rate) => _speech.speak(audioKey),
      );
    } catch (_) {
      page = null;
    }
    return Scaffold(
      appBar: AppBar(title: Text(widget.step.level.title)),
      body: SafeArea(child: page ?? const Center(child: Text('这类题暂时打不开'))),
    );
  }
}
