import 'exam/physics_exam.dart';
import 'exam/physics_exam_sync.dart';
import 'package:shared/exam.dart' show ExamReadiness, ExamScope, ExamSpec, ExamSync;
import 'dart:async';
import 'dart:convert';

import 'pitch_studio/pitch_studio_page.dart';
import 'learn/learn_sim_registry.dart';

import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/widgets/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:shared/progress/lesson_lamps.dart';
import 'package:shared/progress/progress_store.dart';
import 'package:shared/progress/resume_target.dart';
import 'package:shared/progress/persistent_progress_storage.dart'
    show ProgressStorageHolder;

import 'package:shared/explain/explain.dart';
import 'package:shared/feedback/feedback.dart' show LearningLocation;

import 'learn/learn_explain.dart';
import 'lesson_lamp_row.dart';
import 'physics_toast.dart';
import 'boss/basket_boss.dart';
import 'story/story_chain.dart' show echoAnimationKey, echoServiceFor;
import 'concept_ops/color_bench_page.dart';
import 'concept_ops/density_lab_page.dart';
import 'concept_ops/lens_bench_page.dart';
import 'concept_ops/thermo_bench_page.dart';
import 'ch01_lab_puzzle.dart';
import 'ch01_observation.dart';
import 'ch01_observation_page.dart';
import 'physics_settlement.dart';
import 'ch03_boiling_observation_page.dart';
import 'ch03_melting_series_page.dart';
import 'ch03_sublimation_page.dart';
import 'ch03_sublimation_questions.dart';
import 'ch03_workshop_kitchen_page.dart';
import 'ch04_mirror_aim_page.dart';
import 'ch04_mirror_image_series_page.dart';
import 'ch04_reflection_observation.dart';
import 'ch04_reflection_observation_page.dart';
import 'ch05_lens_image_observation.dart';
import 'ch05_lens_image_observation_page.dart';
import 'ch06_density_observation_page.dart';
import 'ch04_refraction_series_page.dart';
import 'ch04_straight_light_series_page.dart';
import 'ch02_pitch_observation_page.dart';
import 'ch05_workshop_telescope.dart';
import 'ch05_workshop_telescope_page.dart';
import 'ch02_workshop_soundproof_page.dart';
import 'story/story_data.dart';
import 'story/story_film_page.dart';
import 'choice_level_page.dart';
import 'p4_frame_drag_page.dart';
import 'core/catalog.dart';
import 'entry_texts.dart';
import 'core/chapter_progress.dart';
import 'core/settle_scope.dart';
import 'core/lessons.dart';
import 'core/physics_assets.dart';
import 'core/slice_progress.dart';
import 'data/ch01_questions.dart';
import 'data/choice_level.dart';
import 'data/level_repository.dart';
import 'main.dart' show FirstSlicePage;
import 'p2_slope_lab_page.dart';
import 'p2_speed_page.dart';
import 'p3_uniform_page.dart';
import 'review/review_loader.dart';
import 'templates/template_common.dart' show TemplateDone, TemplateResult;
import 'data/knowledge_points.dart';
import 'growth/growth.dart';
import 'data/server_sync.dart';
import 'templates/t1_param/frame_window_page.dart';
import 'templates/t1_param/pitch_console_page.dart';
import 'templates/t1_param/speed_track_page.dart';
import 'templates/t2_light/camera_studio_page.dart';
import 'templates/t2_light/t2_light_page.dart';
import 'templates/t3_gauge/t3_gauge_page.dart';
import 'templates/t4_curve/state_conveyor_page.dart';
import 'templates/t4_curve/t4_curve_page.dart';
import 'templates/t6_weigh/t6_weigh_page.dart';
import 'templates/template_checks.dart';
import 'learn/knowledge_album_page.dart';
import 'learn/learn_data.dart';
import 'lamp/lamp_texts.dart';
import 'learn/learn_page.dart';
import 'learn/learn_texts.dart';
import 'hub_texts.dart';

import 'package:shared/story_film/story_film_all.dart' show StoryFilmCard;

import 'package:shared/widgets/widgets.dart'
    show
        LxButton,
        LxCard,
        LxColors,
        LessonCard,
        LxEmptyState,
        LxTheme,
        Mascot,
        MascotPose,
        ProgressRing,
        SceneAssets,
        SceneBanner,
        TwoColumnLayout,
        XpBar;

/// 测试环境全部解锁（S-45-z 真人反馈 2026-12-14：测试阶段先不上锁）。
/// 构建时传 `--dart-define=LELEXUE_UNLOCK_ALL=true` 打开；正式版不传，仍按章顺序开放。
const physicsUnlockAll = bool.fromEnvironment('LELEXUE_UNLOCK_ALL');

/// hub 调用的学科入口（hub 契约第 2 节）。
///
/// 接收 [userId] 与 [subject]，返回时调用 [onExit]，由 hub 回到入口页。
/// 可选 [stage] 为学生资料中的学段（0029 第 3 条）；null 表示使用物理自身起步学段。
/// 物理当前只覆盖初中（八年级上册），[stage] 暂不改变内容，仅随入口保存。
/// [storage] 为章节进度存储；为空时用共通 [ProgressStorageHolder.current]（hub 启动注入持久化实现，PH-IN-6；未注入时回退进程内存储）。
/// 独立运行的 main.dart 保留，不受影响。
Widget buildSubjectEntry({
  required UserId userId,
  required SubjectCode subject,
  required VoidCallback onExit,
  Stage? stage,
  ProgressStorage? storage,
  MasterySender? masterySender,
  bool unlockAll = physicsUnlockAll,
  String? Function()? sessionToken,
  Future<String?> Function(String? failedToken)? renewToken,
  http.Client? httpClient,
  String dataPlatformBaseUrl = dataPlatformBaseUrlFromEnv,
  Future<Map<String, LearnLesson>>? learnData,
  Future<LearnTexts>? learnTexts,
  Future<HubTexts>? hubTexts,
  String? edition,
  String? volume,
  bool expandPractice = false,
}) {
  // hub 以包依赖引用物理时，资源在 packages/lelexue_physics/ 下（见 core/physics_assets.dart）。
  return withPhysicsAssets(
    _PhysicsEntry(
      userId: userId,
      onExit: onExit,
      stage: stage,
      storage: storage ?? ProgressStorageHolder.current,
      masterySender:
          masterySender ??
          createPhysicsMasterySender(
            sessionToken: sessionToken,
            renewToken: renewToken,
            baseUrl: dataPlatformBaseUrl,
            client: httpClient,
          ),
      progressPull: PhysicsProgressPull(
        sessionToken: sessionToken,
        renewToken: renewToken,
        baseUrl: dataPlatformBaseUrl,
        client: httpClient,
      ),
      progressSync: PhysicsProgressSync(
        userId: userId.value,
        sessionToken: sessionToken,
        renewToken: renewToken,
        baseUrl: dataPlatformBaseUrl,
        client: httpClient,
      ),
      unlockAll: unlockAll,
      examSyncFor: (spec) => createPhysicsExamSync(
        storage: storage ?? ProgressStorageHolder.current,
        userId: userId,
        bookId: spec.bookId,
        sessionToken: sessionToken,
        renewToken: renewToken,
        baseUrl: dataPlatformBaseUrl,
        client: httpClient,
      ),
      learnData: learnData,
      learnTexts: learnTexts,
      hubTexts: hubTexts,
      edition: edition,
      volume: volume,
      expandPractice: expandPractice,
    ),
    wide: true,
  );
}

class _PhysicsEntry extends StatefulWidget {
  const _PhysicsEntry({
    required this.userId,
    required this.onExit,
    required this.storage,
    this.stage,
    this.masterySender,
    this.progressSync,
    this.progressPull,
    this.examSyncFor,
    this.unlockAll = physicsUnlockAll,
    this.learnData,
    this.learnTexts,
    this.hubTexts,
    this.edition,
    this.volume,
    this.expandPractice = false,
  });

  /// 课卡下的「练习与闯关」默认是否全部展开（缺省收起；测试用）。
  final bool expandPractice;

  /// 版本与册（editions.json）；缺省或未发布时用默认册。
  final String? edition;
  final String? volume;

  /// 学习关数据（测试注入）；为空时读 assets/learn。
  final Future<Map<String, LearnLesson>>? learnData;

  /// 学习界面文案（测试注入）；为空时读 learn/ui.json。
  final Future<LearnTexts>? learnTexts;
  final Future<HubTexts>? hubTexts;

  /// 进度上传（S-49-a）；无令牌或未配置地址时不发请求，只存本地。
  final PhysicsProgressSync? progressSync;

  /// 进度取回（S-53-a）：进入后取一次服务端进度并合并，不清空本地。
  final PhysicsProgressPull? progressPull;

  /// 考试成绩与薄弱点同步（决定 0099）；开关 LELEXUE_EXAM_SYNC 关闭或无令牌时返回 null。
  final ExamSync? Function(ExamSpec spec)? examSyncFor;

  /// 全部章与关卡直接开放（测试环境）。
  final bool unlockAll;

  /// 掌握事件发布通道；为空时事件留在队列，待数据平台通道接入后发送。
  final MasterySender? masterySender;

  final UserId userId;
  final VoidCallback onExit;
  final ProgressStorage storage;
  final Stage? stage;

  @override
  State<_PhysicsEntry> createState() => _PhysicsEntryState();
}

/// 一个入口按钮。[lesson] 为所在课（从 1 起），0 表示属于章（复习、Boss）；[onTap] 为空时置灰。
typedef _Item = ({Key? key, String label, VoidCallback? onTap, int lesson});

class _PhysicsEntryState extends State<_PhysicsEntry> {
  // 已展开练习列表的课（课键）。
  final Set<String> _practiceOpen = {};

