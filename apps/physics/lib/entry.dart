import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_store.dart';
import 'package:shared/progress/persistent_progress_storage.dart'
    show ProgressStorageHolder;

import 'ch01_boss_page.dart';
import 'ch01_lab_puzzle.dart';
import 'ch01_observation.dart';
import 'ch01_observation_page.dart';
import 'ch03_temperature_page.dart';
import 'ch03_boiling_observation_page.dart';
import 'ch03_boss_page.dart';
import 'ch03_melting_series_page.dart';
import 'ch03_sublimation_page.dart';
import 'ch03_workshop_kitchen_page.dart';
import 'ch04_mirror_image_series_page.dart';
import 'ch04_reflection_observation.dart';
import 'ch04_reflection_observation_page.dart';
import 'ch05_lens_image_observation.dart';
import 'ch05_lens_image_observation_page.dart';
import 'ch06_density_observation_page.dart';
import 'ch04_refraction_series_page.dart';
import 'ch04_straight_light_series_page.dart';
import 'ch02_boss_page.dart';
import 'ch04_boss_page.dart';
import 'ch05_boss_page.dart';
import 'ch06_boss_page.dart';
import 'ch05_lens_concept_page.dart';
import 'data/ch02_boss_questions.dart';
import 'data/ch03_boss_questions.dart';
import 'data/ch04_boss_questions.dart';
import 'data/ch05_boss_questions.dart';
import 'data/ch06_boss_questions.dart';
import 'ch02_pitch_observation_page.dart';
import 'ch05_workshop_telescope.dart';
import 'ch05_workshop_telescope_page.dart';
import 'ch02_workshop_soundproof_page.dart';
import 'story/echo_story.dart';
import 'story/garden_story.dart';
import 'story/gem_story.dart';
import 'story/mirror_maze_story.dart';
import 'choice_level_page.dart';
import 'core/chapter_progress.dart';
import 'core/lessons.dart';
import 'core/physics_assets.dart';
import 'core/slice_progress.dart';
import 'data/ch01_questions.dart';
import 'data/choice_level.dart';
import 'data/level_repository.dart';
import 'main.dart' show FirstSlicePage;
import 'p2_speed_page.dart';
import 'p3_uniform_page.dart';
import 'p4_frame_page.dart';
import 'review/review_loader.dart';
import 'growth/growth.dart';
import 'data/server_sync.dart';
import 'learn/knowledge_album_page.dart';
import 'learn/learn_data.dart';
import 'learn/learn_page.dart';

import 'package:shared/widgets/widgets.dart' show XpBar;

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
  http.Client? httpClient,
  String dataPlatformBaseUrl = dataPlatformBaseUrlFromEnv,
  Future<Map<String, LearnLesson>>? learnData,
  String? edition,
  String? volume,
  PhysicsCatalog? catalog,
}) {
  // hub 以包依赖引用物理时，资源在 packages/lelexue_physics/ 下（见 core/physics_assets.dart）。
  return withPhysicsAssets(
    _CatalogGate(
      catalog: catalog,
      edition: edition,
      volume: volume,
      builder: (cat) => _PhysicsEntry(
        catalog: cat,
        userId: userId,
        onExit: onExit,
        stage: stage,
        storage: storage ?? ProgressStorageHolder.current,
        masterySender:
            masterySender ??
            createPhysicsMasterySender(
              sessionToken: sessionToken,
              baseUrl: dataPlatformBaseUrl,
              client: httpClient,
            ),
        progressSync: PhysicsProgressSync(
          userId: userId.value,
          sessionToken: sessionToken,
          baseUrl: dataPlatformBaseUrl,
          client: httpClient,
        ),
        unlockAll: unlockAll,
        learnData: learnData,
      ),
    ),
  );
}

/// 先读目录（`editions.json` 默认册或 hub 传入的版本与册），再进入入口。
class _CatalogGate extends StatefulWidget {
  const _CatalogGate({
    required this.builder,
    this.catalog,
    this.edition,
    this.volume,
  });

