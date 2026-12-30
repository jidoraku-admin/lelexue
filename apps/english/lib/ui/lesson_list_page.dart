import '../domain/lesson_point_summary.dart';
import 'english_settlement.dart' show GameOutcome;
import '../domain/kp_codes.dart';

import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:shared/feedback/learning_location.dart';
import 'package:shared/progress/lesson_lamps.dart';
import 'package:shared/story_film/story_film_all.dart';
import 'package:shared/widgets/widgets.dart';

import '../data/lesson_play_probe.dart';
import '../data/progress_store.dart';
import '../data/question_type_bank.dart';
import '../data/speech_player.dart';
import '../data/unit_repository.dart';
import '../data/english_assets.dart';
import '../data/english_edition.dart';
import '../domain/learn_content.dart';
import '../domain/learn_script.dart';
import '../domain/lesson_catalog.dart';
import '../domain/lesson_play.dart';
import '../domain/progress.dart';
import '../domain/unit.dart';
import '../domain/unlock_all.dart';
import 'explain_page.dart';
import 'learn_cards_page.dart';
import 'learn_flow_page.dart';
import 'knowledge_album_page.dart';
import 'lesson_play_games.dart';
import 'lesson_practice_page.dart';
import 'level_page.dart';
import 'pep_extras_page.dart';
import 'question_router.dart';
import 'story_film_page.dart';
import 'unit_map_page.dart';
import 'unit_sentences_page.dart';

/// 单元 → 课：列出 Lesson 1～3，每课下是该课的掌握步骤按钮（EN-T-233）。
/// 单元 Boss、验收、小游戏等沿用「单元总览」（[UnitMapPage]）。
class LessonListPage extends StatefulWidget {
  const LessonListPage({
    super.key,
    required this.assetPath,
    this.firstLevelLocked = false,
    this.storyFilmBackendFactory,
  });

  final String assetPath;
  final bool firstLevelLocked;

  /// 测试用：替换故事片播放后端；为空走 video_player。
  final StoryFilmBackendFactory? storyFilmBackendFactory;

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
    this.play = const {},
    this.unavailable = const {},
    this.stepGames = const {},
    this.stepGamesByLesson = const {},
    this.maxGames = 2,
    this.activities = const <String>{},
  ]);
  final Set<String> unavailable;

  /// 步骤种类 → 代替题目页的玩法编号（lesson_play.json 的 stepGames）。
  final Map<String, String> stepGames;

  /// 某课单独指定的步骤玩法（stepGamesByLesson）。
  final Map<int, Map<String, String>> stepGamesByLesson;

  /// 课页每课最多显示的动手游戏数（EN-T-513 减入口）。
  final int maxGames;

  /// 课本活动（EN-T-511）：不计入每课游戏上限。
  final Set<String> activities;
  final Map<int, LessonScript> scripts;
  final Map<int, List<String>> play;
  final Map<String, String> banks;
  final Unit unit;
  final Progress progress;
  final ProgressStore store;
}

class _LessonListPageState extends State<LessonListPage> {
  late Future<_Loaded> _future = _load();

  // 课内玩法页顶部「学练闯」胶囊的登记（共用 LessonPhaseTabs）。
  // 英语目前没有闯关：「闯」不存在，点了提示没有。
  LessonPhaseNav? _phaseNav;
  _Loaded? _navD;
  Lesson? _navLesson;

  void _markActive(_Loaded d, Lesson lesson) {
    _navD = d;
    _navLesson = lesson;
  }

  LessonLampState _navStates() {
    final d = _navD;
    final lesson = _navLesson;
    if (d == null || lesson == null) {
      return judgeLessonLamps(
        const LessonLampFacts(learned: false, practiced: false, dared: false),
      );
    }
    return judgeLessonLamps(
      LessonLampFacts(
        learned: lessonLearned(d.progress, lesson, unit: d.unit),
        practiced: lessonOwnStars(d.progress, lesson) > 0,
        dared: false,
        hasLearn: learnContentForUnit(d.unit.code) != null,
        hasDare: false,
      ),
    );
  }