  bool _isPracticeOpen(int ch, int l) =>
      widget.expandPractice || _practiceOpen.contains(lessonKey(ch, l));

  // 课内玩法页顶部「学练闯」胶囊的登记（共用 LessonPhaseTabs）。
  LessonPhaseNav? _phaseNav;
  int _navCh = 0;
  int _navLesson = 0;

  LessonLampState _navStates() => _navLesson == 0
      ? judgeLessonLamps(
          const LessonLampFacts(learned: false, practiced: false, dared: false),
        )
      : _lampsOf(_navCh, _navLesson);

  // 本课第一个还能进的闯关（slice）；没有则 null。
  VoidCallback? _navDare() {
    for (final s in PhysicsCatalog.current.unit(_navCh).steps) {
      if (s.type != 'slice' || s.lesson != _navLesson) continue;
      final level = SliceLevel.values.byName(s.level!);
      if (_sliceOpen(_progress.slice, level)) return () => _open(level);
    }
    return null;
  }

  void _navOpen(LessonLampSlot slot) {
    if (!mounted || _navLesson == 0) return;
    switch (slot) {
      case LessonLampSlot.learn:
        _openLearn(_navCh, _navLesson);
      case LessonLampSlot.practice:
        break; // 已退回课页，本课的练习步骤就在这里。
      case LessonLampSlot.dare:
        _navDare()?.call();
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
        unlockAll: widget.unlockAll,
        route: route,
        enabled: () => _navLesson > 0 && !(route?.isCurrent ?? true),
      );
      LessonPhaseNav.install(_phaseNav!);
    }
  }

  @override
  void dispose() {
    if (_phaseNav != null) LessonPhaseNav.remove(_phaseNav!);
    super.dispose();
  }

  ChapterProgress _progress = const ChapterProgress();
  // 存储键带版本与册（PH-IN-25），目录加载后才能确定。
  late ChapterProgressRepository _repo;
  late PhysicsGrowthRepository _growthRepo;
  bool _reposReady = false;

  void _initRepos() {
    if (_reposReady) return;
    final c = PhysicsCatalog.current;
    _repo = ChapterProgressRepository(
      widget.storage,
      userId: widget.userId,
      scopeSuffix: c.scopeSuffix,
      legacy: c.legacyProgress,
    );
    _growthRepo = PhysicsGrowthRepository(
      widget.storage,
      userId: widget.userId,
      scopeSuffix: c.scopeSuffix,
      legacy: c.legacyProgress,
    );
    _reposReady = true;
  }

  PhysicsGrowth _growth = const PhysicsGrowth();
  Map<String, LearnLesson> _learn = const {};
  LearnTexts? _learnTexts;
  Map<String, ExplainLesson> _explain = const {};
  HubTexts? _hub = HubTexts.cached;
  bool _catalogReady = PhysicsCatalog.isLoaded;
  KnowledgePointTable? _kpTable;
  late final PhysicsMasteryPublisher _publisher = PhysicsMasteryPublisher(
    userId: widget.userId,
    sender:
        widget.masterySender ??
        (_) async => throw StateError('mastery channel not connected'),
  );

  // 记录掌握：首次才加经验并发布事件，升级时提示。
  void _grant(Iterable<MasteryGrant> grants) {
    var next = _growth;
    final before = next.level;
    for (final g in grants) {
      if (!physicsGrantSendable(g)) continue;
      final (n, isNew) = next.record(g);
      if (isNew) {
        final id = serverKnowledgePointId(_kpTable, g.knowledgePointId);
        if (id != null) _publisher.enqueue(MasteryGrant(id, g.level));
      }
      next = n;
    }
    if (identical(next, _growth)) return;
    setState(() => _growth = next);
    _growthRepo.save(next);
    _publisher.flush();
    widget.progressSync?.flush();
    if (next.level > before) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        physicsToast(
          _hub!.fill('levelUp', {'level': next.level}),
          key: const Key('level-up-toast'),
        ),
      );
    }
  }

  /// 首页「继续学」带来的位置；进度与学习数据都读完后打开那一课（取一次）。
  ResumeTarget? _resume;
  bool _progressLoaded = false;

  void _tryResume() {
    final t = _resume;
    if (t == null ||
        !mounted ||
        !_progressLoaded ||
        !_catalogReady ||
        _learn.isEmpty) {
      return;
    }
    _resume = null;
    final ch = t.unitNo;
    if (ch < 1 || ch > physicsChapterCount || !_chapterOpen(ch)) return;
    var lesson = t.lessonNo;
    if (lesson == null) {
      // 物理的知识点按章不按课：落到本章第一节还没学的课，都学过就回第一节。
      final lessons = physicsLessons[ch]!.length;
      int? firstWithData;
      for (var l = 1; l <= lessons; l++) {
        final k = lessonKey(ch, l);
        if (!_learn.containsKey(k)) continue;
        firstWithData ??= l;
        if (!_learned(k)) {
          lesson = l;
          break;
        }
      }
      lesson ??= firstWithData;
    }
    if (lesson == null || !_learn.containsKey(lessonKey(ch, lesson))) return;
    _openLearn(ch, lesson);
  }

  @override
  void initState() {
    super.initState();
    _resume = ResumeRequest.take('physics');
    LearningLocation.enterSubject('physics');
    PhysicsCatalog.ensureLoaded(edition: widget.edition, volume: widget.volume)
        .then((_) {
          _initRepos();
          _loadStored();
          KnowledgePointRepository(PhysicsAssetBundle()).load().then((t) {
            _kpTable = t;
          }, onError: (Object _) {});
          (widget.hubTexts ?? loadHubTexts()).then((h) {
            if (mounted) setState(() => _hub = h);
          }, onError: (Object _) {});
          if (mounted) setState(() => _catalogReady = true);
          return widget.learnData ?? loadLearnData();
        })
        .then((d) {
          if (mounted) setState(() => _learn = d);
          _tryResume();
          loadExplainScripts().then((m) {
            if (mounted) setState(() => _explain = m);
          });
          return widget.learnTexts ?? loadLearnTexts();
        })
        .then(
          (t) {
            if (mounted) setState(() => _learnTexts = t);
          },
          onError: (Object _) {
            // 界面文案缺失时，学习页自行读取并给出出错图标，不拦练习。
          },
        );
  }

  String _h(String key) => _hub![key];

  void _loadStored() {
    _growthRepo.load().then((g) {
      if (!mounted) return;
      setState(
        () => _growth = PhysicsGrowth(
          xp: g.xp > _growth.xp ? g.xp : _growth.xp,
          granted: {...g.granted, ..._growth.granted},
        ),
      );
    });
    _repo
        .load()
        .then((p) async {
          if (!mounted) return;
          setState(
            () => _progress = ChapterProgress(
              slices: {...p.slices, ..._progress.slices},
              bosses: {...p.bosses, ..._progress.bosses},
              lessonSteps: {..._progress.lessonSteps, ...p.lessonSteps},
              partial: {...p.partial, ..._progress.partial},
            ),
          );
          // 先取回合并，再上传，避免空本地覆盖服务端。
          final pulled = await widget.progressPull?.pullAndMerge(_progress);
          if (pulled != null && mounted) {
            setState(() => _progress = pulled);
            _repo.save(pulled);
          }
          widget.progressSync?.sync(_progress.toJson());
        })
        .whenComplete(() {
          _progressLoaded = true;
          _tryResume();
        });
  }

  bool _chapterOpen(int ch) =>
      widget.unlockAll || _progress.isChapterUnlocked(ch);

  bool _sliceOpen(SliceProgress slice, SliceLevel level) =>
      widget.unlockAll || slice.isUnlocked(level);

  void _update(ChapterProgress next) {
    setState(() => _progress = next);
    _repo.save(next);
    widget.progressSync?.sync(next.toJson());
  }

  // 单元缩略图（PH-IN-42）：优先用章场景图（SceneAssets.unitThumb），缺图回退目录登记的 thumb；每章各用自己的图。
  Widget _chapterThumb(int ch) => Container(
    key: Key('chapter-thumb-$ch'),
    width: 64,
    height: 64,
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      color: LxColors.subjectTint('physics'),
      borderRadius: BorderRadius.circular(14),
    ),
    child: SceneAssets.unitThumb(
      'physics',
      ch,
      fallback: SvgPicture.asset(
        PhysicsCatalog.current.thumbAsset(ch),
        fit: BoxFit.cover,
        placeholderBuilder: (_) => const SizedBox.shrink(),
      ),
    ),
  );

  String _chapterName(int ch) => PhysicsCatalog.current.unit(ch).title;

  Widget _pageFor(SliceLevel level) {
    switch (level) {
      case SliceLevel.p1:
        return Ch01Loader(
          builder: (_, q) => FirstSlicePage(
            questions: q.p1,
            knowledgePointId: q.p1KnowledgePointId,
            texts: q.p1Texts,
          ),
        );
      case SliceLevel.p2:
        return Ch01Loader(
          builder: (_, q) => P2SpeedPage(questions: q.p2, texts: q.p2Texts),
        );
      case SliceLevel.p3:
        return Ch01Loader(builder: (_, q) => P3UniformPage(questions: q.p3));
      case SliceLevel.p4:
        return const P4FrameDragPage();
    }
  }

  late final LevelRepository _repository = LevelRepository(
    DefaultAssetBundle.of(context),
  );
  late final Future<List<LevelIndexEntry>> _dataLevels = _repository
      .loadIndex();

  Future<void> _openDataLevel(
    LevelIndexEntry entry, {
    int? lesson,
    String? group,
  }) async {
    final ChoiceLevel level;
    final LampTexts lampTexts;
    try {
      level = await _repository.loadLevel(entry);
      lampTexts = await loadLampTexts();
    } on Object {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        physicsToast(
          _h('levelReadFailed').replaceAll(
            '{name}',
            PhysicsCatalog.current.levelDisplayLabel(
              entry.id,
              entry.entryLabel,
            ),
          ),
        ),
      );
      return;
    }
    if (!mounted) return;
    // 关卡故事按 assets/pep/g8a/data/story-index.json 挂接（PH-IN-24）；读取失败则不挂故事。
    final story = await loadLevelStory(level.id);
    if (!mounted) return;
    // 合并题库按课筛选题目（PH-IN-10）；章号取自关卡 id（chNN-…）。
    final chapter = PhysicsCatalog.current.chapterOfLevel(entry.id) ?? 1;
    // 同一课分多组时，第二组起用「关卡 id-组名」作步骤 id，进度与通关各记各的（PH-IN-195）。
    final stepId = group == null || group == 'a'
        ? level.id
        : '${level.id}-$group';
    await Navigator.of(context).push(
      physicsRoute(
        PhysicsSettleScope(
          onSettled: (r) => _grant([
            MasteryGrant(
              physicsKnowledgePointId(
                PhysicsCatalog.current.unit(chapter).code,
                level.id,
              ),
              _settleLevel(r),
            ),
          ]),
          child: ChoiceLevelPage(
            lampTexts: lampTexts,
            level: lesson == null
                ? level
                : level.forLesson(lessonKey(chapter, lesson), group: group),
            onGoLearn:
                lesson != null && _learn.containsKey(lessonKey(chapter, lesson))
                ? (screen) => _openLearn(chapter, lesson, screen: screen)
                : null,
            initialIndex: lesson == null
                ? 0
                : _progress.partial[lessonStepKey(chapter, lesson, stepId)] ??
                      0,
            onProgress: lesson == null
                ? null
                : (n) {
                    if (mounted) {
                      _update(
                        _progress.withPartial(
                          lessonStepKey(chapter, lesson, stepId),
                          n,
                        ),
                      );
                    }
                  },
            // 本课「练」按首次作答达到 1★ 记（完成＝学完且练到 1★）。
            onReached: lesson == null
                ? null
                : () {
                    if (mounted) {
                      _update(
                        _progress.withLessonStep(chapter, lesson, stepId),
                      );
                    }
                  },
            unitTitle: _chapterName(chapter),
            lessonName: lesson == null
                ? null
                : PhysicsCatalog.current
                      .unit(chapter)
                      .lessons[lesson - 1]
                      .title,
            sceneImage:
                (lesson == null
                    ? null
                    : SceneAssets.lessonOrUnit('physics', chapter, lesson)) ??
                SceneAssets.unit('physics', chapter),
            story: story,
          ),
        ),
      ),
    );
  }

  Future<void> _open(SliceLevel level) async {
    // 进结算页就记通关（玩家可能点右上角关闭而不是「回到课」，不能因此丢记录）。
    final passed = await Navigator.of(context).push<bool>(
      physicsRoute<bool>(
        PhysicsSettleScope(
          onSettled: (r) {
            final correct = r.where((x) => x).length;
            if (passesSliceLevel(correct: correct, total: r.length)) {
              _markSlicePassed(level);
            }
          },
          child: _pageFor(level),
        ),
      ),
    );
    if (passed == true) _markSlicePassed(level);
  }

  void _markSlicePassed(SliceLevel level) {
    if (!mounted || _progress.slice.isPassed(level)) return;
    _update(_progress.withSlice(level));
    _grant(grantsForSlice(level.name));
  }

  // 玩法打完进结算页（PH-IN-153）：记课内步骤（触发 progress/sync），并发掌握事件（mastery/events）。
  // 首次正确率不低于八成记应用级（2★），否则记识别级（1★）。
  void _gameSettled(
    int ch,
    int lesson,
    String page,
    String unitCode,
    List<bool> results,
  ) {
    if (!mounted) return;
    if (lesson > 0) _update(_progress.withLessonStep(ch, lesson, page));
    _grant([
      MasteryGrant(
        physicsKnowledgePointId(unitCode, page),
        _settleLevel(results),
      ),
    ]);
  }

  static int _settleLevel(List<bool> r) =>
      r.isNotEmpty && r.where((x) => x).length * 5 >= r.length * 4 ? 2 : 1;

  void _push(Widget page) => Navigator.of(context).push(physicsRoute(page));

  // 章 Boss 通过：记入进度，下一章开放（physics.md 第 3 节）。
  void _bossPassed(int chapter) {
    if (!mounted || _progress.bosses.contains(chapter)) return;
    _update(_progress.withBoss(chapter));
    _grant(grantsForBoss(chapter));
    if (chapter < physicsChapterCount) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        physicsToast(
          _hub!.fill('bossPassed', {
            'name': _chapterName(chapter),
            'next': _chapterName(chapter + 1),
          }),
          key: const Key('chapter-unlocked-toast'),
        ),
      );
    }
  }

  // ---- 先学后练（PH-IN-15）----
  bool _learned(String key) => _progress.lessonSteps.contains('$key:learn');

  /// 该课有学习数据且未学完、且非测试全开放时，练习暂不开放（首次先学后练）。
  bool _practiceLocked(int ch, int lesson) {
    if (widget.unlockAll) return false;
    final k = lessonKey(ch, lesson);
    return _learn.containsKey(k) && !_learned(k);
  }

  Future<void> _openLearn(int ch, int lesson, {int screen = 0}) async {
    _navCh = ch;
    _navLesson = lesson;
    final k = lessonKey(ch, lesson);
    final data = _learn[k];
    if (data == null) return;
    final goPractice = await Navigator.of(context).push<bool>(
      physicsRoute<bool>(
        LearnLessonPage(
          title: lessonTitle(ch, lesson),
          lesson: data,
          initialScreen: screen,
          texts: _learnTexts,
          explain: _explain[k],
          simBuilder: (id) => id == 'ch01_observation'
              ? const _Ch01ObservationLoader()
              // 「动手试一试」页用统一页头：中文标题和关闭按钮，不再是只有英文「Back」的裸页面。
              : Builder(
                  builder: (ctx) => LessonScaffold(
                    subject: 'physics',
                    title: _h('trySimTitle'),
                    phase: 0,
                    onClose: () => Navigator.of(ctx).maybePop(),
                    body: SafeArea(
                      child: Column(
                        children: [
                          Expanded(child: buildLearnSim(id)),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                            child: LxButton.primary(
                              key: const Key('try-sim-done'),
                              label: _h('trySimDone'),
                              onPressed: () => Navigator.of(ctx).maybePop(),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
          onLearned: () {
            if (mounted && !_learned(k)) {
              _update(_progress.withLessonStep(ch, lesson, 'learn'));
            }
          },
        ),
        wide: true,
      ),
    );
    // 学完弹窗点「去练习」：回到本节列表后直接打开本课第一个能进的练习。
    if (goPractice == true && mounted) {
      final levels = await _dataLevels;
      if (!mounted) return;
      // 先找「练」：闯关（P1–P4 切片）排在后面，不能当作「去练习」的第一站。
      final mine = [
        for (final i in _itemsOf(ch, levels))
          if (i.lesson == lesson && i.onTap != null) i,
      ];
      final practice = mine.where(
        (i) => !(i.key.toString().contains('entry-slice-')),
      );
      final target = practice.isNotEmpty
          ? practice.first
          : (mine.isNotEmpty ? mine.first : null);
      target?.onTap!();
    }
  }

  // 章页「看故事」（PH-IN-31）：点开才播放；看完或跳过进第一课；加载失败退回章页（原故事仍在各关卡里）。
  Future<void> _openStoryFilm(int ch) async {
    final film = PhysicsCatalog.current.unit(ch).storyFilm;
    if (film == null) return;
    final goLesson = await Navigator.of(context).push<bool>(
      physicsRoute(
        PhysicsStoryFilmPage(
          film: film,
          art: _sceneArt(ch),
          // 本章要点：各节第一条要点（有学习数据的节）。
          points: [
            for (var l = 1; l <= physicsLessons[ch]!.length; l++)
              if (_learn[lessonKey(ch, l)]?.keyPoints.isNotEmpty ?? false)
                '${lessonTitle(ch, l)}：${_learn[lessonKey(ch, l)]!.keyPoints.first}',
          ],
        ),
        wide: true,
      ),
    );
    if (goLesson == true && mounted && _learn.containsKey(lessonKey(ch, 1))) {
      await _openLearn(ch, 1);
    }
  }

  _Item _learnItem(int ch, int lesson) {
    final done = _learned(lessonKey(ch, lesson));
    return (
      key: Key('entry-learn-$ch-$lesson'),
      label: done ? _h('learnStep') + _h('doneSuffix') : _h('learnStep'),
      onTap: () => _openLearn(ch, lesson),
      lesson: lesson,
    );
  }

  void _openAlbum() => _push(
    KnowledgeAlbumPage(data: _learn, learned: _learned, texts: _learnTexts),
  );

  // 各章 Boss（放在本章最后）。
  _Item _boss(int ch) {
    final unit = PhysicsCatalog.current.unit(ch);
    final label = unit.bossTitle;
    void onPassed() => _bossPassed(ch);
    final Widget page = _bossPage(
      unit.bossPage,
      onPassed,
      asset: unit.bossAsset,
      chapter: ch,
    );
    final done = _progress.bosses.contains(ch);
    return (
      key: Key('entry-boss-$ch'),
      label: done ? label + _h('doneSuffix') : label,
      onTap: _bossOpen(ch) ? () => _push(page) : null,
      lesson: 0,
    );
  }

  // 集齐本章知识卡才开放章 Boss（只加这一条，章解锁不变）。
  bool _bossOpen(int ch) =>
      widget.unlockAll || chapterCardsComplete(ch, _learn, _learned);

  // 合并题库在多节出现时，入口名后加节名，避免同名重复（PH-IN-11）。
  String _levelLabel(LevelIndexEntry e, int lesson) {
    final label = PhysicsCatalog.current.levelDisplayLabel(e.id, e.entryLabel);
    if (!lessonExtra.containsKey(e.id)) return label;
    final ch = PhysicsCatalog.current.chapterOfLevel(e.id) ?? 1;
    return '$label（${physicsLessons[ch]![lesson - 1]}）';
  }

  // 各单元的入口步骤按目录 steps 顺序生成（PH-IN-21）；复习与 Boss 的 lesson 为 0，放章尾。
  List<_Item> _itemsOf(int ch, List<LevelIndexEntry> data) {
    final unit = PhysicsCatalog.current.unit(ch);
    final byId = {for (final e in data) e.id: e};
    final chapterData = [
      for (final l in unit.levels)
        if (byId[l.id] != null) byId[l.id]!,
    ];
    int lessonOf(String id) => dataLevelLesson[id] ?? 1;
    // 同一课的题分几组时每组一个入口：第一组沿用原键，后面的组键加 -g<组名>（PH-IN-195）。
    List<String?> groupsOf(String id, int l) {
      final g = unit.levels
          .where((x) => x.id == id)
          .expand((x) => x.lessonGroups[l] ?? const <String>[])
          .toList();
      return g.isEmpty ? [null] : g;
    }

    _Item levelItem(LevelIndexEntry e, int l, String keyBase, String? group) {
      final idx = groupsOf(e.id, l).indexOf(group);
      final multi = groupsOf(e.id, l).length > 1;
      final label = _levelLabel(e, l);
      return (
        key: Key(idx > 0 ? '$keyBase-g$group' : keyBase),
        label: multi ? '$label · 第 ${idx + 1} 组' : label,
        onTap: () => _openDataLevel(e, lesson: l, group: group),
        lesson: l,
      );
    }

    final levels = <_Item>[
      for (final e in chapterData)
        for (final g in groupsOf(e.id, lessonOf(e.id)))
          levelItem(e, lessonOf(e.id), 'entry-level-${e.id}', g),
      // 合并题库在其余各课的入口（同一关卡数据，按课筛选题目）。
      for (final e in chapterData)
        for (final l in lessonExtra[e.id] ?? const <int>[])
          for (final g in groupsOf(e.id, l))
            levelItem(e, l, 'entry-level-${e.id}-l$l', g),
    ];
    final review = (
      key: Key('entry-review-$ch'),
      label: _hub!.fill('reviewLabel', {'title': unit.reviewTitle}),
      onTap: () => _push(
        ReviewLoader(
          chapter: reviewChapters[ch - 1],
          storage: widget.storage,
          userId: widget.userId,
        ),
      ),
      lesson: 0,
    );
    final steps = <_Item>[];
    for (final s in unit.steps) {
      switch (s.type) {
        case 'slice':
          steps.add(
            _sliceItem(
              SliceLevel.values.byName(s.level!),
              s.lesson,
              s.label ?? s.level!,
            ),
          );
        case 'levels':
          steps.addAll(levels);
        default:
          final builder = _pageRegistry[s.page];
          if (builder == null) continue;
          steps.add((
            key: s.key == null ? null : Key(s.key!),
            label: s.label ?? '',
            onTap: () => _push(
              PhysicsSettleScope(
                onSettled: (r) =>
                    _gameSettled(ch, s.lesson, s.page!, unit.code, r),
                child: builder(),
              ),
            ),
            lesson: s.lesson,
          ));
      }
    }
    // 点进任何一课内的入口，就记下「现在在 ch 章第几课」，进玩法页后顶部胶囊据此判定。
    return [
      for (final i in [...steps, review, _boss(ch)])
        (
          key: i.key,
          label: i.label,
          onTap: i.onTap == null
              ? null
              : () {
                  _navCh = ch;
                  _navLesson = i.lesson;
                  return i.onTap!();
                },
          lesson: i.lesson,
        ),
    ];
  }

  // 第一章 P1–P4 闯关项：所在课由目录给出，顺序解锁。
  _Item _sliceItem(SliceLevel level, int lesson, String title) {
    final slice = _progress.slice;
    final open = _sliceOpen(slice, level);
    final label = slice.isPassed(level)
        ? title + _h('clearedSuffix')
        : open
        ? title
        : title + _h('lockedPrevSuffix');
    return (
      key: Key('entry-slice-${level.name}'),
      label: label,
      onTap: open ? () => _open(level) : null,
      lesson: lesson,
    );
  }

  // 单元 → 课 → 该课掌握步骤：每课一个小标题，下列步骤按钮；章尾放复习与 Boss。
  // 课列表：左栏够宽（≥840，如 1905 下的 7/12 栏）时两节并排，否则单列（行宽 ≤560 的课卡不留一大块空白）。
  List<Widget> _lessonSections(int ch, List<_Item> items) {
    final blocks = _lessonBlocks(ch, items);
    return [
      LayoutBuilder(
        builder: (context, c) {
          if (c.maxWidth < 840) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [for (final b in blocks) ...b],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < blocks.length; i += 2)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: Column(children: blocks[i])),
                    const SizedBox(width: 20),
                    Expanded(
                      child: i + 1 < blocks.length
                          ? Column(children: blocks[i + 1])
                          : const SizedBox.shrink(),
                    ),
                  ],
                ),
            ],
          );
        },
      ),
      ..._chapterTail(ch, items),
    ];
  }

  // 课卡只留一个主按钮（学/继续）；练习与闯关收在「练习与闯关」里，点开再选，列表不再一长串。
  List<List<Widget>> _lessonBlocks(int ch, List<_Item> items) => [
    for (var l = 1; l <= physicsLessons[ch]!.length; l++)
      () {
        final practice = items.where((i) => i.lesson == l).toList();
        final open = _isPracticeOpen(ch, l);
        return <Widget>[
          _locate(
            ch,
            l,
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: _lessonTile(ch, l),
            ),
          ),
          if (_learn.containsKey(lessonKey(ch, l)))
            _locate(ch, l, _button(_learnItem(ch, l))),
          if (practice.isNotEmpty)
            _practiceToggle(ch, l, practice.length, open),
          if (open)
            for (final i in practice)
              _locate(
                ch,
                l,
                _button(
                  _practiceLocked(ch, l)
                      ? (
                          key: i.key,
                          label: i.label + _h('learnFirstSuffix'),
                          onTap: null,
                          lesson: i.lesson,
                        )
                      : i,
                ),
              ),
        ];
      }(),
  ];

  Widget _practiceToggle(int ch, int l, int n, bool open) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: InkWell(
      key: Key('entry-practice-toggle-$ch-$l'),
      borderRadius: BorderRadius.circular(14),
      onTap: () => setState(() {
        final k = lessonKey(ch, l);
        if (!_practiceOpen.remove(k)) _practiceOpen.add(k);
      }),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '练习与闯关（$n 项）',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: LxColors.subjectTextColor('physics'),
                  ),
                ),
              ),
              Icon(
                open ? Icons.expand_less_rounded : Icons.expand_more_rounded,
                color: LxColors.subjectTextColor('physics'),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  List<Widget> _chapterTail(int ch, List<_Item> items) => [
    // 章末：复习属于「练」，单列一个「章末练习」小标题；Boss 是闯关，放在它后面。
    for (final i in items.where((i) => i.lesson == 0 && _isReview(i))) ...[
      Padding(
        padding: const EdgeInsets.only(top: 16),
        child: Text(
          _h('reviewSection'),
          key: Key('review-section-$ch'),
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: LxColors.text,
          ),
        ),
      ),
      _locate(ch, 0, _button(i)),
    ],
    for (final i in items.where((i) => i.lesson == 0 && !_isReview(i)))
      _locate(ch, 0, _button(i)),
  ];

  /// 手指按下时先记下当前学习位置（章=单元、课；章末项记为「<单元>-end」），之后任何页面里的「报告问题」据此补单元、课。
  Widget _locate(int ch, int l, Widget child) => Listener(
    behavior: HitTestBehavior.translucent,
    onPointerDown: (_) {
      debugPrint('LOCATE $ch $l');
      final unit = 'ch${ch.toString().padLeft(2, '0')}';
      // 章末的复习、Boss 等不属于某一课：课记为「<单元>-end」，反馈里不留空。
      LearningLocation.enterLesson(
        'physics',
        unit,
        l == 0 ? '$unit-end' : '$unit-l$l',
      );
    },
    child: child,
  );

  bool _isReview(_Item i) => '${i.key}'.contains('entry-review-');

  // 考试：本课「学」「练」两盏灯都亮才算够开考（≈2★）；没到不锁，只提示。
  bool _lessonReadyForExam(int ch, int l) {
    final lamps = _lampsOf(ch, l);
    return lamps.learn && lamps.practice;
  }

  ExamReadiness _examReadiness(Iterable<int> chapters) => physicsExamReadiness(
    chapters: chapters,
    lessonReady: _lessonReadyForExam,
    lessonCount: (ch) => physicsLessons[ch]!.length,
    unlockAll: widget.unlockAll,
  );

  Future<void> _openExam(ExamScope scope, String title) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final spec = await loadPhysicsExamSpec();
      final unitIds = [for (final u in spec.unitsIn(scope)) u.unitId];
      final bank = await loadPhysicsExamBank(unitIds);
      if (!mounted) return;
      if (bank.isEmpty || unitIds.isEmpty) {
        messenger.showSnackBar(const SnackBar(content: Text('这场考试还在准备')));
        return;
      }
      final chapters = [
        for (var ch = 1; ch <= physicsChapterCount; ch++)
          if (unitIds.contains(PhysicsCatalog.current.unitKey(ch))) ch,
      ];
      await openPhysicsExam(
        context,
        userId: widget.userId,
        storage: widget.storage,
        scope: scope,
        title: title,
        spec: spec,
        bank: bank,
        readiness: _examReadiness(chapters),
        sync: widget.examSyncFor?.call(spec),
        onStudyLesson: (key) {
          for (final ch in chapters) {
            for (var l = 1; l <= physicsLessons[ch]!.length; l++) {
              if (lessonKey(ch, l) == key) {
                if (_learn.containsKey(key)) _openLearn(ch, l);
                return;
              }
            }
          }
        },
      );
    } catch (_) {
      messenger.showSnackBar(const SnackBar(content: Text('考试暂时打不开，请稍后再试')));
    }
  }

  Widget _examButton(Key key, String label, ExamScope scope, String title) =>
      Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Align(
          alignment: Alignment.centerLeft,
          child: LxButton.secondary(
            key: key,
            label: label,
            expand: false,
            onPressed: () => _openExam(scope, title),
          ),
        ),
      );

  // 三盏灯统一走共享判定（PH-IN-155）：闯灯只看本课的闯关（slice）步骤是否全部通过，
  // 本课没有闯关则没有闯灯；整章 Boss 不再算到每一课上。
  LessonLampState _lampsOf(int ch, int l) {
    final k = lessonKey(ch, l);
    final practiced = _progress.lessonSteps
        .where((s) => s.startsWith('$k:') && s != '$k:learn')
        .isNotEmpty;
    final slices = [
      for (final s in PhysicsCatalog.current.unit(ch).steps)
        if (s.type == 'slice' && s.lesson == l)
          SliceLevel.values.byName(s.level!),
    ];
    return judgeLessonLamps(
      LessonLampFacts(
        learned: _learned(k),
        practiced: practiced,
        dared: slices.isNotEmpty && slices.every(_progress.slice.isPassed),
        hasLearn: _learn.containsKey(k),
        hasDare: slices.isNotEmpty,
      ),
    );
  }

  // 「完成」只有一个口径：学完且练到 1 星（有通过的练习步骤），闯不计。
  // 横幅、进度环、右栏对勾、单元页计数、课卡状态全部走这里。
  bool _practiced(int ch, int l) {
    final k = lessonKey(ch, l);
    return _progress.lessonSteps.any(
      (s) => s.startsWith('$k:') && s != '$k:learn',
    );
  }

  bool _lessonDone(int ch, int l) =>
      _learned(lessonKey(ch, l)) && _practiced(ch, l);

  int _doneIn(int ch) => [
    for (var l = 1; l <= physicsLessons[ch]!.length; l++)
      if (_lessonDone(ch, l)) l,
  ].length;

  Widget _unitLearned(int ch) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Text(
      _hub!.fill('unitLearned', {
        'n': _doneIn(ch),
        'm': physicsLessons[ch]!.length,
      }),
      key: Key('unit-learned-$ch'),
      style: const TextStyle(fontSize: 14, color: LxColors.text),
    ),
  );

  // 课卡（PH-IN-101）：共通 UnitTile——缩略图、状态、学练闯三盏灯；点开先到「学」。
  Widget _lessonTile(int ch, int l) {
    final k = lessonKey(ch, l);
    final lamps = _lampsOf(ch, l);
    final done = _lessonDone(ch, l);
    final started =
        _learned(k) ||
        _practiced(ch, l) ||
        lamps.status != LessonLampStatus.notStarted;
    return LessonCard(
      key: Key('lesson-$ch-$l'),
      subject: 'physics',
      title: _lessonHeading(ch, l),
      // 每节课用自己的序号徽标：章场景图只在章标题处出现一次，不再每节课重复同一张章图。
      lead: LessonCard.thumb(
        SceneAssets.lessonOrUnit('physics', ch, l),
        key: Key('lesson-thumb-$ch-$l'),
      ),
      subtitle: done ? '已完成' : (started ? '进行中' : '未开始'),
      trailing: done ? '✓' : null,
      bottom: LessonLampRow(
        learned: lamps.learn,
        practiced: lamps.practice,
        challenged: lamps.dare,
        lampHints: physicsLampHints(lamps, unlockAll: widget.unlockAll),
      ),
      onTap: _learn.containsKey(k) ? () => _openLearn(ch, l) : null,
    );
  }

  // 课标题：只写课名；进度由课卡上的三盏灯和状态标签表达，不再在标题后追加「已通过 N 步」
  // （手机上会把课名挤成「…」）。
  String _lessonHeading(int ch, int l) => lessonTitle(ch, l);

  Widget _button(_Item i) {
    // 标签本身已写明「已通过」时不再拼一遍状态，只留一处。
    final selfDone =
        i.label.endsWith(_h('clearedSuffix')) ||
        i.label.endsWith(_h('doneSuffix'));
    final status = selfDone ? null : _statusOf(i);
    final label = status == null ? i.label : '${i.label}  · $status';
    final isLearn = '${i.key}'.contains('entry-learn-');
    final enabled = i.onTap != null;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Opacity(
        opacity: enabled ? 1 : 0.55,
        child: Semantics(
          button: true,
          enabled: enabled,
          label: label,
          excludeSemantics: true,
          child: Material(
            color: isLearn && enabled
                ? LxColors.subjectGradient('physics').colors.first
                : Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: isLearn && enabled
                  ? BorderSide.none
                  : const BorderSide(color: LxColors.outline),
            ),
            child: InkWell(
              key: i.key,
              borderRadius: BorderRadius.circular(14),
              onTap: i.onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        label,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: isLearn && enabled
                              ? Colors.white
                              : LxColors.text,
                        ),
                      ),
                    ),
                    if (enabled)
                      Icon(
                        Icons.chevron_right_rounded,
                        color: isLearn ? Colors.white : LxColors.text,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // 「继续学习」目标：第一个未通过且可进入的步骤（先学后练，PH-IN-101）；返回所在章与目标。
  ({int chapter, _Item? target}) _continueTarget(List<LevelIndexEntry> data) {
    int? chapter;
    _Item? target;
    for (var ch = 1; ch <= physicsChapterCount && target == null; ch++) {
      if (!_chapterOpen(ch)) continue;
      chapter ??= ch;
      final items = _itemsOf(ch, data);
      // 先学后练（PH-IN-101）：每课先看「学」，未学完的课「继续学习」先进「学」。
      final candidates = <_Item>[
        for (var l = 1; l <= physicsLessons[ch]!.length; l++) ...[
          if (_learn.containsKey(lessonKey(ch, l)) &&
              !_learned(lessonKey(ch, l)))
            _learnItem(ch, l),
          ...items.where((i) => i.lesson == l),
        ],
        ...items.where((i) => i.lesson == 0),
      ];
      for (final i in candidates) {
        if (i.onTap != null && _statusOf(i) == null) {
          chapter = ch;
          target = i;
          break;
        }
      }
    }
    return (chapter: chapter ?? 1, target: target);
  }

  /// 全册课数与已完成课数（口径见 [_lessonDone]；不显示题量）。
  int get _totalLessons =>
      [for (var ch = 1; ch <= physicsChapterCount; ch++) ...physicsLessons[ch]!]
          .length;

  int get _learnedLessons =>
      [for (var ch = 1; ch <= physicsChapterCount; ch++) _doneIn(ch)]
          .fold(0, (a, b) => a + b);

  /// 物理横幅上的深色字（在浅蓝底与白色底衬上 ≥ 4.5:1，实测约 14:1）。
  static const Color _bannerInk = Color(0xFF0B2A4A);

  // 本章场景图（完整不裁切）：优先 SceneAssets.unit，没有退回学科横幅图。
  Widget? _sceneArt(int ch, {AlignmentGeometry alignment = Alignment.center}) =>
      SceneAssets.unit('physics', ch, alignment: alignment) ??
      SceneAssets.banner('physics', alignment: alignment);

  // 场景横幅：宽屏左文右图（本章场景图按原比例整幅放右侧，左缘渐隐，主体不被切）；
  // 手机上图在上、文字与进度条在下的实底卡片，进度条不压在图上。没有图时退回物理主题色 + 乐乐。
  // 标题写「接下来学哪一节」，章名只在下面的章标题处出现一次。
  Widget _banner(List<LevelIndexEntry> data) {
    final cur = _continueTarget(data);
    final target = cur.target;
    // 横幅数的是横幅上这一章：已完成 N / M 课（完成＝学完且练到 1★）；全册数字在右侧进度环。
    final total = physicsLessons[cur.chapter]!.length;
    final done = _doneIn(cur.chapter);
    final lessonNo = target?.lesson ?? 0;
    // 标题写「第一章 机械运动」，小字写「接着学：第 N 节 …」。
    final title = _chapterName(cur.chapter);
    final next = lessonNo > 0
        ? '接着学：${lessonTitle(cur.chapter, lessonNo)}'
        : null;
    final art = _sceneArt(cur.chapter);
    final ink = art == null ? Colors.white : _bannerInk;
    final started = done > 0 || _progress.lessonSteps.isNotEmpty;
    final character =
        SceneAssets.character('ph_chen_explain') ??
        const Mascot(MascotPose.cheer, size: 200);

    // 进度条上方一行：已完成 N / M 课（完成＝学完且练过）。
    Widget bar(Color track) => total > 0
        ? Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text(
                    '已完成 $done / $total 课',
                    key: const Key('physics-done-count'),
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: ink,
                    ),
                  ),
                ),
                ClipRRect(
                  borderRadius: BorderRadius.circular(5),
                  child: Stack(
                    children: [
                      Container(height: 10, color: track),
                      FractionallySizedBox(
                        widthFactor: (done / total).clamp(0.0, 1.0),
                        child: Container(height: 10, color: ink),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          )
        : const SizedBox.shrink();

    Widget button() => Align(
      alignment: Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: LxButton.secondary(
          key: const Key('physics-continue'),
          label: started ? '继续学习' : '开始学习',
          onPressed: () {
            // 直达的步骤也要记位置，之后页面里的「报告问题」才带单元和课。
            final t = cur.target;
            if (t == null) return;
            final unit = 'ch${cur.chapter.toString().padLeft(2, '0')}';
            LearningLocation.enterLesson(
              'physics',
              unit,
              t.lesson == 0 ? '$unit-end' : '$unit-l${t.lesson}',
            );
            t.onTap?.call();
          },
        ),
      ),
    );

    final sub = next;
    if (MediaQuery.sizeOf(context).width < 700) {
      return ClipRRect(
        key: const Key('physics-banner'),
        borderRadius: BorderRadius.circular(LxTheme.largeCardRadius),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: LxColors.gradientOf('physics')),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (art != null) AspectRatio(aspectRatio: 2.4, child: art),
              Container(
                color: const Color(0xFFEAF6FC),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        SizedBox(width: 56, height: 72, child: character),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title,
                                style: const TextStyle(
                                  fontSize: 20,
                                  height: 1.25,
                                  fontWeight: FontWeight.w800,
                                  color: _bannerInk,
                                ),
                              ),
                              if (sub != null)
                                Text(
                                  sub,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    color: _bannerInk,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    bar(const Color(0x330B2A4A)),
                    button(),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }
    return SceneBanner(
      key: const Key('physics-banner'),
      minHeight: 240,
      colors: art == null
          ? LxColors.gradientOf('physics')
          : const [Color(0xFFA9DDF5), Color(0xFFCDE9C6)],
      title: title,
      subtitle: sub,
      background: art == null
          ? null
          : Align(
              alignment: Alignment.centerRight,
              child: AspectRatio(
                aspectRatio: 2.4,
                child: ShaderMask(
                  blendMode: BlendMode.dstIn,
                  shaderCallback: (r) => const LinearGradient(
                    colors: [Color(0x00FFFFFF), Color(0xFFFFFFFF)],
                    stops: [0.0, 0.2],
                  ).createShader(r),
                  child: art,
                ),
              ),
            ),
      textBackdrop: art == null ? null : const Color(0xCCFFFFFF),
      titleColor: ink,
      subtitleColor: ink,
      character: character,
      characterSize: 176,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            bar(
              art == null ? const Color(0x4DFFFFFF) : const Color(0x330B2A4A),
            ),
            button(),
          ],
        ),
      ),
    );
  }

  /// 右侧进度卡：进度环（已学 N / 总课数）+ 等级经验 + 知识卡册 + 当前章各课（对勾＝已学）。
  Widget _progressCard(int ch) {
    final hub = _hub!;
    final color = LxColors.subjectColor('physics');
    final lessons = physicsLessons[ch]!;
    return LxCard(
      key: const Key('physics-progress-card'),
      large: true,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              ProgressRing(
                done: _learnedLessons,
                total: _totalLessons,
                size: 88,
                color: color,
                trackColor: LxColors.subjectTint('physics'),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      hub.fill('level', {'level': _growth.level}),
                      key: const Key('physics-level'),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: LxColors.text,
                      ),
                    ),
                    const SizedBox(height: 8),
                    XpBar(
                      key: const Key('physics-xp-bar'),
                      current: _growth.xpInLevel,
                      total: _growth.xpForThisLevel,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            hub.fill('progress', {
              'passed': _progress.bosses.length,
              'total': physicsChapterCount,
            }),
            key: const Key('physics-progress'),
            style: const TextStyle(
              fontSize: 14,
              height: 1.4,
              color: LxColors.textSecondary,
            ),
          ),
          if (_learn.isNotEmpty) ...[
            const SizedBox(height: 12),
            LxButton.secondary(
              key: const Key('entry-album'),
              onPressed: _openAlbum,
              label: hub['album'],
            ),
          ],
          const SizedBox(height: 16),
          Text(
            '${_chapterName(ch)} · ${lessons.length} 节',
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: LxColors.text,
            ),
          ),
          const SizedBox(height: 6),
          for (var l = 1; l <= lessons.length; l++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Icon(
                    _lessonDone(ch, l)
                        ? Icons.check_circle_rounded
                        : Icons.radio_button_unchecked_rounded,
                    size: 20,
                    color: _lessonDone(ch, l) ? color : LxColors.textSecondary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      lessons[l - 1],
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        color: LxColors.text,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  /// 左栏：各章标题 + 本章课卡（章标题处用本章场景图）。
  Widget _chapterList(List<LevelIndexEntry> data, AsyncSnapshot snapshot) {
    final hub = _hub!;
    final slice = _progress.slice;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (snapshot.hasError)
          const Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: EntryText('levelsLoadFailed'),
          ),
        for (var ch = 1; ch <= physicsChapterCount; ch++) ...[
          Padding(
            padding: EdgeInsets.only(top: ch == 1 ? 0 : 20),
            child: Opacity(
              opacity: _chapterOpen(ch) ? 1 : 0.55,
              child: Row(
                children: [
                  _chapterThumb(ch),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _chapterOpen(ch)
                          ? _chapterName(ch)
                          : hub.fill('chapterLocked', {
                              'name': _chapterName(ch),
                            }),
                      key: Key('chapter-$ch'),
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: LxColors.text,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_chapterOpen(ch)) ...[
            if (ch == 1 &&
                slice.badgeEarned &&
                PhysicsCatalog.current.unit(ch).badge.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  hub.fill('badge', {
                    'badge': PhysicsCatalog.current.unit(ch).badge,
                  }),
                ),
              ),
            if (PhysicsCatalog.current.unit(ch).storyFilm != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: KeyedSubtree(
                  key: Key('story-film-$ch'),
                  child: StoryFilmCard(
                    film: PhysicsCatalog.current.unit(ch).storyFilm,
                    onOpen: () => _openStoryFilm(ch),
                    // 没有封面（或取不到）时用本章场景图，不再是灰块。
                    fallbackCover:
                        SceneAssets.unit('physics', ch) ??
                        DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LxColors.subjectGradient('physics'),
                          ),
                          child: const Center(
                            child: Icon(
                              Icons.play_circle_fill,
                              color: Colors.white,
                              size: 32,
                            ),
                          ),
                        ),
                  ),
                ),
              ),
            _unitLearned(ch),
            ..._lessonSections(ch, _itemsOf(ch, data)),
            _examButton(
              Key('entry-unit-exam-$ch'),
              '单元测试',
              ExamScope.unit(PhysicsCatalog.current.unitKey(ch)),
              '${_chapterName(ch)} 单元测试',
            ),
          ],
        ],
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            _examButton(
              const Key('entry-midterm-exam'),
              '期中考试',
              const ExamScope.midterm(),
              '期中考试',
            ),
            _examButton(
              const Key('entry-final-exam'),
              '期末考试',
              const ExamScope.final_(),
              '期末考试',
            ),
          ],
        ),
      ],
    );
  }

  // 入口右侧的进度提示（PH-IN-12）：已通过 / 未开放；其余不显示。
  String? _statusOf(_Item i) {
    if (i.label.endsWith(_h('clearedSuffix')) ||
        i.label.endsWith(_h('doneSuffix'))) {
      return _h('statusDone');
    }
    if (i.onTap == null) return _h('statusLocked');
    return null;
  }

  @override
  Widget build(BuildContext context) {
    if (!_catalogReady || _hub == null) {
      return LessonScaffold(
        subject: 'physics',
        title: _hub?['title'] ?? '',
        phase: 1,
        onClose: widget.onExit,
        body: const LxEmptyState(message: '正在准备物理课程…'),
      );
    }
    final width = MediaQuery.sizeOf(context).width;
    return Scaffold(
      backgroundColor: LxColors.background,
      appBar: AppBar(
        title: Text(_hub!['title']),
        leading: IconButton(
          key: const Key('lesson-close'),
          icon: const Icon(Icons.arrow_back),
          tooltip: '退出',
          onPressed: widget.onExit,
        ),
      ),
      body: FutureBuilder<List<LevelIndexEntry>>(
        future: _dataLevels,
        builder: (context, snapshot) {
          final data = snapshot.data ?? const <LevelIndexEntry>[];
          final cur = _continueTarget(data);
          return Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              // 版心分档：1000–1599 为 1200，≥1600 为 1580 且文字 ×1.15（LxTheme）。
              constraints: BoxConstraints(
                maxWidth: LxTheme.contentWidthFor(
                  width,
                  narrow: double.infinity,
                ).clamp(0, 1580).toDouble(),
              ),
              child: LxTheme.ultraScaled(
                context,
                ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    _banner(data),
                    const SizedBox(height: 16),
                    // 宽屏：左章/节列表、右进度卡；窄屏单列：列表在上，进度卡排在后面。
                    TwoColumnLayout(
                      sideOnTopWhenNarrow: false,
                      gap: 20,
                      main: _chapterList(data, snapshot),
                      side: _progressCard(cur.chapter),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// 读取望远镜工坊数据后进入页面；读取中显示进度，失败时提示。
class _TelescopeLoader extends StatelessWidget {
  const _TelescopeLoader();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<TelescopeData>(
      future: DefaultAssetBundle.of(context)
          .loadString(physicsData('ch05-workshop-telescope.json'))
          .then(parseTelescopeData),
      builder: (context, snapshot) {
        if (snapshot.hasData) {
          return Ch05WorkshopTelescopePage(data: snapshot.data!);
        }
        return LessonScaffold(
          subject: 'physics',
          title: '',
          phase: 1,
          onClose: () => Navigator.of(context).maybePop(),
          body: Center(
            child: snapshot.hasError
                ? const EntryText('questionsLoadFailed')
                : const CircularProgressIndicator(),
          ),
        );
      },
    );
  }
}

Widget _buildReflection(ReflectionData d) =>
    Ch04ReflectionObservationPage(data: d);
Widget _buildSublimation(SublimationLevel l) => Ch03SublimationPage(level: l);
Widget _buildLens(LensData d) => Ch05LensImageObservationPage(data: d);

/// 读取观测关 JSON 后进入页面；读取中显示进度，失败时提示。
class _AssetLoader<T> extends StatelessWidget {
  const _AssetLoader({
    required this.asset,
    required this.parse,
    required this.pageOf,
  });

  final String asset;
  final T Function(String) parse;
  final Widget Function(T) pageOf;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<T>(
      future: DefaultAssetBundle.of(context).loadString(asset).then(parse),
      builder: (context, snapshot) {
        if (snapshot.hasData) return pageOf(snapshot.data as T);
        return LessonScaffold(
          subject: 'physics',
          title: '',
          phase: 1,
          onClose: () => Navigator.of(context).maybePop(),
          body: Center(
            child: snapshot.hasError
                ? const EntryText('questionsLoadFailed')
                : const CircularProgressIndicator(),
          ),
        );
      },
    );
  }
}

/// 读取第一章观测关数据后进入页面（取第一个场景）；读取中显示进度，失败时提示。
class _Ch01ObservationLoader extends StatelessWidget {
  const _Ch01ObservationLoader();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<(List<ObservationScenario>, Map<String, dynamic>)>(
      future: DefaultAssetBundle.of(context)
          .loadString(physicsData('ch01_observation.json'))
          .then((s) => (parseObservationScenarios(s), parseObservationUi(s))),
      builder: (context, snapshot) {
        if (snapshot.hasData) {
          return Ch01ObservationPage(
            scenario: snapshot.data!.$1.first,
            ui: snapshot.data!.$2,
          );
        }
        return LessonScaffold(
          subject: 'physics',
          title: '',
          phase: 1,
          onClose: () => Navigator.of(context).maybePop(),
          body: Center(
            child: snapshot.hasError
                ? const EntryText('questionsLoadFailed')
                : const CircularProgressIndicator(),
          ),
        );
      },
    );
  }
}

/// 第二轮游戏页接过关考验（R10）：按 check_mapping.json 取该游戏的第一条题库；
/// 映射读不到时照常进入游戏、不挂考验。同一游戏的其余题库待页面支持多考验后再接。
class _CheckedGame extends StatelessWidget {
  const _CheckedGame(
    this.gameId,
    this.pageOf, {
    this.knowledgeIds,
    this.seed = 0,
    this.mappingGameId,
  });

  /// 考验题改取 check_mapping 里另一条映射（如摄影棚各场景用自己的题库，不与概念关重复）。
  final String? mappingGameId;

  /// 同一题库被几个入口共用时，各用不同种子抽题，考验题不重复。
  final int seed;

  final String gameId;

  /// 只出这几个知识点的题（如光路台在第 2 课场景只考反射）；为空用映射表里配的。
  final List<String>? knowledgeIds;
  final Widget Function(CheckSpec? check, VoidCallback onPassed) pageOf;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<CheckSpec?>(
      future: loadPhysicsString(physicsData('check_mapping.json'))
          .then<CheckSpec?>((s) {
            final m = parseCheckMapping(jsonDecode(s));
            final l = m.forGame(mappingGameId ?? gameId);
            if (l.isEmpty) return null;
            final spec = l.first.spec;
            final only = knowledgeIds;
            if (only == null && seed == 0 && mappingGameId == null) return spec;
            return CheckSpec(
              bankId: spec.bankId,
              count: spec.count,
              knowledgeIds: only ?? spec.knowledgeIds,
              seed: seed,
            );
          })
          .catchError((Object _) => null),
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        return pageOf(snapshot.data, () {});
      },
    );
  }
}

/// 用已合格的操作游戏当章 Boss：每个场景做成（命中）计一关；
/// 若配了 [recapAsset]，还要做完一组「练一练」选择题（补上游戏里没练到的知识点）才算过 Boss。
/// 页头写 Boss 的名字（「闯」阶段）；打完弹出「击败 Boss」战果，可回到课或再玩一轮。
class GameBoss extends StatefulWidget {
  const GameBoss({
    super.key,
    required this.needed,
    required this.onPassed,
    required this.pageOf,
    this.recapAsset,
    this.title = 'Boss',
  });

  final int needed;
  final VoidCallback onPassed;
  final Widget Function(TemplateDone done, String title) pageOf;

  /// 练一练题库文件名（ChoiceLevel 格式）；为空则只看游戏场景。
  final String? recapAsset;

  /// Boss 的名字，用作页头。
  final String title;

  @override
  State<GameBoss> createState() => GameBossState();
}

class GameBossState extends State<GameBoss> {
  final Set<String> _hits = {};

  /// 每个场景第一次做成时是否一次做成（misses 为 0），供战果页算星。
  final Map<String, bool> _firstTry = {};
  bool _passed = false;
  late bool _recapDone = widget.recapAsset == null;
  Timer? _defeatTimer;

  /// 练一练的题数，用于横幅写明是哪一项；没读到就不写题数。
  int? _recapCount;

  @override
  void initState() {
    super.initState();
    final asset = widget.recapAsset;
    if (asset != null) {
      loadPhysicsString(physicsData(asset)).then((raw) {
        final n = const ChoiceLevelLoader().parseLevel(raw).questions.length;
        if (mounted) setState(() => _recapCount = n);
      }, onError: (Object _) {});
    }
  }

  @override
  void dispose() {
    _defeatTimer?.cancel();
    super.dispose();
  }

  void _check() {
    if (!_passed && _recapDone && _hits.length >= widget.needed) {
      _passed = true;
      widget.onPassed();
      // 稍等一下，让玩法页自己的「做对了」反馈先露一下脸，再弹战果。
      _defeatTimer = Timer(const Duration(milliseconds: 900), () {
        if (mounted) _showDefeat();
      });
    }
  }

  void _done(TemplateResult r) {
    if (!r.hit) return;
    if (!mounted) return;
    // 横幅里的「已做成 n/N 关」要跟着更新，否则学生以为没记上。
    setState(() {
      _hits.add(r.sceneId);
      _firstTry.putIfAbsent(r.sceneId, () => r.misses == 0);
    });
    _check();
  }

  void _showDefeat() {
    Navigator.of(context).push(
      physicsRoute(
        LessonScaffold(
          subject: 'physics',
          title: widget.title,
          phase: 2,
          onClose: () => Navigator.of(context).maybePop(),
          body: PhysicsSettlement(
            key: const Key('boss-defeated'),
            results: _firstTry.values.toList(),
            summaryLine: '击败 Boss！${_hits.length} 关全部做成。',
            onReplay: () => Navigator.of(context).pop(),
            onBackToLesson: () {
              Navigator.of(context).pop(); // 关掉战果页
              Navigator.of(context).maybePop(); // 回到课
            },
          ),
        ),
      ),
    );
  }

  Future<void> _openRecap() async {
    final asset = widget.recapAsset!;
    try {
      final level = const ChoiceLevelLoader().parseLevel(
        await loadPhysicsString(physicsData(asset)),
      );
      final lamp = await loadLampTexts();
      if (!mounted) return;
      await Navigator.of(context).push(
        physicsRoute(
          ChoiceLevelPage(
            lampTexts: lamp,
            level: level,
            onFinished: () {
              if (!mounted) return;
              setState(() => _recapDone = true);
              _check();
            },
          ),
        ),
      );
    } on Object {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(physicsToast('练一练暂时没有加载出来，请稍后再试。'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final game = widget.pageOf(_done, widget.title);
    if (_recapDone) return game;
    return Column(
      children: [
        Material(
          color: Theme.of(context).colorScheme.secondaryContainer,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '「${widget.title}」要做完它的「练一练」'
                    '${_recapCount == null ? '' : '（$_recapCount 题）'}'
                    '才算过关，战果才计入；游戏里已做成 ${_hits.length}/${widget.needed} 关。',
                    key: const Key('boss-recap-banner'),
                  ),
                ),
                LxButton.secondary(
                  key: const Key('boss-recap-open'),
                  label: '去练一练',
                  expand: false,
                  onPressed: _openRecap,
                ),
              ],
            ),
          ),
        ),
        Expanded(child: game),
      ],
    );
  }
}