  final PhysicsCatalog? catalog;
  final String? edition;
  final String? volume;
  final Widget Function(PhysicsCatalog) builder;

  @override
  State<_CatalogGate> createState() => _CatalogGateState();
}

class _CatalogGateState extends State<_CatalogGate> {
  late final PhysicsCatalog? _ready =
      widget.catalog ?? cachedPhysicsCatalog(widget.edition, widget.volume);
  late final Future<PhysicsCatalog> _future = _ready != null
      ? Future.value(_ready)
      : loadPhysicsCatalog(edition: widget.edition, volume: widget.volume);

  @override
  Widget build(BuildContext context) => FutureBuilder<PhysicsCatalog>(
    future: _future,
    initialData: _ready,
    builder: (context, snapshot) {
      final cat = snapshot.data;
      if (cat != null) {
        activeCatalog = cat;
        return widget.builder(cat);
      }
      return Scaffold(
        appBar: AppBar(title: const Text('乐乐学·物理')),
        body: Center(
          child: snapshot.hasError
              ? const Text('目录数据读取失败，请稍后再试。')
              : const CircularProgressIndicator(),
        ),
      );
    },
  );
}

class _PhysicsEntry extends StatefulWidget {
  const _PhysicsEntry({
    required this.catalog,
    required this.userId,
    required this.onExit,
    required this.storage,
    this.stage,
    this.masterySender,
    this.progressSync,
    this.unlockAll = physicsUnlockAll,
    this.learnData,
  });

  final PhysicsCatalog catalog;

  /// 学习关数据（测试注入）；为空时读 assets/learn。
  final Future<Map<String, LearnLesson>>? learnData;

  /// 进度上传（S-49-a）；无令牌或未配置地址时不发请求，只存本地。
  final PhysicsProgressSync? progressSync;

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
  ChapterProgress _progress = const ChapterProgress();
  late final ChapterProgressRepository _repo = ChapterProgressRepository(
    widget.storage,
    userId: widget.userId,
  );