  void _navOpen(LessonLampSlot slot) {
    final d = _navD;
    final lesson = _navLesson;
    if (!mounted || d == null || lesson == null) return;
    switch (slot) {
      case LessonLampSlot.learn:
        _openLearn(d, lesson);
      case LessonLampSlot.practice:
        _openPractice(d, lesson);
      case LessonLampSlot.dare:
        break;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_phaseNav == null) {
      final route = ModalRoute.of(context);
      _phaseNav = LessonPhaseNav(
        states: _navStates,
        open: _navOpen,
        unlockAll: englishUnlockAll,
        route: route,
        // 课列表被玩法页盖住时才生效。
        enabled: () => _navLesson != null && !(route?.isCurrent ?? true),
      );
      LessonPhaseNav.install(_phaseNav!);
    }
  }

  @override
  void dispose() {
    if (_phaseNav != null) LessonPhaseNav.remove(_phaseNav!);
    _rev.dispose();
    super.dispose();
  }

  Future<_Loaded> _load() async {
    final unit = await const UnitRepository().load(widget.assetPath);
    // 当前学习位置（反馈入口据此补单元、课）。
    LearningLocation.enterUnit('english', unit.code);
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
    var play = const <int, List<String>>{};
    var stepGames = const <String, String>{};
    var byLesson = const <int, Map<String, String>>{};
    var maxGames = 2;
    final activities = <String>{};
    try {
      final src = await englishBundle.loadString(
        englishVolumeFile(
          'assets/data/lesson_play.json',
          'data',
          'lesson_play.json',
        ),
      );
      play = parseLessonPlay(src);
      // 只在本单元出现的活动（EN-T-511）：并进本课的玩法清单。
      final unitKey = widget.assetPath
          .substring(widget.assetPath.lastIndexOf('/') + 1)
          .replaceAll('.json', '');
      parseLessonPlayForUnit(src, unitKey).forEach((n, ids) {
        activities.addAll(ids);
        play = {
          ...play,
          n: [
            ...?play[n],
            ...ids.where((i) => !(play[n] ?? const []).contains(i)),
          ],
        };
      });
      stepGames = parseLessonStepGames(src);
      byLesson = parseLessonStepGamesByLesson(src);
      maxGames = parseLessonMaxGames(src);
    } catch (_) {}
    final unavailable = await unavailableLessonGames(widget.assetPath, [
      for (final ids in play.values) ...ids,
      ...stepGames.values,
      for (final m in byLesson.values) ...m.values,
    ]);
    return _Loaded(
      unit,
      await store.load(),
      store,
      banks,
      scripts,
      play,
      unavailable,
      stepGames,
      byLesson,
      maxGames,
      activities,
    );
  }

  void _enterLesson(_Loaded d, Lesson lesson) =>
      LearningLocation.enterLesson('english', d.unit.code, '${lesson.number}');