/// 页面注册表（PH-IN-21）：目录 steps 里的 `page` 编码 → 页面构造器。
/// 目录只写编码与标题，页面类型在这里登记；新增册不改此处，只有新增页面类型才登记。
final Map<String, Widget Function()> _pageRegistry = {
  // 第二轮重做游戏（PH-IN-39）：先登记页面编码，目录接线另行排期。
  't1_speed_track': () => _CheckedGame(
    'speed_track',
    (c, f) => SpeedTrackPage(check: c, onCheckPassed: f),
  ),
  // 课本「测量小车的平均速度」完整步骤：全程→挡板移到中点→算下半程。
  'p2_slope_lab': () => const P2SlopeLabLoader(),
  't1_frame_window': () => const FrameWindowPage(),
  // PH-IN-108：第二章第 3 课调音台改成「先自己调，再听着判断」，不再与第 2 课练重复。
  't1_pitch_studio': () => const PitchStudioLoader(),
  't1_pitch_console': () => _CheckedGame(
    'pitch_console',
    (c, f) => PitchConsolePage(check: c, onCheckPassed: f),
  ),
  't2_light_path': () => _CheckedGame(
    't2_light',
    (c, f) => T2LightPathPage(check: c, onCheckPassed: f),
  ),
  // PH-IN-81：第二章第 1 节（声音的产生与传播）的练落在调音台「调大振幅，声音变响」场景。
  't1_pitch_console_vibration': () => _CheckedGame(
    'pitch_console',
    (c, f) => PitchConsolePage(check: c, onCheckPassed: f, sceneId: 'l1'),
    seed: 1,
  ),
  // PH-IN-73：第四章第 2、3 课的练直接落在光路台对应场景（反射→转镜引光，平面镜→摆蜡烛对准像）。
  't2_light_reflect': () => _CheckedGame(
    't2_light',
    (c, f) => T2LightPathPage(check: c, onCheckPassed: f, sceneId: 'r1'),
    knowledgeIds: const ['ch04-l2'],
  ),
  't2_light_mirror': () => _CheckedGame(
    't2_light',
    (c, f) => T2LightPathPage(check: c, onCheckPassed: f, sceneId: 'm1'),
    knowledgeIds: const ['ch04-l3'],
  ),
  't2_camera_studio': () => _CheckedGame(
    'camera_studio',
    (c, f) => CameraStudioPage(check: c, onCheckPassed: f),
  ),
  // PH-IN-73：第五章第 2、4 课的练直接落在摄影棚对应场景（照相机 c3、投影仪 p3、放大镜 m3；与透镜台总览的 c1、p1、m1 参数不同，PH-IN-174）。
  't2_camera_photo': () => _CheckedGame(
    'camera_studio',
    (c, f) => CameraStudioPage(check: c, onCheckPassed: f, sceneId: 'c3'),
    mappingGameId: 'camera_studio_scene',
    knowledgeIds: const ['cam-c1'],
    seed: 1,
  ),
  't2_camera_projector': () => _CheckedGame(
    'camera_studio',
    (c, f) => CameraStudioPage(check: c, onCheckPassed: f, sceneId: 'p3'),
    mappingGameId: 'camera_studio_scene',
    knowledgeIds: const ['cam-p1'],
    seed: 2,
  ),
  't2_camera_magnifier': () => _CheckedGame(
    'camera_studio',
    (c, f) => CameraStudioPage(check: c, onCheckPassed: f, sceneId: 'm3'),
    mappingGameId: 'camera_studio_scene',
    knowledgeIds: const ['cam-m1'],
    seed: 3,
  ),
  't3_gauge': () => const T3GaugePage(),
  't4_curve': () => _CheckedGame(
    'heat_control',
    (c, f) => T4CurvePage(check: c, onCheckPassed: f),
  ),
  // PH-IN-73：第三章第 2、3 课的练直接落在控温台对应场景（熔化→蜡/冰，沸腾→保持沸腾）。
  't4_curve_melt': () => _CheckedGame(
    'heat_control',
    (c, f) => T4CurvePage(
      check: c,
      onCheckPassed: f,
      sceneIds: const ['ice', 'wax', 'freeze'],
      checkSeed: 2,
    ),
    mappingGameId: 'heat_control_scene',
    knowledgeIds: const ['heat-melt'],
  ),
  't4_curve_boil': () => _CheckedGame(
    'heat_control',
    (c, f) => T4CurvePage(
      check: c,
      onCheckPassed: f,
      sceneIds: const ['water', 'keep', 'boil-low'],
      checkSeed: 1,
    ),
    mappingGameId: 'heat_control_scene',
    knowledgeIds: const ['heat-boil'],
  ),
  't4_state_conveyor': () => const StateConveyorPage(),
  // 第六章第 1 课（质量）的练：只称质量（天平读数，砝码加游码），不再与测密度同一场景。
  't6_weigh': () => _CheckedGame(
    'weigh_appraise',
    (c, f) => T6WeighPage(check: c, onCheckPassed: f, sceneId: 'm1'),
  ),
  // PH-IN-73：第六章第 3 课（测密度）的练落在称量台「量体积、称质量、算密度」场景。
  't6_weigh_density': () => _CheckedGame(
    'weigh_appraise',
    (c, f) => T6WeighPage(check: c, onCheckPassed: f, sceneId: 'w1'),
    seed: 1,
  ),
  // PH-IN-73：第六章第 4 课（密度的应用）的练落在称量台鉴宝场景，称、量、算后判断真假。
  't6_weigh_appraise': () => _CheckedGame(
    'weigh_appraise',
    (c, f) => T6WeighPage(check: c, onCheckPassed: f, sceneId: 'w3'),
    seed: 2,
  ),
  'ch01_lab_puzzle': () => const Ch01LabPuzzlePage(),
  'ch01_observation': () => const _Ch01ObservationLoader(),
  'ch02_pitch_observation': () => const Ch02PitchObservationPage(),
  'ch02_workshop_soundproof': () => const Ch02WorkshopSoundproofPage(),
  // PH-IN-110：概念关温度计、透镜改成操作式（拖滑块看液柱、把透镜放进光路看光线）。
  'ch03_temperature': () => const ThermoBenchLoader(),
  'ch03_melting_series': () => const Ch03MeltingSeriesPage(),
  'ch03_boiling_observation': () => const Ch03BoilingObservationPage(),
  'ch03_sublimation': () => _AssetLoader<SublimationLevel>(
    asset: physicsData('ch03-sublimation-concept.json'),
    parse: parseSublimationLevel,
    pageOf: _buildSublimation,
  ),
  'ch03_workshop_kitchen': () => const Ch03WorkshopKitchenPage(),
  'ch04_straight_light_series': () => const Ch04StraightLightSeriesPage(),
  'ch04_reflection_observation': () => _AssetLoader<ReflectionData>(
    asset: physicsData('ch04-observation-reflection.json'),
    parse: parseReflectionData,
    pageOf: _buildReflection,
  ),
  'ch04_mirror_image_series': () => const Ch04MirrorImageSeriesPage(),
  'ch04_refraction_series': () => const Ch04RefractionSeriesPage(),
  'ch04_mirror_aim': () => const Ch04MirrorAimPage(),
  'ch05_lens_concept': () => const LensBenchLoader(),
  // PH-IN-111：第四章第 5 课换成色散与色光调色台，第六章第 2 课换成密度归类练习，去掉重复入口。
  'ch04_color_bench': () => const ColorBenchLoader(),
  'ch06_density_basket': () => const DensityLabLoader(),
  'ch05_lens_image_observation': () => _AssetLoader<LensData>(
    asset: physicsData('ch05-observation-lens-image.json'),
    parse: parseLensData,
    pageOf: _buildLens,
  ),
  'ch05_workshop_telescope': () => const _TelescopeLoader(),
  'ch06_density_observation': () => const Ch06DensityObservationPage(),
};