  late final PhysicsGrowthRepository _growthRepo = PhysicsGrowthRepository(
    widget.storage,
    userId: widget.userId,
  );
  PhysicsGrowth _growth = const PhysicsGrowth();
  Map<String, LearnLesson> _learn = const {};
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
      final (n, isNew) = next.record(g);
      if (isNew) _publisher.enqueue(g);
      next = n;
    }
    if (identical(next, _growth)) return;
    setState(() => _growth = next);
    _growthRepo.save(next);
    _publisher.flush();
    widget.progressSync?.flush();
    if (next.level > before) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(
          key: const Key('level-up-toast'),
          content: Text('升级了！探索员等级 ${next.level}'),
        ),
      );
    }
  }

  @override
  void initState() {
    super.initState();
    (widget.learnData ?? loadLearnData(widget.catalog)).then((d) {
      if (mounted) setState(() => _learn = d);
    });
    _growthRepo.load().then((g) {
      if (!mounted) return;
      setState(
        () => _growth = PhysicsGrowth(
          xp: g.xp > _growth.xp ? g.xp : _growth.xp,
          granted: {...g.granted, ..._growth.granted},
        ),
      );
    });
    _repo.load().then((p) {
      if (!mounted) return;
      setState(
        () => _progress = ChapterProgress(
          slices: {...p.slices, ..._progress.slices},
          bosses: {...p.bosses, ..._progress.bosses},
          lessonSteps: {..._progress.lessonSteps, ...p.lessonSteps},
          partial: {...p.partial, ..._progress.partial},
        ),
      );
      widget.progressSync?.sync(_progress.toJson());
    });
  }

  bool _chapterOpen(int ch) =>
      widget.unlockAll || _progress.isChapterUnlocked(ch, widget.catalog);

  bool _sliceOpen(SliceProgress slice, SliceLevel level) =>
      widget.unlockAll || slice.isUnlocked(level);

  void _update(ChapterProgress next) {
    setState(() => _progress = next);
    _repo.save(next);
    widget.progressSync?.sync(next.toJson());
  }

  static const _titles = {
    SliceLevel.p1: '赛道测速：刻度尺读数',
    SliceLevel.p2: '测量小车的平均速度',
    SliceLevel.p3: '判断匀速与变速',
    SliceLevel.p4: '选择参照物',
  };

  PhysicsCatalog get _cat => widget.catalog;

  Widget _pageFor(SliceLevel level) {
    switch (level) {
      case SliceLevel.p1:
        return Ch01Loader(builder: (_, q) => FirstSlicePage(questions: q.p1));
      case SliceLevel.p2:
        return Ch01Loader(builder: (_, q) => P2SpeedPage(questions: q.p2));
      case SliceLevel.p3:
        return Ch01Loader(builder: (_, q) => P3UniformPage(questions: q.p3));
      case SliceLevel.p4:
        return Ch01Loader(builder: (_, q) => P4FramePage(questions: q.p4));
    }
  }

  late final LevelRepository _repository = LevelRepository(
    DefaultAssetBundle.of(context),
  );
  late final Future<List<LevelIndexEntry>> _dataLevels = _repository
      .loadIndex();

  Future<void> _openDataLevel(LevelIndexEntry entry, {int? lesson}) async {
    final ChoiceLevel level;
    try {
      level = await _repository.loadLevel(entry);
    } on Object {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('「${entry.entryLabel}」数据读取失败。')));
      return;
    }
    if (!mounted) return;
    // 合并题库按课筛选题目（PH-IN-10）；章号取自关卡 id（chNN-…）。
    final chapter = _cat.levelChapter(entry.id) ?? 1;
    await Navigator.of(context).push(
      physicsRoute(
        ChoiceLevelPage(
          level: lesson == null
              ? level
              : level.forLesson(lessonKey(chapter, lesson)),
          onGoLearn:
              lesson != null && _learn.containsKey(lessonKey(chapter, lesson))
              ? (screen) => _openLearn(chapter, lesson, screen: screen)
              : null,
          initialIndex: lesson == null
              ? 0
              : _progress.partial[lessonStepKey(chapter, lesson, level.id)] ??
                    0,
          onProgress: lesson == null
              ? null
              : (n) {
                  if (mounted) {
                    _update(
                      _progress.withPartial(
                        lessonStepKey(chapter, lesson, level.id),
                        n,
                      ),
                    );
                  }
                },
          onFinished: lesson == null
              ? null
              : () {
                  if (mounted) {
                    _update(
                      _progress.withLessonStep(chapter, lesson, level.id),
                    );
                  }
                },
          story: switch (level.id) {
            'ch02-sound-concept' => echoStory[0],
            'ch02-sound-application' => echoStory[2],
            'ch06-balance-reading' => gemStory[0],
            'ch06-mass-density' => gemStory[1],
            'ch06-density-calculation' => gemStory[2],
            // 第四章「镜子迷宫」、第五章「显微花园」动画故事（PH-406、PH-504）。
            'ch04-application' => mirrorMazeStory[0],
            'ch05-lens-concept' => gardenStory[0],
            'ch05-lens-application' => gardenStory[3],
            _ => null,
          },
        ),
      ),
    );
  }

  Future<void> _open(SliceLevel level) async {
    final passed = await Navigator.of(context)
        .push<bool>(physicsRoute<bool>(_pageFor(level)));
    if (passed == true && mounted) {
      _update(_progress.withSlice(level));
      _grant(grantsForSlice(level.name));
    }
  }

  void _push(Widget page) => Navigator.of(context).push(physicsRoute(page));

  // 章 Boss 通过：记入进度，下一章开放（physics.md 第 3 节）。
  void _bossPassed(int chapter) {
    if (!mounted || _progress.bosses.contains(chapter)) return;
    _update(_progress.withBoss(chapter));
    _grant(grantsForBoss(chapter));
    if (chapter < _cat.unitCount) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(
          key: const Key('chapter-unlocked-toast'),
          content: Text(
            '${_cat.chapterName(chapter)} Boss 通过，'
            '${_cat.chapterName(chapter + 1)}已开放！',
          ),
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

  Future<void> _openLearn(int ch, int lesson, {int screen = 0}) {
    final k = lessonKey(ch, lesson);
    final data = _learn[k];
    if (data == null) return Future.value();
    return Navigator.of(context).push(
      physicsRoute(
        LearnLessonPage(
          title: _cat.lessonTitle(ch, lesson),
          lesson: data,
          initialScreen: screen,
          simBuilder: (id) => id == 'ch01_observation'
              ? const _Ch01ObservationLoader()
              : const SizedBox.shrink(),
          onLearned: () {
            if (mounted && !_learned(k)) {
              _update(_progress.withLessonStep(ch, lesson, 'learn'));
            }
          },
        ),
      ),
    );
  }

  _Item _learnItem(int ch, int lesson) {
    final done = _learned(lessonKey(ch, lesson));
    return (
      key: Key('entry-learn-$ch-$lesson'),
      label: done ? '学：本课学习（已通过）' : '学：本课学习',
      onTap: () => _openLearn(ch, lesson),
      lesson: lesson,
    );
  }

  void _openAlbum() =>
      _push(KnowledgeAlbumPage(catalog: _cat, data: _learn, learned: _learned));

  // 各章 Boss（放在本章最后）。
  _Item _boss(int ch) {
    final label = _cat.unit(ch).bossLabel;
    void onPassed() => _bossPassed(ch);
    final Widget page = switch (ch) {
      1 => Ch01Loader(
        builder: (_, q) => Ch01BossPage(
          questions: q.boss,
          reserve: q.bossReserve,
          onPassed: onPassed,
        ),
      ),
      2 => Ch02BossLoader(
        builder: (_, q) => Ch02BossPage(
          questions: q.formal,
          reserve: q.reserve,
          onPassed: onPassed,
        ),
      ),
      3 => Ch03BossLoader(
        builder: (_, q) => Ch03BossPage(
          questions: q.formal,
          reserve: q.reserve,
          onPassed: onPassed,
        ),
      ),
      4 => Ch04BossLoader(
        builder: (_, q) => Ch04BossPage(
          questions: q.formal,
          reserve: q.reserve,
          onPassed: onPassed,
        ),
      ),
      5 => Ch05BossLoader(
        builder: (_, q) => Ch05BossPage(
          questions: q.formal,
          reserve: q.reserve,
          onPassed: onPassed,
        ),
      ),
      _ => Ch06BossLoader(
        builder: (_, q) => Ch06BossPage(
          questions: q.formal,
          reserve: q.reserve,
          onPassed: onPassed,
        ),
      ),
    };
    final done = _progress.bosses.contains(ch);
    return (
      key: Key('entry-boss-$ch'),
      label: done ? '$label（已通过）' : label,
      onTap: _bossOpen(ch) ? () => _push(page) : null,
      lesson: 0,
    );
  }

  // 集齐本章知识卡才开放章 Boss（只加这一条，章解锁不变）。
  bool _bossOpen(int ch) =>
      widget.unlockAll || chapterCardsComplete(_cat, ch, _learn, _learned);

  // 合并题库在多节出现时，入口名后加节名，避免同名重复（PH-IN-11）。
  String _levelLabel(LevelIndexEntry e, int lesson) {
    if (_cat.levelExtraLessons(e.id).isEmpty) return e.entryLabel;
    final ch = _cat.levelChapter(e.id) ?? 1;
    return '${e.entryLabel}（${_cat.lessonName(ch, lesson)}）';
  }

  // 各章的关卡，每项标注所在课（PH-IN-8 第 2 节）；复习与 Boss 的 lesson 为 0，放章尾。
  List<_Item> _itemsOf(int ch, List<LevelIndexEntry> data) {
    _Item go(int lesson, String label, Widget page, [Key? key]) =>
        (key: key, label: label, onTap: () => _push(page), lesson: lesson);
    final chapterData = [
      for (final e in data)
        if (_cat.levelChapter(e.id) == ch) e,
    ];
    final levels = <_Item>[
      for (final e in chapterData)
        (
          key: Key('entry-level-${e.id}'),
          label: _levelLabel(e, (_cat.levelLesson(e.id) ?? 1)),
          onTap: () => _openDataLevel(e, lesson: (_cat.levelLesson(e.id) ?? 1)),
          lesson: (_cat.levelLesson(e.id) ?? 1),
        ),
      // 合并题库在其余各课的入口（同一关卡数据，按课筛选题目）。
      for (final e in chapterData)
        for (final l in _cat.levelExtraLessons(e.id))
          (
            key: Key('entry-level-${e.id}-l$l'),
            label: _levelLabel(e, l),
            onTap: () => _openDataLevel(e, lesson: l),
            lesson: l,
          ),
    ];
    final review = (
      key: Key('entry-review-$ch'),
      label: '${reviewChapters[ch - 1].title}：间隔复习',
      onTap: () => _push(
        ReviewLoader(
          chapter: reviewChapters[ch - 1],
          storage: widget.storage,
          userId: widget.userId,
        ),
      ),
      lesson: 0,
    );
    final List<_Item> steps;
    switch (ch) {
      case 1:
        steps = [
          for (final level in SliceLevel.values) _sliceItem(level),
          go(
            3,
            '闯：实验室解谜（斜面小车）',
            const Ch01LabPuzzlePage(),
            const Key('entry-ch01-lab-puzzle'),
          ),
          go(
            4,
            '第一章 观测：速度变化（先预测再对照）',
            const _Ch01ObservationLoader(),
            const Key('entry-ch01-observation'),
          ),
          ...levels,
        ];
      case 2:
        steps = [
          ...levels,
          go(2, '第二章 观测：声音的音调（先预测再对照）', const Ch02PitchObservationPage()),
          go(5, '第二章 工坊：隔音房间模型', const Ch02WorkshopSoundproofPage()),
        ];
      case 3:
        steps = [
          go(
            1,
            '第三章 概念：温度与温度计',
            const Ch03TemperaturePage(),
            const Key('entry-ch03-temperature'),
          ),
          ...levels,
          go(2, '第三章 观测：熔化和凝固（先预测再对照）', const Ch03MeltingSeriesPage()),
          go(3, '第三章 观测：水的沸腾（先预测再对照）', const Ch03BoilingObservationPage()),
          go(4, '第三章 概念关：升华和凝华', const Ch03SublimationPage()),
          go(5, '第三章 工坊：厨房中的物态变化', const Ch03WorkshopKitchenPage()),
        ];
      case 4:
        steps = [
          go(1, '第四章 观测：光的直线传播（先预测再对照）', const Ch04StraightLightSeriesPage()),
          go(
            2,
            '第四章 观测：光的反射（先预测再对照）',
            const _AssetLoader<ReflectionData>(
              asset: 'assets/data/ch04-observation-reflection.json',
              parse: parseReflectionData,
              pageOf: _buildReflection,
            ),
          ),
          go(3, '第四章 观测：平面镜成像（先预测再对照）', const Ch04MirrorImageSeriesPage()),
          go(4, '第四章 观测：光的折射（先预测再拖拽光路）', const Ch04RefractionSeriesPage()),
          ...levels,
        ];
      case 5:
        steps = [
          ...levels,
          go(1, '第五章 概念关：透镜的会聚与发散', const Ch05LensConceptPage()),
          go(
            3,
            '第五章 观测：凸透镜成像（先预测再对照）',
            const _AssetLoader<LensData>(
              asset: 'assets/data/ch05-observation-lens-image.json',
              parse: parseLensData,
              pageOf: _buildLens,
            ),
          ),
          go(5, '第五章 工坊：制作望远镜', const _TelescopeLoader()),
        ];
      default:
        steps = [
          ...levels,
          go(3, '第六章 观测：测量液体和固体的密度', const Ch06DensityObservationPage()),
        ];
    }
    return [...steps, review, _boss(ch)];
  }

  // 第一章 P1–P4 闯关项：挂到对应课（P1→1，P4→2，P2/P3→3），顺序解锁。
  _Item _sliceItem(SliceLevel level) {
    final slice = _progress.slice;
    final open = _sliceOpen(slice, level);
    final label = slice.isPassed(level)
        ? '${_titles[level]}（已通关）'
        : open
        ? _titles[level]!
        : '${_titles[level]}（先通过上一关）';
    return (
      key: Key('entry-slice-${level.name}'),
      label: label,
      onTap: open ? () => _open(level) : null,
      lesson: _cat.sliceLesson(level.name)?.$2 ?? 1,
    );
  }

  // 单元 → 课 → 该课掌握步骤：每课一个小标题，下列步骤按钮；章尾放复习与 Boss。
  List<Widget> _lessonSections(int ch, List<_Item> items) => [
    for (var l = 1; l <= _cat.lessonCount(ch); l++) ...[
      Padding(
        padding: const EdgeInsets.only(top: 16),
        child: Text(
          _lessonHeading(ch, l),
          key: Key('lesson-$ch-$l'),
          style: Theme.of(context).textTheme.titleSmall,
        ),
      ),
      _lessonLights(ch, l),
      if (_learn.containsKey(lessonKey(ch, l))) _button(_learnItem(ch, l)),
      for (final i in items.where((i) => i.lesson == l))
        _button(
          _practiceLocked(ch, l)
              ? (
                  key: i.key,
                  label: '${i.label}（先学）',
                  onTap: null,
                  lesson: i.lesson,
                )
              : i,
        ),
    ],
    for (final i in items.where((i) => i.lesson == 0)) _button(i),
  ];

  // 课站点「学、练、闯」三盏灯（PH-IN-18）：学＝学习关已通过；
  // 练＝已通过至少一个练习步骤；闯＝本章 Boss 已通过。不计时、不扣血、不排名。
  Widget _lessonLights(int ch, int l) {
    final k = lessonKey(ch, l);
    final learned = _learned(k);
    final practiced = _progress.lessonSteps
        .where((s) => s.startsWith('$k:') && s != '$k:learn')
        .isNotEmpty;
    final dares = _progress.bosses.contains(ch);
    Widget lamp(String id, String name, bool on) => Padding(
      padding: const EdgeInsets.only(right: 16),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            on ? Icons.circle : Icons.circle_outlined,
            key: Key('light-$id-$ch-$l-${on ? 'on' : 'off'}'),
            size: 16,
            color: on ? Colors.amber : Colors.grey,
          ),
          const SizedBox(width: 4),
          Text(name),
        ],
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        children: [
          lamp('learn', '学', learned),
          lamp('practice', '练', practiced),
          lamp('dare', '闯', dares),
        ],
      ),
    );
  }

  // 课标题；已记录通过步骤的课在标题后注明步数。
  String _lessonHeading(int ch, int l) {
    final n = _progress.lessonStepCount(ch, l);
    return n == 0
        ? _cat.lessonTitle(ch, l)
        : '${_cat.lessonTitle(ch, l)}（已通过 $n 步）';
  }

  Widget _button(_Item i) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: ElevatedButton(
      key: i.key,
      onPressed: i.onTap,
      style: ElevatedButton.styleFrom(
        alignment: Alignment.centerLeft,
        minimumSize: const Size.fromHeight(56),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        textStyle: const TextStyle(fontSize: 16),
      ),
      child: Row(
        children: [
          Expanded(child: Text(i.label)),
          if (_statusOf(i) case final s?)
            Padding(
              padding: const EdgeInsets.only(left: 12),
              child: Text(s, style: const TextStyle(fontSize: 14)),
            ),
        ],
      ),
    ),
  );

  // 入口右侧的进度提示（PH-IN-12）：已通过 / 未开放；其余不显示。
  String? _statusOf(_Item i) {
    if (i.label.endsWith('（已通关）') || i.label.endsWith('（已通过）')) {
      return '✓ 已通过';
    }
    if (i.onTap == null) return '未开放';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final slice = _progress.slice;
    return Scaffold(
      appBar: AppBar(
        title: const Text('乐乐学·物理'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: widget.onExit,
        ),
      ),
      body: FutureBuilder<List<LevelIndexEntry>>(
        future: _dataLevels,
        builder: (context, snapshot) {
          final data = snapshot.data ?? const <LevelIndexEntry>[];
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 840),
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Text(
                    '探索员等级 ${_growth.level}',
                    key: const Key('physics-level'),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  XpBar(
                    key: const Key('physics-xp-bar'),
                    current: _growth.xpInLevel,
                    total: _growth.xpForThisLevel,
                  ),
                  const SizedBox(height: 8),
                  if (_learn.isNotEmpty)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: OutlinedButton(
                        key: const Key('entry-album'),
                        onPressed: _openAlbum,
                        child: const Text('知识卡册'),
                      ),
                    ),
                  Text(
                    '已通过 ${_progress.bosses.length} / ${_cat.unitCount} 章 Boss；'
                    '每章 Boss 通过后开放下一章',
                    key: const Key('physics-progress'),
                  ),
                  if (snapshot.hasError)
                    const Padding(
                      padding: EdgeInsets.only(top: 12),
                      child: Text('关卡数据读取失败，请稍后再试。'),
                    ),
                  for (var ch = 1; ch <= _cat.unitCount; ch++) ...[
                    Padding(
                      padding: const EdgeInsets.only(top: 20),
                      child: Text(
                        _chapterOpen(ch)
                            ? _cat.chapterName(ch)
                            : '${_cat.chapterName(ch)}（通过上一章 Boss 后开放）',
                        key: Key('chapter-$ch'),
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    if (_chapterOpen(ch)) ...[
                      if (ch == 1 && slice.badgeEarned)
                        const Padding(
                          padding: EdgeInsets.only(top: 12),
                          child: Text('已获得「机械运动观测区」徽章（本地预览，尚未上报）。'),
                        ),
                      ..._lessonSections(ch, _itemsOf(ch, data)),
                    ],
                  ],
                ],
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
          .loadString('assets/data/ch05-workshop-telescope.json')
          .then(parseTelescopeData),
      builder: (context, snapshot) {
        if (snapshot.hasData) {
          return Ch05WorkshopTelescopePage(data: snapshot.data!);
        }
        return Scaffold(
          appBar: AppBar(),
          body: Center(
            child: snapshot.hasError
                ? const Text('题目数据读取失败，请稍后再试。')
                : const CircularProgressIndicator(),
          ),
        );
      },
    );
  }
}

Widget _buildReflection(ReflectionData d) =>
    Ch04ReflectionObservationPage(data: d);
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
        return Scaffold(
          appBar: AppBar(),
          body: Center(
            child: snapshot.hasError
                ? const Text('题目数据读取失败，请稍后再试。')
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
    return FutureBuilder<List<ObservationScenario>>(
      future: DefaultAssetBundle.of(context)
          .loadString('assets/data/ch01_observation.json')
          .then(parseObservationScenarios),
      builder: (context, snapshot) {
        if (snapshot.hasData) {
          return Ch01ObservationPage(scenario: snapshot.data!.first);
        }
        return Scaffold(
          appBar: AppBar(),
          body: Center(
            child: snapshot.hasError
                ? const Text('题目数据读取失败，请稍后再试。')
                : const CircularProgressIndicator(),
          ),
        );
      },
    );
  }
}