  void _reload() {
    final next = _load();
    setState(() {
      _future = next;
    });
    _rev.value++;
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
    _enterLesson(d, lesson);
    _markActive(d, lesson);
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
    // 讲解（EN-T-322）：从头学才先看讲解；答错回链、补学跳到指定屏时不重复。
    if (startAt == null) {
      final explain = await loadExplainLesson(d.unit.code, lesson.number);
      if (!mounted) return;
      if (explain != null) {
        await Navigator.of(context).push<bool>(
          MaterialPageRoute(
            builder: (_) => ExplainPage(
              lesson: explain,
              backendFactory: widget.storyFilmBackendFactory,
            ),
          ),
        );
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
                title: '${d.unit.code} · ${lesson.title}',
                unitLessons: [
                  for (final l in lessonsOf(d.unit, banks: d.banks))
                    LearnSideLesson(
                      l.title,
                      lessonLearned(d.progress, l, unit: d.unit),
                    ),
                ],
                currentLesson: lessonsOf(
                  d.unit,
                  banks: d.banks,
                ).indexWhere((l) => l.number == lesson.number),
              )
            : LearnCardsPage(content: content, onComplete: done),
      ),
    );
    if (mounted) _reload();
  }

  /// 看故事：看完或跳过都进第一课；中途返回或加载失败（退回开场故事）不进。
  Future<void> _openStoryFilm(_Loaded d, StoryFilm film) async {
    final go = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => widget.storyFilmBackendFactory == null
            ? StoryFilmPage(film: film, assetPath: widget.assetPath)
            : StoryFilmPage(
                film: film,
                assetPath: widget.assetPath,
                backendFactory: widget.storyFilmBackendFactory!,
              ),
      ),
    );
    if (go != true || !mounted) return;
    final lessons = lessonsOf(d.unit, banks: d.banks);
    if (lessons.isEmpty || learnContentForUnit(d.unit.code) == null) return;
    await _openLearn(d, lessons.first);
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

  /// 练一练（EN-T-494）：认读、听选、补全对话、本课小测里有动手玩法的步骤，并成一个入口。
  List<PracticeStage> _practiceStages(_Loaded d, Lesson lesson) =>
      practiceStagesOf(
        lesson,
        stepGames: d.stepGames,
        stepGamesByLesson: d.stepGamesByLesson,
        unavailable: d.unavailable,
      );

  Future<void> _openPractice(
    _Loaded d,
    Lesson lesson, {
    bool resume = true,
  }) async {
    _enterLesson(d, lesson);
    _markActive(d, lesson);
    if (lessonNeedsLearnFirst(
      d.progress,
      lesson,
      unit: d.unit,
      hasLearnContent: learnContentForUnit(d.unit.code) != null,
    )) {
      await _openLearn(d, lesson);
      return;
    }
    final stages = _practiceStages(d, lesson);
    if (stages.isEmpty) return;
    // 从第一关没玩过的地方接着玩；全玩过就从头来。
    var start = stages.indexWhere(
      (s) => lessonStepStars(d.progress, s.step, d.unit) == 0,
    );
    if (!resume || start < 0) start = 0;
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => LessonPracticePage(
          assetPath: widget.assetPath,
          lesson: lesson.number,
          stages: stages,
          startAt: start,
          summarize: (outcomes) async {
            final codes = await (_kpCodes ??= KpCodes.load(englishBundle));
            final digits = RegExp(r'\d+').firstMatch(d.unit.code)?.group(0);
            return lessonPointSummary(
              [for (final o in outcomes) o.items],
              codes,
              unitNo: 'u${(digits ?? '1').padLeft(2, '0')}',
            );
          },
          onStage: (stage, o) async {
            // 首答正确率 ≥80% 才给 1★（EN-T-804，不再「玩完即 1★」）；不到的标「还需再练」，不卡死。
            final stars = bankStepStars(o.firstTryCorrect, o.total);
            // 同一课里用同一个玩法的几个步骤（第 1 课认读、听选）一起记。
            var changed = false;
            for (final st in stage.allSteps) {
              if (stars > lessonStepStars(d.progress, st, d.unit)) {
                d.progress.record(st.level.id, stars);
                changed = true;
              }
              if (!d.progress.tried.contains(st.level.id)) {
                d.progress.markTried(st.level.id);
                changed = true;
              }
            }
            // 每个词/句的首答按知识点记下，达到 2★ 的点登记间隔复习（EN-T-802）。
            final recorded = await _recordItems(d, stage, o);
            if (changed || recorded) await d.store.save(d.progress);
          },
        ),
      ),
    );
    if (mounted) _reload();
  }

  static Future<KpCodes>? _kpCodes;

  Future<bool> _recordItems(
    _Loaded d,
    PracticeStage stage,
    GameOutcome o,
  ) async {
    if (o.items.isEmpty) return false;
    final codes = await (_kpCodes ??= KpCodes.load(englishBundle));
    final digits = RegExp(r'\d+').firstMatch(d.unit.code)?.group(0);
    if (digits == null) return false;
    return d.progress.recordGameItems(
          o.items,
          codes,
          unitNo: 'u${digits.padLeft(2, '0')}',
          levelId: stage.step.level.id,
          now: DateTime.now(),
        ) >
        0;
  }

  Future<void> _openStep(_Loaded d, Lesson lesson, LessonStep step) async {
    _enterLesson(d, lesson);
    _markActive(d, lesson);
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
    final gameId =
        d.stepGamesByLesson[lesson.number]?[step.kind.name] ??
        d.stepGames[step.kind.name];
    final build = gameId == null ? null : lessonStepGameBuilders[gameId];
    if (build != null && !d.unavailable.contains(gameId)) {
      // 练步骤改成动手玩法（EN-T-469）：玩到结算页，按首次答对率回写本步骤星级。
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) =>
              build(widget.assetPath, lesson.number, (score, total) async {
                // 首答正确率 ≥80% 才给 1★（EN-T-804）；不到的标「还需再练」。
                final stars = bankStepStars(score, total);
                var changed = false;
                if (stars > lessonStepStars(d.progress, step, d.unit)) {
                  d.progress.record(step.level.id, stars);
                  changed = true;
                }
                if (!d.progress.tried.contains(step.level.id)) {
                  d.progress.markTried(step.level.id);
                  changed = true;
                }
                if (changed) await d.store.save(d.progress);
              }),
        ),
      );
      if (mounted) _reload();
      return;
    }
    if (step.isBank) {
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => BankStepPage(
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
          ),
          body: _body(snap, d),
        );
      },
    );
  }

  Widget _body(AsyncSnapshot<_Loaded> snap, _Loaded? d) {
    if (snap.hasError) {
      return LxEmptyState(
        message: '这一单元暂时打不开，请稍后再试',
        actionLabel: '重试',
        onAction: _reload,
      );
    }
    if (d == null) {
      return const _DelayedSkeletons();
    }
    final lessons = lessonsOf(d.unit, banks: d.banks);
    if (lessons.isEmpty) {
      // 该单元没有按课挂接：直接用单元总览。
      return UnitMapPage(
        assetPath: widget.assetPath,
        firstLevelLocked: widget.firstLevelLocked,
      );
    }
    _scrollToCurrentLesson(d, lessons);
    final unitNo = int.tryParse(d.unit.code.replaceAll(RegExp(r'\D'), '')) ?? 1;
    final done = lessons.where((l) => _lessonDone(d, l)).length;
    final bg = SceneAssets.unit(
      'english',
      unitNo,
      alignment: const Alignment(0.75, 0.9),
    );
    const ink = Color(0xFF0F3D2E);
    // 单元页只放课：横幅 → 课卡；故事、卡册等入口做成课后的小 chip（共用模板 UnitPageLayout）。
    final banner = SceneBanner(
      key: const Key('unit-banner'),
      minHeight: 190,
      colors: LxColors.gradientOf('english'),
      title: d.unit.title,
      subtitle: '已完成 $done / ${lessons.length} 课',
      titleKey: const Key('unit-banner-title'),
      background: bg,
      textBackdrop: bg == null ? null : const Color(0xCCFFFFFF),
      titleColor: bg == null ? Colors.white : ink,
      subtitleColor: bg == null ? Colors.white : ink,
      character:
          SceneAssets.character('en_frog_happy') ??
          const Mascot(MascotPose.cheer, size: 120),
      characterSize: 120,
    );
    final chips = _entryChips(d);
    final tiles = [
      for (var i = 0; i < lessons.length; i++) _lessonTile(d, lessons, i),
    ];
    return LayoutBuilder(
      builder: (context, box) {
        final wide = box.maxWidth >= kTemplateWideBreakpoint;
        return UnitPageLayout(
          listKey: const Key('lesson-list'),
          banner: banner,
          // 宽屏模板把 story/album 放在课上面，所以 chip 行手动排在最后一张课卡后面（模板缺 footer 槽）。
          tiles: wide
              ? [
                  ...tiles,
                  if (tiles.length.isOdd) const SizedBox.shrink(),
                  chips,
                ]
              : tiles,
          album: wide ? null : chips,
        );
      },
    );
  }

  /// 课后的小 chip：看故事、知识卡册、单元总览、重点句型、字母与阅读。
  Widget _entryChips(_Loaded d) {
    Widget chip(Key key, IconData icon, String label, VoidCallback onTap) =>
        ActionChip(
          key: key,
          avatar: Icon(
            icon,
            size: 18,
            color: LxColors.subjectTextColor('english'),
          ),
          label: Text(label),
          onPressed: onTap,
          backgroundColor: LxColors.subjectTint('english'),
          side: BorderSide.none,
          labelStyle: const TextStyle(
            fontFamily: LxTheme.fontFamily,
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: LxColors.text,
          ),
        );
    return Padding(
      key: const Key('unit-entry-chips'),
      padding: const EdgeInsets.only(top: 8, bottom: 16),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          if (d.unit.storyFilm != null)
            chip(
              const ValueKey<String>('story-film-card'),
              Icons.play_circle_fill_rounded,
              '看故事',
              () => _openStoryFilm(d, d.unit.storyFilm!),
            ),
          if (d.scripts.isNotEmpty)
            chip(
              const ValueKey<String>('open-knowledge-album'),
              Icons.collections_bookmark_rounded,
              _albumLabel(d),
              () => _openAlbum(d),
            ),
          chip(
            const ValueKey<String>('open-unit-overview'),
            Icons.map_rounded,
            '单元总览',
            () async {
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
          ),
          chip(
            const ValueKey<String>('open-unit-sentences'),
            Icons.record_voice_over_rounded,
            '重点句型',
            () => Navigator.of(context).push<void>(
              MaterialPageRoute(
                builder: (_) => UnitSentencesPage(
                  unitCode: d.unit.code,
                  assetPath: widget.assetPath,
                ),
              ),
            ),
          ),
          chip(
            const ValueKey<String>('open-pep-extras'),
            Icons.menu_book_rounded,
            '字母与阅读',
            () => Navigator.of(context).push<void>(
              MaterialPageRoute(
                builder: (_) => PepExtrasPage(
                  unitCode: d.unit.code,
                  progress: d.progress,
                  onProgress: () => d.store.save(d.progress),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  final Map<int, GlobalKey> _lessonKeys = {};
  bool _scrolledToCurrent = false;

  /// 打开单元页时，把「该做的那一课」滚到可见处，手机上不用自己往下找「下一步」。
  /// 第一课本来就在首屏，不动；只在前面的课都学完了、当前课落在折线下面时才滚。
  void _scrollToCurrentLesson(_Loaded d, List<Lesson> lessons) {
    if (_scrolledToCurrent) return;
    _scrolledToCurrent = true;
    final hasLearn = learnContentForUnit(d.unit.code) != null;
    final cur = lessons.indexWhere(
      (l) =>
          lessonNext(d.progress, l, unit: d.unit, hasLearnContent: hasLearn) !=
          LessonNext.done,
    );
    if (cur <= 0) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _lessonKeys[cur]?.currentContext;
      if (ctx == null || !mounted) return;
      Scrollable.ensureVisible(ctx, alignment: 0.05);
    });
  }

  /// 一课算「完成」：学完且练到 1 星（五科同口径；没有学习内容的单元只看星）。
  bool _lessonDone(_Loaded d, Lesson l) {
    final learned =
        learnContentForUnit(d.unit.code) == null ||
        lessonLearned(d.progress, l, unit: d.unit);
    return learned && lessonStars(d.progress, l, unit: d.unit) >= 1;
  }

  /// 玩过但首答正确率不到 80% 的步骤：不给星，课卡写明「还需再练」（EN-T-804）。
  List<Widget> _retryHint(_Loaded d, Lesson lesson) {
    final retry = lesson.steps.any((s) => d.progress.needsRetry(s.level.id));
    if (!retry) return const [];
    return [
      const SizedBox(height: 4),
      Text(
        '还需再练：有一关首答没到 80%，再玩一次就能拿星',
        key: ValueKey<String>('lesson-${lesson.number}-retry'),
        style: Theme.of(context).textTheme.bodySmall,
      ),
    ];
  }

  /// 玩了一部分但还没全部玩完：课上的星取各步最低，会显示 0 颗，
  /// 这里写明「已完成 k/N 步，全部完成后给星」，满分的孩子才不会困惑（重玩复验）。
  List<Widget> _partialHint(_Loaded d, Lesson lesson, int stars) {
    final n = lesson.steps.length;
    final done = lesson.steps
        .where((s) => lessonStepStars(d.progress, s, d.unit) > 0)
        .length;
    if (stars > 0 || done == 0 || done >= n) return const [];
    return [
      const SizedBox(height: 4),
      Text(
        '已完成 $done/$n 步，全部完成后给星',
        key: ValueKey<String>('lesson-${lesson.number}-partial'),
        style: Theme.of(context).textTheme.bodySmall,
      ),
    ];
  }

  /// 单元页的课卡（共用 LessonCard）：左缩略图、课名、一句话、★ 与三盏灯；点开进课页。
  Widget _lessonTile(_Loaded d, List<Lesson> lessons, int i) {
    final lesson = lessons[i];
    final stars = lessonStars(d.progress, lesson, unit: d.unit);
    final unitNo = int.tryParse(d.unit.code.replaceAll(RegExp(r'\D'), '')) ?? 1;
    final script = d.scripts[lesson.number];
    return KeyedSubtree(
      key: _lessonKeys.putIfAbsent(i, GlobalKey.new),
      child: LessonCard(
        key: ValueKey<String>('lesson-${lesson.number}'),
        subject: 'english',
        lead: LessonCard.thumb(
          SceneAssets.lesson('english', unitNo, lesson.number) ??
              SceneAssets.unit(
                'english',
                unitNo,
                alignment: const Alignment(0.7, 0),
              ),
        ),
        title: lesson.title,
        subtitle: script?.goal ?? '点开看这一课怎么学',
        trailing: stars > 0 ? '★' * stars : null,
        trailingKey: ValueKey<String>('lesson-stars-${lesson.number}'),
        bottom: _lights(d, lesson),
        onTap: () => _openLessonSteps(i),
      ),
    );
  }

  /// 课页（模板 LessonStepsLayout）：左图 + 课名，右边步骤卡；回来后跟着最新进度刷新。
  final ValueNotifier<int> _rev = ValueNotifier<int>(0);

  Future<void> _openLessonSteps(int i) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => ListenableBuilder(
          listenable: _rev,
          builder: (context, _) => FutureBuilder<_Loaded>(
            future: _future,
            builder: (context, snap) {
              final d = snap.data;
              final lessons = d == null
                  ? const <Lesson>[]
                  : lessonsOf(d.unit, banks: d.banks);
              return Scaffold(
                appBar: AppBar(
                  title: Text(
                    d == null || i >= lessons.length
                        ? ''
                        : '${d.unit.code} · ${lessons[i].title}',
                  ),
                ),
                body: d == null || i >= lessons.length
                    ? const _DelayedSkeletons()
                    : _lessonStepsBody(d, lessons, i),
              );
            },
          ),
        ),
      ),
    );
    if (mounted) _reload();
  }

  Widget _lessonStepsBody(_Loaded d, List<Lesson> lessons, int i) {
    final lesson = lessons[i];
    final stars = lessonStars(d.progress, lesson, unit: d.unit);
    final unitNo = int.tryParse(d.unit.code.replaceAll(RegExp(r'\D'), '')) ?? 1;
    final goal = d.scripts[lesson.number]?.goal;
    final hasLearn = learnContentForUnit(d.unit.code) != null;
    final stageKinds = {
      for (final p in _practiceStages(d, lesson)) p.step.kind,
    };
    final steps = <Widget>[
      _primaryButton(d, lessons, i),
      const SizedBox(height: 8),
      if (hasLearn)
        LessonCard(
          key: ValueKey<String>('learn-${lesson.number}'),
          subject: 'english',
          lead: LessonCard.iconBlock('english', Icons.lightbulb_outline),
          title: '学',
          subtitle: lessonLearned(d.progress, lesson, unit: d.unit)
              ? '已学完，随时可以重看'
              : '先看乐乐讲一讲，再去练',
          trailing: lessonLearned(d.progress, lesson, unit: d.unit)
              ? '✓'
              : null,
          onTap: () => _openLearn(d, lesson),
        ),
      if (_practiceStages(d, lesson).isNotEmpty)
        Builder(
          builder: (_) {
            final stages = _practiceStages(d, lesson);
            final first = lesson.steps.indexOf(stages.first.step);
            final unlocked = lessonStepUnlocked(
              d.progress,
              lessons,
              i,
              first,
              unit: d.unit,
              firstLessonLocked: widget.firstLevelLocked,
            );
            final done = stages.every(
              (x) => lessonStepOwnStars(d.progress, x.step) > 0,
            );
            return LessonCard(
              key: ValueKey<String>('practice-${lesson.number}'),
              subject: 'english',
              locked: !unlocked,
              lead: LessonCard.iconBlock(
                'english',
                unlocked ? Icons.play_circle_outline : Icons.lock_outline,
              ),
              title: '练一练',
              subtitle: unlocked ? '把本课的词和句子练熟，答对拿星' : '先学完这一课再来练',
              trailing: done && unlocked ? '✓' : null,
              onTap: unlocked ? () => _openPractice(d, lesson) : null,
            );
          },
        ),
      ..._playCards(d, lesson),
      if (lesson.steps.isEmpty)
        const Padding(padding: EdgeInsets.all(8), child: Text('本课题目待补充'))
      else
        for (var j = 0; j < lesson.steps.length; j++)
          if (!stageKinds.contains(lesson.steps[j].kind))
            _stepCard(d, lessons, i, j),
    ];
    return LessonStepsLayout(
      art: LessonStepsLayout.artImage(
        'english',
        SceneAssets.lesson(
              'english',
              unitNo,
              lesson.number,
              fit: BoxFit.fill,
            ) ??
            SceneAssets.unit(
              'english',
              unitNo,
              alignment: const Alignment(0.7, 0.5),
            ),
        key: const Key('lesson-art'),
      ),
      heading: Column(
        key: const Key('lesson-heading'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LessonStepsLayout.headingText(
            ordinal: '第 ${lesson.number} 课',
            title: lesson.title,
            goal: goal,
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _lights(d, lesson),
              const Spacer(),
              for (var s = 1; s <= 3; s++)
                Icon(
                  Icons.star,
                  size: 18,
                  color: s <= stars ? LxColors.sun : LxColors.starOff,
                ),
            ],
          ),
          ..._partialHint(d, lesson, stars),
          ..._retryHint(d, lesson),
        ],
      ),
      steps: steps,
    );
  }

  /// 动手玩的游戏卡（原「更多玩法」里的 play 行，现在直接列在课页）。
  List<Widget> _playCards(_Loaded d, Lesson lesson) {
    List<MapEntry<String, LessonPlayGame>> pick(bool activity) => [
      for (final id in d.play[lesson.number] ?? const <String>[])
        if (d.activities.contains(id) == activity &&
            lessonPlayGames[id] != null &&
            !d.unavailable.contains(id))
          MapEntry(id, lessonPlayGames[id]!),
    ];
    final games = [...pick(false).take(d.maxGames), ...pick(true)];
    return [
      for (final g in games)
        LessonCard(
          key: ValueKey<String>('play-${lesson.number}-${g.key}'),
          subject: 'english',
          lead: LessonCard.iconBlock('english', Icons.sports_esports_outlined),
          title: '玩 · ${g.value.title}',
          subtitle: '动手玩一玩，把这一课的点玩明白',
          onTap: () {
            LearningLocation.enterLesson(
              'english',
              d.unit.code,
              '${lesson.number}',
            );
            _markActive(d, lesson);
            Navigator.of(context).push<void>(
              MaterialPageRoute(
                builder: (_) => g.value.build(widget.assetPath, lesson.number),
              ),
            );
          },
        ),
    ];
  }

  Widget _stepCard(_Loaded d, List<Lesson> lessons, int i, int j) {
    final step = lessons[i].steps[j];
    final unlocked = lessonStepUnlocked(
      d.progress,
      lessons,
      i,
      j,
      unit: d.unit,
      firstLessonLocked: widget.firstLevelLocked,
    );
    final done = lessonStepOwnStars(d.progress, step) > 0;
    return LessonCard(
      key: ValueKey<String>('step-${lessons[i].number}-${step.kind.name}'),
      subject: 'english',
      locked: !unlocked,
      lead: LessonCard.iconBlock(
        'english',
        unlocked ? Icons.play_circle_outline : Icons.lock_outline,
      ),
      title: lessonStepLabel(step.kind),
      subtitle: unlocked ? null : '先拿到上一步的星再来',
      trailing: done && unlocked ? '✓' : null,
      onTap: unlocked ? () => _openStep(d, lessons[i], step) : null,
    );
  }

  /// 主按钮（EN-T-455）：学 → 玩一个 → 本课小测，给出第一个未完成的；不弹窗。
  Widget _primaryButton(_Loaded d, List<Lesson> lessons, int i) {
    final lesson = lessons[i];
    final hasLearn = learnContentForUnit(d.unit.code) != null;
    final next = lessonNext(
      d.progress,
      lesson,
      unit: d.unit,
      hasLearnContent: hasLearn,
    );
    // 找第一个可进入的步骤：玩取首个未完成的非小测步骤，小测取小测步骤。
    int stepIndex(bool Function(LessonStep) pick) {
      for (var j = 0; j < lesson.steps.length; j++) {
        final s = lesson.steps[j];
        if (!pick(s)) continue;
        if (lessonStepUnlocked(
          d.progress,
          lessons,
          i,
          j,
          unit: d.unit,
          firstLessonLocked: widget.firstLevelLocked,
        )) {
          return j;
        }
      }
      return -1;
    }

    final (String label, VoidCallback? go) = switch (next) {
      LessonNext.learn => ('下一步：学', () => _openLearn(d, lesson)),
      LessonNext.play => () {
        final j = stepIndex(
          (s) =>
              s.kind != LessonStepKind.quiz &&
              lessonStepOwnStars(d.progress, s) == 0,
        );
        final inPractice =
            j >= 0 &&
            _practiceStages(
              d,
              lesson,
            ).any((p) => p.step.kind == lesson.steps[j].kind);
        return (
          inPractice
              ? '下一步：练一练'
              : '下一步：玩一个 · ${j < 0 ? '' : lessonStepLabel(lesson.steps[j].kind)}',
          j < 0
              ? null
              : inPractice
              ? () => _openPractice(d, lesson)
              : () => _openStep(d, lesson, lesson.steps[j]),
        );
      }(),
      LessonNext.quiz => () {
        final j = stepIndex((s) => s.kind == LessonStepKind.quiz);
        final inPractice =
            j >= 0 &&
            _practiceStages(
              d,
              lesson,
            ).any((p) => p.step.kind == LessonStepKind.quiz);
        return (
          inPractice ? '下一步：练一练' : '下一步：本课小测',
          j < 0
              ? null
              : inPractice
              ? () => _openPractice(d, lesson)
              : () => _openStep(d, lesson, lesson.steps[j]),
        );
      }(),
      LessonNext.done => (
        '本课完成 · 复习一下',
        hasLearn ? () => _openLearn(d, lesson) : null,
      ),
    };
    return LxButton.subject(
      'english',
      key: ValueKey<String>('next-${lesson.number}'),
      label: label,
      expand: true,
      onPressed: go,
    );
  }

  /// 三盏灯（学、玩、小测）：亮灯用图标与文字区分，不只靠颜色，静态不闪烁（0043）。
  Widget _lights(_Loaded d, Lesson lesson) {
    Widget lamp(String name, bool on) => Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            on ? Icons.lightbulb : Icons.lightbulb_outline,
            size: 18,
            color: on ? LxColors.brandEdge : LxColors.textSecondary,
            semanticLabel: on ? '$name 已完成' : '$name 未完成',
          ),
          const SizedBox(width: 2),
          Text(
            name,
            style: TextStyle(fontFamily: LxTheme.fontFamily, fontSize: 13),
          ),
        ],
      ),
    );
    return Row(
      key: ValueKey<String>('lights-${lesson.number}'),
      children: [
        lamp('学', lessonLearned(d.progress, lesson, unit: d.unit)),
        lamp('玩', lessonPlayDone(d.progress, lesson, unit: d.unit)),
        // 没有小测步骤的课不显示「小测」灯（否则永远是未完成，主按钮却写「本课完成」）。
        if (lesson.steps.any((s) => s.kind == LessonStepKind.quiz))
          lamp('小测', lessonQuizDone(d.progress, lesson, unit: d.unit)),
      ],
    );
  }
}