/// 章 Boss 页面注册表：目录 `boss.page` 编码 → 页面。
// 章 Boss 前的可选故事（沿用旧 Boss 页的做法：回声山谷第 4 段、雾凇工坊全部、宝石称重第 4 段）。
final BossStory _gemBossStory = (
  load: loadGemStory,
  pick: (all) => [all[3]],
  service: echoServiceFor,
  animationKey: echoAnimationKey,
);

Widget _bossPage(
  String code,
  VoidCallback onPassed, {
  String asset = '',
  int chapter = 1,
}) => switch (code) {
  // PH-IN-110：各章 Boss 改为「归类闯关」（拖卡片进筐），只换章数据。
  'ch01_boss' => BasketBossLoader(
    assetName: 'bossbasket-ch01.json',
    chapter: 1,
    onPassed: onPassed,
  ),
  // 第二、三章 Boss 换成已合格的操作玩法（只换数据/场景，不另写引擎）：
  // 第二章连闯调音台全部 5 个场景，第三章连闯控温台熔化、沸腾、凝固与保持沸腾。
  'ch02_boss' => GameBoss(
    needed: 5,
    recapAsset: 'boss-recap-ch02.json',
    title: '第二章 Boss：声现象综合挑战',
    onPassed: onPassed,
    pageOf: (done, title) => _CheckedGame(
      'pitch_console',
      (c, f) => PitchConsolePage(
        check: c,
        onCheckPassed: f,
        onDone: done,
        titleOverride: title,
        phase: 2,
        sceneOrder: const ['b1', 'l2', 'p2', 'l1', 'p1'],
      ),
      seed: 2,
    ),
  ),
  'ch03_boss' => GameBoss(
    needed: 4,
    recapAsset: 'boss-recap-ch03.json',
    title: '第三章 Boss：物态变化综合挑战',
    onPassed: onPassed,
    pageOf: (done, title) => _CheckedGame(
      'heat_control',
      (c, f) => T4CurvePage(
        check: c,
        onCheckPassed: f,
        onDone: done,
        titleOverride: title,
        phase: 2,
        sceneIds: const ['naphthalene', 'rosin', 'hypo', 'soup'],
        checkSeed: 4,
      ),
      mappingGameId: 'heat_control_scene',
      knowledgeIds: const ['heat-boss'],
    ),
  ),
  'ch04_boss' => BasketBossLoader(
    assetName: 'bossbasket-ch04.json',
    chapter: 4,
    onPassed: onPassed,
  ),
  'ch05_boss' => BasketBossLoader(
    assetName: 'bossbasket-ch05.json',
    chapter: 5,
    onPassed: onPassed,
  ),
  'ch06_boss' => BasketBossLoader(
    assetName: 'bossbasket-ch06.json',
    chapter: 6,
    story: _gemBossStory,
    onPassed: onPassed,
  ),
  // 通用归类 Boss：目录 boss.asset 给出数据文件，换册新章不用改代码；
  // 页码未知但写了 asset 时同样按归类 Boss 处理，没有 asset 才显示「暂未开放」。
  _ when asset.isNotEmpty => BasketBossLoader(
    assetName: asset,
    chapter: chapter,
    onPassed: onPassed,
  ),
  _ => Builder(
    builder: (context) => LessonScaffold(
      subject: 'physics',
      title: '',
      phase: 1,
      onClose: () => Navigator.of(context).maybePop(),
      body: const Center(child: EntryText('bossClosed')),
    ),
  ),
};

/// 仅供测试：页面注册表（PH-IN-153 逐入口检查用）。
Map<String, Widget Function()> get pageRegistryForTest => _pageRegistry;