/// 听选、补全对话步骤的作答页：题目只含本课题，作答完成后回写本步骤星级。
@visibleForTesting
class BankStepPage extends StatefulWidget {
  const BankStepPage({super.key, required this.step, required this.onFinished});
  final LessonStep step;
  final Future<void> Function(int score, int total) onFinished;

  @override
  State<BankStepPage> createState() => _BankStepPageState();
}

class _BankStepPageState extends State<BankStepPage> {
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
    // EN-T-490 ②：套课内外框，顶栏带「学→练→闯」环节条（听选、补全对话属「练」）。
    return LessonScaffold(
      subject: 'english',
      title: widget.step.level.title,
      phase: 1,
      onClose: () => Navigator.of(context).maybePop(),
      body: page ?? const Center(child: Text('这类题暂时打不开')),
    );
  }
}

/// 加载超过 1 秒才显示静态骨架（v2 §5.6），之前留空；销毁时取消计时。
class _DelayedSkeletons extends StatefulWidget {
  const _DelayedSkeletons();

  @override
  State<_DelayedSkeletons> createState() => _DelayedSkeletonsState();
}

class _DelayedSkeletonsState extends State<_DelayedSkeletons> {
  Timer? _timer;
  bool _show = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(seconds: 1), () {
      if (mounted) setState(() => _show = true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_show) return const SizedBox.expand();
    return ListView(
      padding: const EdgeInsets.all(16),
      children: const [
        Padding(
          padding: EdgeInsets.only(bottom: 12),
          child: LxSkeleton(height: 120, delay: Duration.zero),
        ),
        Padding(
          padding: EdgeInsets.only(bottom: 12),
          child: LxSkeleton(height: 120, delay: Duration.zero),
        ),
      ],
    );
  }
}
