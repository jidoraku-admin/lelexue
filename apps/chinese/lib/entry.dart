import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/subject_code.dart';
import 'package:shared/feedback/learning_location.dart';
import 'package:shared/core/stage.dart';
import 'package:shared/core/user_id.dart';
import 'package:shared/exam.dart'
    show ExamHistoryStore, ExamScope, ExamSpec, ExamSync;
import 'package:shared/game_kit/game_kit.dart';
import 'package:shared/progress/persistent_progress_storage.dart';
import 'package:shared/progress/lesson_lamps.dart';
import 'package:shared/progress/progress_store.dart';
import 'package:shared/progress/resume_target.dart';
import 'package:shared/widgets/widgets.dart'
    show
        LessonCard,
        VolumeDoneCard,
        settlementStars,
        LessonPhaseNav,
        LessonScaffold,
        LessonStepsLayout,
        LxButton,
        LxCard,
        LxColors,
        LxEmptyState,
        LxSkeleton,
        LxTheme,
        Mascot,
        MascotPose,
        SceneAssets,
        SceneBanner,
        UnitPageLayout,
        UnitPageSection;

import 'data/asset_paths.dart';
import 'data/char_voice.dart';
import 'data/concept_animations.dart';
import 'data/mastery_sender.dart';
import 'data/progress_sync.dart';
import 'data/story_loader.dart';
import 'data/unit_loader.dart';
import 'exam/chinese_exam.dart';
import 'exam/chinese_exam_sync.dart';
import 'domain/chinese_growth.dart';
import 'domain/chinese_progress.dart';
import 'domain/unit_data.dart';
import 'ui/chinese_settlement.dart' show ChineseSettlementHook;
import 'ui/lesson_lights.dart';
import 'ui/subject_scene.dart';
import 'ui/unit_thumb.dart';
import 'ui/workshop_page.dart';
import 'domain/http_minor_state_transport.dart';
import 'domain/knowledge_map.dart';

import 'package:shared/explain/explain_all.dart' show ExplainLesson;

import 'data/explain_loader.dart';
import 'ui/unit_explain_page.dart';
import 'domain/lesson_learn.dart';
import 'domain/lesson_progress.dart';
import 'domain/mastery.dart';
import 'domain/mastery_publisher.dart';
import 'domain/minor_mode.dart';
import 'domain/radical_pick_adapter.dart';
import 'domain/review_book.dart';
import 'data/chinese_editions.dart';
import 'domain/textbook_toc.dart';
import 'domain/textbook_point_adapter.dart';
import 'data/textbook_point_items.dart';
import 'data/spot_items.dart';
import 'ui/spot_page.dart';
import 'data/after_class_items.dart';
import 'ui/after_class_page.dart';
import 'data/garden_cards.dart';
import 'ui/garden_cards_page.dart';
import 'domain/word_chain_session.dart';
import 'ui/concept_animation_page.dart';
import 'ui/film_or_animation_page.dart';
import 'ui/dictation_page.dart';
import 'ui/growth_panel.dart';
import 'ui/learn_page.dart';
import 'ui/minor_mode_scope.dart';
import 'ui/radical_grid_page.dart';
import 'ui/radical_pick_page.dart';
import 'ui/reading_page.dart';
import 'ui/sentence_fill_page.dart';
import 'ui/story_page.dart';
import 'ui/unit_story_film_page.dart';

import 'package:shared/story_film/story_film_all.dart'
    show StoryFilmBackendFactory, StoryFilmCard, VideoPlayerStoryFilmBackend;

import 'ui/pair_eliminate_page.dart';
import 'ui/word_road_page.dart';
import 'ui/word_tile_page.dart';
import 'domain/word_tile_adapter.dart';
import 'domain/word_tile_data.dart' show WordTileItem;

/// 读取逐题知识点映射（CH-60-c）；读不到时退回空映射（作答走兜底编号）。
Future<ChineseKnowledgeMap> loadChineseKnowledgeMap({
  String edition = defaultChineseEdition,
  String volume = defaultChineseVolume,
}) async {
  for (final k in chineseAssetKeys(
    'chinese-knowledge-points.json',
    edition: edition,
    volume: volume,
  )) {
    try {
      return ChineseKnowledgeMap.fromJson(
        jsonDecode(await rootBundle.loadString(k)) as Map<String, dynamic>,
      );
    } catch (_) {}
  }
  return const ChineseKnowledgeMap.empty();
}

/// 读取掌握度规则（CH-IN-1）：先带包前缀（hub 依赖引用），再不带。
Future<ChineseMastery> loadChineseMastery() async {
  Future<Map<String, dynamic>> read(String n) async {
    Object? last;
    for (final k in [
      'packages/lelexue_chinese/mastery-rules/$n',
      'mastery-rules/$n',
    ]) {
      try {
        return jsonDecode(await rootBundle.loadString(k))
            as Map<String, dynamic>;
      } catch (e) {
        last = e;
      }
    }
    throw last!;
  }

  return ChineseMastery.fromJson(
    await read('chinese.json'),
    await read('chinese-xp.json'),
  );
}

/// 测试环境全部解锁（S-45-z 真人反馈 2026-12-14：测试阶段先不上锁）。
/// 构建时传 `--dart-define=LELEXUE_UNLOCK_ALL=true` 打开；正式版不传，仍按单元顺序开放。
const chineseUnlockAll = bool.fromEnvironment('LELEXUE_UNLOCK_ALL');

/// 单元的学习步骤（chinese.md 第 1 节：字义与词义 → 句中运用 → 举一反三 → 分析主要意思）。
/// 单元内全部步骤通关，即完成本单元验收，开放下一单元（chinese.md 第 1 节「验收」）。
const List<String> chineseSteps = [
  'match',
  'radical',
  'wordchain',
  'sentence',
  'falling',
  'transfer',
  'reading',
];

/// hub 调用的语文入口（契约 #141 第 2 节）。
///
/// 只接收 [userId] 与 [subject]，返回时调用 [onExit]，由 hub 回到入口页。
/// [userId] 由入口保存，供学习进度与计分按 UserId 存取（CH-17-b）。
/// [loader]、[wordChainLoader] 只用于第 1 单元，供测试注入；其他单元按单元号读取。
/// 可选 [edition]、[volume] 为版本与册（S-54-a 第 2.2 节）；null 或读不到时用缺省册。单元数、课、剧情章都读目录（toc.json）。
/// 可选 [stage] 为学生资料中的学段（0029 第 3 条）；null 表示用学科自身起步学段。当前不改变内容（S-19-c）。
Widget buildSubjectEntry({
  required UserId userId,
  required SubjectCode subject,
  required VoidCallback onExit,
  Stage? stage,
  String? edition,
  String? volume,
  Future<TextbookToc> Function()? tocLoader,
  Future<ChineseUnitData> Function()? loader,
  AnswerReporter? onAnswer,
  Future<StoryChapter> Function(int chapter)? storyLoader,
  Future<List<WordChainRound>> Function()? wordChainLoader,
  Future<ChineseMastery> Function()? masteryLoader,
  ProgressStorage? storage,
  ChineseMasterySender? masterySender,
  Future<ChineseKnowledgeMap> Function()? knowledgeMapLoader,
  MinorStateTransport? minorStateTransport,
  DateTime Function()? clock,
  String? Function()? sessionToken,
  Future<String?> Function(String? failed)? renewToken,
  ChineseProgressSync? progressSync,
  Future<List<ConceptAnimation>> Function()? animationLoader,
  Future<UnitLearn?> Function(int unit)? unitLearnLoader,
  Future<ChineseEditions> Function()? editionsLoader,
}) {
  Widget build(String ed, String vol) => _buildChineseEntry(
    ed: ed,
    vol: vol,
    userId: userId,
    onExit: onExit,
    tocLoader: tocLoader,
    loader: loader,
    onAnswer: onAnswer,
    storyLoader: storyLoader,
    wordChainLoader: wordChainLoader,
    masteryLoader: masteryLoader,
    storage: storage,
    masterySender: masterySender,
    knowledgeMapLoader: knowledgeMapLoader,
    minorStateTransport: minorStateTransport,
    clock: clock,
    sessionToken: sessionToken,
    renewToken: renewToken,
    progressSync: progressSync,
    animationLoader: animationLoader,
    unitLearnLoader: unitLearnLoader,
  );
  // 没指定版本、册：沿用缺省册，不经异步（与单册时代行为一致）。
  if (edition == null && volume == null) {
    return build(defaultChineseEdition, defaultChineseVolume);
  }
  // hub 选了册：按 editions.json 校验，未发布或未知回落默认册。
  return _ResolvedVolume(
    edition: edition,
    volume: volume,
    editionsLoader: editionsLoader ?? ChineseEditions.load,
    builder: build,
  );
}

/// 把 hub 传来的版本、册按 editions.json 解析后再建入口。
class _ResolvedVolume extends StatefulWidget {
  const _ResolvedVolume({
    required this.edition,
    required this.volume,
    required this.editionsLoader,
    required this.builder,
  });
  final String? edition;
  final String? volume;
  final Future<ChineseEditions> Function() editionsLoader;
  final Widget Function(String edition, String volume) builder;

  @override
  State<_ResolvedVolume> createState() => _ResolvedVolumeState();
}

class _ResolvedVolumeState extends State<_ResolvedVolume> {
  late final Future<ChineseEditions> _editions = widget.editionsLoader();

  @override
  Widget build(BuildContext context) => FutureBuilder<ChineseEditions>(
    future: _editions,
    builder: (context, snap) {
      final eds = snap.data;
      if (eds == null) return const Center(child: CircularProgressIndicator());
      final (ed, vol) = eds.resolve(widget.edition, widget.volume);
      return KeyedSubtree(
        key: ValueKey('chinese-volume-$ed-$vol'),
        child: widget.builder(ed, vol),
      );
    },
  );
}

Widget _buildChineseEntry({
  required String ed,
  required String vol,
  required UserId userId,
  required VoidCallback onExit,
  Future<TextbookToc> Function()? tocLoader,
  Future<ChineseUnitData> Function()? loader,
  AnswerReporter? onAnswer,
  Future<StoryChapter> Function(int chapter)? storyLoader,
  Future<List<WordChainRound>> Function()? wordChainLoader,
  Future<ChineseMastery> Function()? masteryLoader,
  ProgressStorage? storage,
  ChineseMasterySender? masterySender,
  Future<ChineseKnowledgeMap> Function()? knowledgeMapLoader,
  MinorStateTransport? minorStateTransport,
  DateTime Function()? clock,
  String? Function()? sessionToken,
  Future<String?> Function(String? failed)? renewToken,
  ChineseProgressSync? progressSync,
  Future<List<ConceptAnimation>> Function()? animationLoader,
  Future<UnitLearn?> Function(int unit)? unitLearnLoader,
}) {
  return ChineseEntry(
    unitLearnLoader: unitLearnLoader,
    animationLoader: animationLoader,
    edition: ed,
    volume: vol,
    userId: userId,
    onExit: onExit,
    tocLoader: tocLoader ?? () => loadTextbookToc(edition: ed, volume: vol),
    loader: loader,
    unitLoader: (unit) => loadUnitData(unit, null, ed, vol),
    unitWordChainLoader: (unit) => loadWordChainRounds(unit, null, ed, vol),
    onAnswer: onAnswer ?? (_) {},
    storyLoader: storyLoader ?? (c) => loadStoryChapter(c, null, ed, vol),
    wordChainLoader: wordChainLoader,
    masteryLoader: masteryLoader ?? loadChineseMastery,
    // CH-60-e：默认取 hub 注入的持久化存储（S-47-a），重启不清空；未注入时回退进程内存储。
    storage: storage ?? ProgressStorageHolder.current,
    masterySender:
        masterySender ??
        createMasterySender(sessionToken: sessionToken, renewToken: renewToken),
    knowledgeMapLoader:
        knowledgeMapLoader ??
        () => loadChineseKnowledgeMap(edition: ed, volume: vol),
    minorStateTransport:
        minorStateTransport ??
        createMinorStateTransport(sessionToken: sessionToken),
    progressSync:
        progressSync ??
        ChineseProgressSync(
          userId: userId.value,
          sessionToken: sessionToken,
          renewToken: renewToken,
          edition: ed,
          volume: vol,
        ),
    clock: clock ?? DateTime.now,
    examSyncFor: (spec) => createChineseExamSync(
      storage: storage ?? ProgressStorageHolder.current,
      userId: userId,
      bookId: spec.bookId,
      sessionToken: sessionToken,
      renewToken: renewToken,
    ),
  );
}

class ChineseEntry extends StatefulWidget {
  const ChineseEntry({
    super.key,
    required this.userId,
    required this.onExit,
    this.loader,
    required this.onAnswer,
    required this.storyLoader,
    this.wordChainLoader,
    this.tocLoader = loadTextbookToc,
    this.masteryLoader = loadChineseMastery,
    this.unitLoader = loadUnitData,
    this.unitWordChainLoader = loadWordChainRounds,
    this.storage,
    this.masterySender,
    this.knowledgeMapLoader = loadChineseKnowledgeMap,
    this.minorStateTransport,
    this.clock = DateTime.now,
    this.progressSync,
    this.examSyncFor,
    this.unlockAll = chineseUnlockAll,
    this.edition = defaultChineseEdition,
    this.volume = defaultChineseVolume,
    this.animationLoader,
    this.unitLearnLoader,
    this.explainLoader,
    this.unitFilmLoader,
    this.lessonSegmentLoader,
    this.storyFilmBackendFactory,
  });

  /// CH-88：每课讲解数据读取（缺省读本册讲解清单；测试可注入）。
  final Future<Map<int, ExplainLesson>> Function()? explainLoader;

  /// 单元级讲解片（导读、园地、习作）；测试可注入。
  final Future<Map<int, List<ExplainLesson>>> Function()? unitFilmLoader;

  /// 课里的单元园地片段（口语交际、习作等要点所在的那一段）；缺省读成片清单。
  final Future<Map<int, List<ExplainLesson>>> Function()? lessonSegmentLoader;

  /// 单元故事片播放后端（CH-78；缺省用 video_player，测试可注入假后端）。
  final StoryFilmBackendFactory? storyFilmBackendFactory;

  /// 单元学习数据读取（CH-66-b；缺省读本册目录数据，读不到时不拦练习，测试可注入）。
  final Future<UnitLearn?> Function(int unit)? unitLearnLoader;

  /// 概念动画脚本读取（缺省读本册目录数据；测试可注入）。
  final Future<List<ConceptAnimation>> Function()? animationLoader;

  /// 版本、册编码（缺省当前册）；数据在 `assets/<版本>/<册>/`（CH-69-c）。
  final String edition;
  final String volume;

  final UserId userId;

  /// 全部单元直接开放（测试环境；默认取 [chineseUnlockAll]）。
  final bool unlockAll;
  final VoidCallback onExit;

  /// 课本目录读取（CH-69-b：单元数、课、剧情章都取自目录数据）。
  final Future<TextbookToc> Function() tocLoader;

  /// 首个单元数据读取（测试可注入）；为空时按 [unitLoader] 读取。
  final Future<ChineseUnitData> Function()? loader;
  final AnswerReporter onAnswer;
  final Future<StoryChapter> Function(int chapter) storyLoader;

  /// 首个单元词语接龙读取（测试可注入）；为空时按 [unitWordChainLoader] 读取。
  final Future<List<WordChainRound>> Function()? wordChainLoader;
  final Future<ChineseMastery> Function() masteryLoader;

  /// 第 2–8 单元数据读取。
  final Future<ChineseUnitData> Function(int unit) unitLoader;
  final Future<List<WordChainRound>> Function(int unit) unitWordChainLoader;

  /// 单元进度与成长记录存储；为空则不持久化（仍在本次会话内生效）。
  final ProgressStorage? storage;

  /// 掌握事件发送函数（数据平台 D-18b）；为空则只入队、不发送。
  final ChineseMasterySender? masterySender;
  final Future<ChineseKnowledgeMap> Function() knowledgeMapLoader;

  /// 身份服务 minor-state 读取；为 null（地址未配置）时按未成年人处理（CH-60-d）。
  final MinorStateTransport? minorStateTransport;

  /// 当前时间（复习调度按日历日；测试可注入）。
  final DateTime Function() clock;

  /// 进度上传（CH-65）；为空或无令牌则只存本地。
  final ChineseProgressSync? progressSync;

  /// 考试成绩与薄弱点同步（决定 0099）；开关 LELEXUE_EXAM_SYNC 关闭或无令牌时返回 null。
  final ExamSync? Function(ExamSpec spec)? examSyncFor;

  @override
  State<ChineseEntry> createState() => _ChineseEntryState();
}

class _ChineseEntryState extends State<ChineseEntry> {
  final CharVoice _charVoice = CharVoice();

  /// CH-256：单元页与课页共用这一个列表；切换单元或进出某课时回到顶部，
  /// 否则从单元页底部点进末几课，课页会停在中间，看不到课名、返回键和「学」。

  /// 未成年人模式提示是否已被关闭（一次性提示，CH-64-b）。
  bool _noticeDismissed = false;

  ProgressKey get _noticeKey => ProgressKey(
    subject: SubjectCode.chinese,
    userId: widget.userId,
    scope: 'minor-notice-dismissed',
  );

  void _dismissNotice() {
    setState(() => _noticeDismissed = true);
    final st = widget.storage;
    if (st != null) st.write(_noticeKey, '1').catchError((_) {});
  }

  /// 课本目录（异步读入，读入前页面显示加载中）。
  TextbookToc? _toc;
  Object? _tocError;
  int _unit = 0;
  Future<ChineseUnitData>? _data;

  /// 当前打开的课（null 表示在单元的课列表页；CH-63-c：单元 → 课 → 该课掌握步骤）。
  int? _lesson;

  /// 当前单元的词语接龙题（异步读入；按课筛选后进入接龙）。
  List<WordChainRound> _rounds = const [];

  /// 碎片拼词/交叉填字的题源：本课课本词不足 6 个时改用整单元的词，保证每局有 5–6 题可玩。

  /// 教材点题型（CH-96：形近字对比、近义词替换），读入后在对应单元出现专练入口。
  List<TextbookPointGroup> _pointGroups = const [];
  List<SpotPassage> _spotPassages = const [];
  List<AfterClassLesson> _afterClass = const [];
  List<GardenUnit> _gardenCards = const [];
  late final Future<ChineseMastery> _mastery = widget.masteryLoader();
  ChineseMastery? _m;
  ChineseKnowledgeMap _kp = const ChineseKnowledgeMap.empty();
  List<ConceptAnimation> _anims = const [];
  late final ChineseMasteryPublisher _publisher = ChineseMasteryPublisher(
    userId: widget.userId,
    sender: widget.masterySender ?? (_) async => throw StateError('no sender'),
  );

  /// 各单元已通关的步骤。
  final Map<int, Set<String>> _done = {};

  /// 登录后的取回完成前不上传：上传是整份替换，本机少于服务端时会盖掉另一台设备学完的步骤。
  bool _pullDone = false;
  ChineseGrowth _growth = ChineseGrowth();
  ChineseProgressRepository? _progressRepo;
  ChineseGrowthRepository? _growthRepo;
  final ChineseReviewBook _book = ChineseReviewBook();
  ChineseReviewBookRepository? _bookRepo;

  Future<ChineseUnitData> _loadUnit(int unit) {
    final first = widget.loader;
    return first != null && unit == _toc!.firstUnit
        ? first()
        : widget.unitLoader(unit);
  }

  Future<List<WordChainRound>> _loadWordChain(int unit) {
    final first = widget.wordChainLoader;
    return first != null && unit == _toc!.firstUnit
        ? first()
        : widget.unitWordChainLoader(unit);
  }

  /// 各单元学习数据（读不到为 null，不拦练习）。
  final Map<int, UnitLearn?> _learn = {};

  /// CH-88：课号 → 讲解（共通讲解播放器数据）；读不到为空表，学习页不显示讲解块。
  Map<int, ExplainLesson> _explain = const {};
  Map<int, List<ExplainLesson>> _unitFilms = const {};
  Map<int, List<ExplainLesson>> _lessonSegments = const {};

  void _loadLearn(int unit) {
    if (_learn.containsKey(unit)) return;
    (widget.unitLearnLoader ??
            (u) => loadUnitLearn(u, null, widget.edition, widget.volume))(unit)
        .then((l) {
          if (mounted) setState(() => _learn[unit] = l);
        }, onError: (_) {});
  }

  /// 本课练习入口：未学过且有学习数据时先进学习关，学完再点练习（全部解锁时不拦）。
  /// 字音字形辨认的提示：本课生字卡里的字义和词语（学页同一份数据）。
  Map<String, ({String meaning, List<String> words})> _radicalClues(
    int lesson,
  ) {
    final l = _learn[_unit]?.forLesson(lesson);
    if (l == null) return const {};
    return {
      for (final e in l.charCards.entries)
        e.key: (meaning: e.value.meaning, words: e.value.words),
    };
  }

  VoidCallback? _gated(int lesson, VoidCallback? go) {
    if (go == null) return null;
    final l = _learn[_unit]?.forLesson(lesson);
    if (!practiceNeedsLearn(
      hasLearnData: l != null,
      done: _done[_unit] ?? const {},
      lesson: lesson,
      unlockAll: widget.unlockAll,
    )) {
      return go;
    }
    return () => _openLearn(lesson, l!);
  }

  void _openLearn(int lesson, LessonLearn l, {int startScreen = 0}) => _push(
    LearnPage(
      lesson: l,
      startScreen: startScreen,
      explain: _explain[lesson],
      segments: _lessonSegments[lesson] ?? const [],
      backendFactory:
          widget.storyFilmBackendFactory ?? VideoPlayerStoryFilmBackend.new,
      onSpeak: CharVoice.ready ? _charVoice.play : null,
      onComplete: () => _complete(_unit, chineseLearnStep, lesson: lesson),
      cardQuiz: _afterClassFor(lesson),
      cardClaimed: lessonStepDone(
        _done[_unit] ?? const <String>{},
        lesson,
        chineseCardStep,
      ),
      onClaimCard: () => _complete(_unit, chineseCardStep, lesson: lesson),
    ),
  );

  /// CH-201：本单元某课的课后题要点（要点卡来源）。
  AfterClassLesson? _afterClassFor(int lesson) {
    for (final e in _afterClass) {
      if (e.lesson == lesson && e.unit == _unit) return e;
    }
    return null;
  }

  /// 课页第一项「学」，及知识卡册入口。
  List<Widget> _learnEntries(int lesson) {
    final u = _learn[_unit];
    final l = u?.forLesson(lesson);
    if (u == null || l == null) return const [];
    final done = _done[_unit] ?? const <String>{};
    final learned = lessonLearned(done, lesson);
    return [
      _stepRow(
        key: const ValueKey('step-learn'),
        iconKey: ValueKey('step-learn-${learned ? 'done' : 'todo'}'),
        done: learned,
        label: learned ? '学（已学，可重看）' : '第一步 学：先看一看这课',
        onPressed: () => _openLearn(lesson, l),
      ),
      _tile(
        key: const ValueKey('card-book'),
        title: '知识卡册',
        icon: Icons.collections_bookmark,
        onTap: () => _push(
          KnowledgeCardBookPage(
            lessons: u.lessons,
            claimed: (n) => lessonStepDone(done, n, chineseCardStep),
            cardFor: _afterClassFor,
          ),
        ),
      ),
    ];
  }

  void _loadRounds(int unit) {
    _loadLearn(unit);
    _loadWordChain(unit).then((r) {
      if (mounted && unit == _unit) setState(() => _rounds = r);
    }, onError: (_) {});
  }

  // 课内玩法页顶部「学练闯」胶囊的登记（共用 LessonPhaseTabs）：只在点开某一课时生效。
  LessonPhaseNav? _phaseNav;
  ChineseUnitData? _navData;

  LessonLampState _navStates() {
    final lesson = _lesson;
    final data = _navData;
    if (lesson == null || data == null) {
      return judgeLessonLamps(
        const LessonLampFacts(learned: false, practiced: false, dared: false),
      );
    }
    final k = _lessonLamps(data, lesson);
    return judgeLessonLamps(
      LessonLampFacts(
        learned: k.learned,
        practiced: k.practiced,
        dared: k.challenged,
        hasLearn: _learn[_unit]?.forLesson(lesson) != null,
        hasDare: _workshopEntryEnabled,
      ),
    );
  }

  void _navOpen(LessonLampSlot slot) {
    final lesson = _lesson;
    if (!mounted || lesson == null) return;
    if (slot == LessonLampSlot.learn) {
      final l = _learn[_unit]?.forLesson(lesson);
      if (l != null) _openLearn(lesson, l);
    }
    // 练、闯：已退回课页，该课的步骤列表就在这里。
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_phaseNav == null) {
      _phaseNav = LessonPhaseNav(
        states: _navStates,
        open: _navOpen,
        unlockAll: widget.unlockAll,
        route: ModalRoute.of(context),
        enabled: () => _lesson != null,
      );
      LessonPhaseNav.install(_phaseNav!);
    }
  }

  @override
  void dispose() {
    if (_phaseNav != null) LessonPhaseNav.remove(_phaseNav!);
    _charVoice.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    (widget.explainLoader ??
            () => loadChineseExplain(null, widget.edition, widget.volume))()
        .then((m) {
          if (mounted) setState(() => _explain = m);
        }, onError: (_) {});
    (widget.unitFilmLoader ??
            () => loadChineseUnitFilms(null, widget.edition, widget.volume))()
        .then((m) {
          if (mounted) setState(() => _unitFilms = m);
        }, onError: (_) {});
    (widget.lessonSegmentLoader ??
            () => loadChineseLessonSegments(
              null,
              widget.edition,
              widget.volume,
            ))()
        .then((m) {
          if (mounted) setState(() => _lessonSegments = m);
        }, onError: (_) {});
    widget.tocLoader().then(
      _onToc,
      onError: (Object e) {
        if (mounted) setState(() => _tocError = e);
      },
    );
    _mastery.then((m) {
      if (mounted) setState(() => _m = m);
    }, onError: (_) {});
    (widget.animationLoader ??
            () => loadConceptAnimations(null, widget.edition, widget.volume))()
        .then((a) {
          if (mounted) setState(() => _anims = a);
        }, onError: (_) {});
    loadTextbookPointItems(
      rootBundle,
      edition: widget.edition,
      volume: widget.volume,
    ).then((g) {
      if (mounted) setState(() => _pointGroups = g);
    }, onError: (_) {});
    loadSpotItems(
      rootBundle,
      edition: widget.edition,
      volume: widget.volume,
    ).then((g) {
      if (mounted) setState(() => _spotPassages = g);
    }, onError: (_) {});
    loadAfterClassItems(
      rootBundle,
      edition: widget.edition,
      volume: widget.volume,
    ).then((a) {
      if (mounted) setState(() => _afterClass = a);
    }, onError: (_) {});
    loadGardenCards(
      rootBundle,
      edition: widget.edition,
      volume: widget.volume,
    ).then((c) {
      if (mounted) setState(() => _gardenCards = c);
    }, onError: (_) {});
    widget.knowledgeMapLoader().then((k) {
      if (mounted) setState(() => _kp = k);
    }, onError: (_) {});
  }

  /// 目录读入后：定起始单元、加载首个单元，再读本地进度。
  void _onToc(TextbookToc toc) {
    if (!mounted) return;
    setState(() {
      _toc = toc;
      _unit = toc.firstUnit;
      _data = _loadUnit(_unit);
    });
    // 园地类题组按目录的单元数读取（不再固定 1–8）。
    loadGardenItems(
      rootBundle,
      edition: widget.edition,
      volume: widget.volume,
      units: toc.unitNumbers,
    ).then((g) {
      if (mounted && g.isNotEmpty) {
        setState(() => _pointGroups = [..._pointGroups, ...g]);
      }
    }, onError: (_) {});
    // 失败由 FutureBuilder 显示；先挂空处理，避免首帧前出现未处理异常。
    _data!.then((_) {}, onError: (_) {});
    _loadRounds(_unit);
    final storage = widget.storage;
    if (storage == null) return;
    // CH-162：「知道了」按设备持久化，之后不再占首屏。
    storage.read(_noticeKey).then((v) {
      if (v == '1' && mounted) setState(() => _noticeDismissed = true);
    }, onError: (_) {});
    final pr = ChineseProgressRepository(
      storage,
      userId: widget.userId,
      edition: widget.edition,
      volume: widget.volume,
    );
    final gr = ChineseGrowthRepository(storage, userId: widget.userId);
    _progressRepo = pr;
    _growthRepo = gr;
    final br = ChineseReviewBookRepository(storage, userId: widget.userId);
    _bookRepo = br;
    () async {
      final disk = await br.load();
      if (mounted) setState(() => _book.absorb(disk));
      final done = <int, Set<String>>{};
      for (final u in toc.unitNumbers) {
        done[u] = (await pr.load(u)).completedSteps;
      }
      final g = await gr.load();
      if (!mounted) return;
      setState(() {
        for (final e in done.entries) {
          (_done[e.key] ??= {}).addAll(e.value);
        }
        if (_growth.totalXp == 0 && _growth.states.isEmpty) _growth = g;
      });
      _applyResume(toc);
      _loadFinalScore();
      await _pullMerge();
    }();
  }

  /// 首页「继续学」直达：切到目标单元，有课号时直接选中这一课；目录里没有或单元未开放就留在起始单元。
  void _applyResume(TextbookToc toc) {
    final t = ResumeRequest.take('chinese');
    if (t == null || !mounted) return;
    if (!toc.unitNumbers.contains(t.unitNo)) return;
    if (t.unitNo != _unit) {
      if (!_unlocked(t.unitNo)) return;
      _selectUnit(t.unitNo);
    }
    final n = t.lessonNo;
    if (n != null && toc.lessonsOf(t.unitNo).any((l) => l.no == n)) {
      setState(() => _lesson = n);
    }
  }

  /// 单元完成：旧口径（七步全通）或按课口径（每课至少一步 + 单元阅读）；两者取并，已完成的用户不回退。
  bool _unitComplete(int unit) {
    final done = _done[unit] ?? const <String>{};
    if (chineseSteps.every(done.contains)) return true;
    final lessons = [for (final l in _toc!.lessonsOf(unit)) l.no];
    return lessons.isNotEmpty && unitCompleteByLessons(done, lessons);
  }

  bool _unlocked(int unit) =>
      widget.unlockAll || unit == _toc!.firstUnit || _unitComplete(unit - 1);

  void _selectUnit(int unit) {
    if (unit == _unit || !_unlocked(unit)) return;
    setState(() {
      _unit = unit;
      _lesson = null;
      _rounds = const [];
      _data = _loadUnit(unit);
    });
    _loadRounds(unit);
  }

  /// 作答：先交给外部回调，再按「单元·步骤」计入成长（经验只来自掌握，0022 第 3 条）。
  AnswerReporter _reporter(int unit, String step) => (a) {
    widget.onAnswer(a);
    final m = _m;
    if (m == null) return;
    final kp = _kp.kpFor(unit, step, a.itemId);
    final now = widget.clock();
    var u = _growth.record(m, kp, step, a.correct);
    // 间隔复习（CH-60-d）：已登记且今日到期的知识点，攒满一批结算；通过则判 3★。
    final batch = _book.recordAnswer(kp, a.correct, now);
    if (batch != null) {
      final r = _growth.recordReview(
        m,
        kp,
        passed: _book.passed(batch.correct, batch.total),
        at: now,
      );
      u = MasteryUpdate(
        state: r.state,
        newStars: [...u.newStars, ...r.newStars],
        xpGained: u.xpGained + r.xpGained,
      );
    }
    // 首次达到 2★：登记复习（次日起到期）。
    if ((_growth.states[kp]?.stars ?? 0) >= 2 && _book.scheduleOf(kp) == null) {
      _book.registerMastered(kp, now);
    }
    _growthRepo?.save(_growth);
    _bookRepo?.save(_book);
    if (u.newStars.isNotEmpty) {
      _publisher.enqueueUpdate(kp, u);
      if (widget.masterySender != null) _publisher.flush();
    }
    if ((u.xpGained > 0 || batch != null) && mounted) setState(() {});
  };

  /// CH-209：听写每个字写完（第一次就写对 = 对，选过「再看看」= 错）按「单元·dictation」计入成长；
  /// 听写是单元级玩法，不点亮某一课的练灯，也不写课步骤。
  void Function(String char, bool correct) _dictationReporter(int unit) {
    final r = _reporter(unit, 'dictation');
    return (ch, ok) =>
        r(GameAnswer(itemId: 'dictation-$ch', correct: ok, durationMs: 0));
  }

  Future<bool>? _pulling;

  /// CH-67：从服务端取回进度，与本地取并集后写回并刷新单元地图；成功后才上传（整份替换）。
  /// 失败（断网、401…）返回 false 且不上传；之后完成一步时会再试，网络恢复后本次进度即补传。
  Future<bool> _pullMerge() =>
      _pulling ??= _doPullMerge().whenComplete(() => _pulling = null);

  Future<bool> _doPullMerge() async {
    final pr = _progressRepo;
    final toc = _toc;
    final sync = widget.progressSync;
    if (sync == null || pr == null || toc == null) return false;
    Map<int, Set<String>>? remote;
    try {
      remote = await sync.pull(toc.unitNumbers);
    } catch (_) {
      return false;
    }
    final got = remote;
    if (got == null) return false; // 取回失败：不上传
    for (final e in got.entries) {
      final known = _done[e.key] ?? const <String>{};
      for (final step in e.value.difference(known)) {
        await pr.completeStep(e.key, step);
      }
    }
    if (!mounted) return true;
    setState(() {
      for (final e in got.entries) {
        (_done[e.key] ??= {}).addAll(e.value);
      }
    });
    // 取回合并之后才上传（整份替换）。
    _pullDone = true;
    for (final e in _done.entries) {
      if (e.value.isNotEmpty) sync.sync(e.key, e.value);
    }
    return true;
  }

  /// 完成一步：按课的步骤写 `lesson<N>.<step>`；单元阅读（[lesson] 为空）写原步骤名。
  void _complete(int unit, String step, {int? lesson, List<String>? kps}) {
    final key = lesson == null ? step : lessonStepKey(lesson, step);
    final steps = _done[unit] ??= {};
    if (!steps.add(key)) return;
    if (kps != null) _grantFirstStar(kps);
    _progressRepo?.completeStep(unit, key);
    if (_pullDone) {
      widget.progressSync?.sync(unit, steps);
    } else if (widget.progressSync != null) {
      _pullMerge(); // 启动取回没成功：重试，成功后连同本次进度一起上传
    }
    if (!mounted) return;
    setState(() {});
    if (_unitComplete(unit) && unit < _toc!.units.last.no) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(
          key: const ValueKey('unit-unlocked-toast'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: LxColors.correctBg,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(LxTheme.cardRadius),
            side: const BorderSide(color: LxColors.correct, width: 2),
          ),
          content: Text(
            '第 $unit 单元全部通关，第 ${unit + 1} 单元已开放！',
            style: const TextStyle(
              color: LxColors.text,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      );
    }
  }

  /// CH-205（总监决定）：本课某练习步骤首次做完，该步骤知识点各得 1★、记经验并上报掌握事件。
  /// 只在「做完」时调用；同课同步骤只触发一次（[_complete] 以进度键去重）。
  void _grantFirstStar(Iterable<String> kps) {
    final m = _m;
    if (m == null) return;
    var any = false;
    for (final kp in kps.toSet()) {
      final u = _growth.grantFirstStar(m, kp);
      if (u.newStars.isEmpty) continue;
      any = true;
      _publisher.enqueueUpdate(kp, u);
    }
    if (!any) return;
    _growthRepo?.save(_growth);
    if (widget.masterySender != null) _publisher.flush();
  }

  /// 期末考试最近一次成绩（没考过为 null）：给「本册学完啦」卡显示成绩与「换题重考」。
  int? _finalScore;

  Future<void> _loadFinalScore() async {
    try {
      final spec = await loadChineseExamSpec(
        edition: widget.edition,
        volume: widget.volume,
      );
      final h = await ExamHistoryStore(
        storage: widget.storage ?? ProgressStorageHolder.current,
        subject: SubjectCode.chinese,
        userId: widget.userId,
        bookId: spec.bookId,
      ).load(const ExamScope.final_());
      final score = h.combinedScore ?? h.latest?.score;
      if (mounted && score != _finalScore) setState(() => _finalScore = score);
    } catch (_) {}
  }

  /// 整册的课都学完、练到 1★（闯不计）：「本册学完啦」卡出现的条件。
  bool _volumeDone(ChineseUnitData data) {
    final toc = _toc;
    if (toc == null) return false;
    for (final u in toc.unitNumbers) {
      final n = toc.lessonsOf(u).length;
      if (n == 0 || _completedIn(u, u == _unit ? data : null) < n) return false;
    }
    return true;
  }

  Widget _volumeDoneCard() => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: VolumeDoneCard(
      subject: 'chinese',
      message: '本册学完啦！休息一下，看看远处吧。',
      examLabel: '去期末考试',
      onExam: () => _openExam(const ExamScope.final_(), '期末考试'),
      score: _finalScore,
      scoreLabel: _finalScore == null ? null : '期末考试 $_finalScore 分',
      retakeLabel: '换题重考',
    ),
  );

  /// 考试：本课是否「学」过且「练」过（≈2★）。
  bool _lessonReadyForExam(int unit, int lesson) {
    final done = _done[unit] ?? const <String>{};
    return lessonLearned(done, lesson) && lessonPracticeDone(done, lesson);
  }

  /// 打开单元测试、期中、期末：读 spec 与题库，算还差几课，不锁死（全解锁恒开放）。
  Future<void> _openExam(ExamScope scope, String title) async {
    try {
      final spec = await loadChineseExamSpec(
        edition: widget.edition,
        volume: widget.volume,
      );
      final unitIds = [for (final u in spec.unitsIn(scope)) u.unitId];
      final bank = await loadChineseExamBank(unitIds, volume: widget.volume);
      var remaining = 0;
      for (final id in unitIds) {
        final n = chineseExamUnitNo(id);
        if (n == null) continue;
        for (final l in _toc!.lessonsOf(n)) {
          if (!_lessonReadyForExam(n, l.no)) remaining++;
        }
      }
      if (!mounted) return;
      await openChineseExam(
        context,
        userId: widget.userId,
        storage: widget.storage ?? ProgressStorageHolder.current,
        scope: scope,
        title: title,
        spec: spec,
        bank: bank,
        readiness: chineseExamReadiness(remaining, unlockAll: widget.unlockAll),
        sync: widget.examSyncFor?.call(spec),
        onStudyLesson: (id) {
          final ref = chineseExamLessonRef(id);
          if (ref == null || !mounted) return;
          setState(() {
            if (ref.unit != _unit) {
              _unit = ref.unit;
              _rounds = const [];
              _data = _loadUnit(ref.unit);
            }
            _lesson = ref.lesson;
          });
          _loadRounds(ref.unit);
        },
      );
      _loadFinalScore();
    } catch (_) {
      _lampHint('考试题暂时读不到，稍后再试');
    }
  }

  /// 考试入口：整行卡片（与课卡、练习卡同款），不再是小胶囊按钮。
  Widget _examCard(
    Key key,
    String label,
    String subtitle,
    ExamScope scope,
    String title,
  ) => _tile(
    key: key,
    title: label,
    subtitle: subtitle,
    icon: Icons.assignment_outlined,
    onTap: () => _openExam(scope, title),
  );

  /// 单元页「练一练」里的考试入口：本单元的单元测试，以及期中、期末。
  List<Widget> _examEntries(int unit) => [
    _examCard(
      const ValueKey('open-unit-exam'),
      '单元测试',
      '第 $unit 单元',
      ExamScope.unit('u${unit.toString().padLeft(2, '0')}'),
      '第 $unit 单元 单元测试',
    ),
    _examCard(
      const ValueKey('open-midterm-exam'),
      '期中考试',
      '前几个单元的综合题',
      const ExamScope.midterm(),
      '期中考试',
    ),
    _examCard(
      const ValueKey('open-final-exam'),
      '期末考试',
      '全册综合题',
      const ExamScope.final_(),
      '期末考试',
    ),
  ];

  void _push(Widget page) {
    // 课内玩法：结算页出现时记「这一课单局最佳星」；退出后恢复。
    final unit = _unit;
    final lesson = _lesson;
    final previous = ChineseSettlementHook.onSettled;
    if (lesson != null) {
      ChineseSettlementHook.onSettled = (firstTry, total) =>
          _recordBestStars(unit, lesson, firstTry, total);
    }
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => page))
        .whenComplete(() => ChineseSettlementHook.onSettled = previous);
  }

  /// 练习页：有本课学习数据时顶部带「先去学」，点后进学习关（学完回到练习页）。
  void _pushPractice(int lesson, Widget page) {
    final l = _learn[_unit]?.forLesson(lesson);
    _push(
      l == null
          ? page
          : PracticeLearnShell(
              onLearn: () => _openLearn(lesson, l),
              onLearnKind: (k) =>
                  _openLearn(lesson, l, startScreen: learnScreenIndexFor(l, k)),
              child: page,
            ),
    );
  }

  /// 单元页的「单元讲解片」（决定 0095）：导读、园地、习作等不属于某一课的整部片。
  /// 清单里没有已定稿的片就不显示这一栏；点开才播放，不自动播放。
  List<Widget> _unitFilmEntries() {
    final films = _unitFilms[_unit] ?? const <ExplainLesson>[];
    if (films.isEmpty || _lesson != null) return const [];
    return [
      for (final f in films)
        _entryCard(
          key: ValueKey('unit-film-${f.lessonId}'),
          title: f.title,
          onTap: () => _push(
            UnitExplainPage(
              lesson: f,
              backendFactory:
                  widget.storyFilmBackendFactory ??
                  VideoPlayerStoryFilmBackend.new,
            ),
          ),
        ),
    ];
  }

  /// 单元页最上方的「看故事」卡片（CH-78）：读目录里的 storyFilm，没有片子就不显示；
  /// 只在单元页（未进某一课）出现，点开才播放，看完或跳过进第一课。
  List<Widget> _storyFilmEntry() {
    final film = _toc?.unit(_unit)?.storyFilm;
    if (film == null || _lesson != null) return const [];
    final firstNo = _toc?.firstLessonOf(_unit)?.no;
    return [
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: StoryFilmCard(
          key: const ValueKey('unit-story-film'),
          film: film,
          // 没有封面（或读不到）：用本单元场景图，没图用主题渐变 + 小雅。
          fallbackCover:
              SceneAssets.unit('chinese', _unit) ??
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LxColors.subjectGradient('chinese'),
                ),
                child:
                    SceneAssets.character('zh_xiaoya_happy') ??
                    const Mascot(MascotPose.cheer),
              ),
          onOpen: () => _push(
            UnitStoryFilmPage(
              film: film,
              backendFactory:
                  widget.storyFilmBackendFactory ??
                  VideoPlayerStoryFilmBackend.new,
              goLessonLabel: firstNo == null ? '去学第一课' : '去学第 $firstNo 课',
              onGoLesson: () {
                final first = _toc?.firstLessonOf(_unit);
                if (mounted && first != null) {
                  setState(() => _lesson = first.no);
                }
              },
            ),
          ),
        ),
      ),
    ];
  }

  /// 本课剧情读完后接的词卡拖拼用的词。
  List<WordTileItem> _storyTiles(ChineseUnitData data, int lesson) =>
      wordTileFromUnitRecords(data.forLesson(lesson).sentenceFills)
          .take(6)
          .toList();

  /// 打开剧情章节；读到最后一句即算「闯」通关（点亮本课的闯灯）。
  void _openStory(int chapter, int lesson, List<WordTileItem> tiles) {
    final unit = _unit;
    _push(
      FutureBuilder<StoryChapter>(
        future: widget.storyLoader(chapter),
        builder: (context, snap) {
          final c = snap.data;
          if (c != null) {
            return StoryPage(
              chapter: c,
              title: _toc!.storyLabel(chapter),
              edition: widget.edition,
              volume: widget.volume,
              onFinished: () =>
                  _complete(unit, chineseDareStep, lesson: lesson),
              // 读完故事接一局词卡拖拼：用本课的词把句子补完整。
              then: tiles.length < 2
                  ? null
                  : () => WordTilePage(
                      title: '故事里的词 · 词卡拖拼',
                      items: tiles,
                      onAnswer: _reporter(unit, 'sentence'),
                    ),
            );
          }
          return LessonScaffold(
            subject: 'chinese',
            title: _toc!.storyLabel(chapter),
            onClose: () => Navigator.of(context).maybePop(),
            body: snap.hasError
                ? const LxEmptyState(
                    message: '剧情加载失败，请稍后再试',
                    illustration: Mascot(MascotPose.think),
                  )
                : const Center(
                    child: LxSkeleton(
                      height: 120,
                      width: 240,
                      delay: Duration.zero,
                    ),
                  ),
          );
        },
      ),
    );
  }

  Widget _storyButton(
    BuildContext context,
    int chapter,
    int lesson, {
    List<WordTileItem> tiles = const [],
  }) {
    final cleared = lessonStepDone(
      _done[_unit] ?? const <String>{},
      lesson,
      chineseDareStep,
    );
    return _entryCard(
      key: ValueKey('story-ch$chapter'),
      title: _toc!.storyLabel(chapter),
      subtitle: cleared ? '闯：已通关' : '闯：读完这一章，点亮「闯」灯',
      onTap: () => _openStory(chapter, lesson, tiles),
    );
  }

  /// 左对齐入口卡片：标题≥16、副标题≥13、行高≥56，右侧显示星级或进度（CH-64-b）。
  Widget _entryCard({
    required Key key,
    required String title,
    required VoidCallback? onTap,
    String? subtitle,
    String? trailing,
    Widget? lights,
  }) {
    final sub =
        lights ??
        (subtitle == null
            ? null
            : Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 13,
                  color: LxColors.textSecondary,
                ),
              ));
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: LxCard(
        key: key,
        onTap: onTap,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 32),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: LxColors.text,
                      ),
                    ),
                    ?sub,
                  ],
                ),
              ),
              trailing == null
                  ? const Icon(
                      Icons.chevron_right,
                      color: LxColors.textSecondary,
                    )
                  : Text(
                      trailing,
                      style: const TextStyle(
                        fontSize: 14,
                        color: LxColors.textSecondary,
                      ),
                    ),
            ],
          ),
        ),
      ),
    );
  }

  /// 剧情章放进对应课：章与课的对应取自目录数据（toc.json 每课的 stories）。
  List<int> _storiesOfLesson(int unit, int lesson) {
    for (final l in _toc!.lessonsOf(unit)) {
      if (l.no == lesson) return l.stories;
    }
    return const [];
  }

  /// 教材点名去掉前面的「园地一·」，只留具体知识点（如「给兴趣小组取名」）。
  String _pointName(String point) {
    final i = point.lastIndexOf('·');
    return i < 0 ? point : point.substring(i + 1);
  }

  String _lessonLabel(int unit, int lesson) => _toc!.lessonLabel(unit, lesson);

  String _progressText(int unit) {
    if (_lesson != null) return '点开下面的步骤，练习这一课';
    final read = _done[unit]?.contains(chineseReadingStep) ?? false;
    return '单元阅读${read ? '已完成' : '未完成'}；每课至少完成一步并完成单元阅读，开放下一单元';
  }

  /// 某课某步骤的题目 id（用于该课的星级）。
  List<String> _stepItemIds(ChineseUnitData data, int lesson, String step) {
    final d = data.forLesson(lesson);
    switch (step) {
      case 'match':
        return [for (final p in d.matchPairs) p.id];
      case 'radical':
        return [for (final c in data.cardsOfLesson(lesson)) c.id];
      case 'wordchain':
        return [
          for (final r in _rounds)
            if (r.lesson == lesson) r.id,
        ];
      case 'sentence':
        return [for (final q in d.sentenceFills) q.id];
      case 'falling':
        return [for (final t in d.fallingTargets) t.id];
      case 'transfer':
        return [for (final q in d.transferFills) q.id];
    }
    return const [];
  }

  /// 某课某步骤星级 = 该课该步骤题目对应知识点的最低星（无题为 0）。
  int _lessonStepStars(ChineseUnitData data, int lesson, String step) {
    final ids = _stepItemIds(data, lesson, step);
    if (ids.isEmpty) return 0;
    // CH-182 ⑤：单元级共用知识点的步骤，只在本课完成过该步骤时才计星，不串到别的课。
    if (_kp.isUnitWide(_unit, step) &&
        !lessonStepDone(_done[_unit] ?? const <String>{}, lesson, step)) {
      return 0;
    }
    var min = 99;
    for (final id in ids) {
      final s = _growth.states[_kp.kpFor(_unit, step, id)]?.stars ?? 0;
      if (s < min) min = s;
    }
    return min;
  }

  /// 课卡星：单局最佳星（与结算页同一算法），旧用户取旧聚合星与最佳星较大者，只升不降。
  int _lessonStarsOf(ChineseUnitData data, int lesson) => lessonBestStars(
    _done[_unit] ?? const <String>{},
    lesson,
    cumulative: lessonStars([
      for (final s in chineseLessonSteps) _lessonStepStars(data, lesson, s),
    ]),
  );

  /// 课内某一局结算：记下这一课最好的一次得星（只增不减）。
  void _recordBestStars(int unit, int lesson, int firstTry, int total) {
    final stars = settlementStars(firstTry, total);
    if (stars <= 0) return;
    final done = _done[unit] ?? const <String>{};
    for (var s = 3; s >= stars; s--) {
      if (done.contains(lessonBestStarKey(lesson, s))) return;
    }
    _complete(unit, 'best$stars', lesson: lesson);
  }

  Widget _stepButton(
    String step,
    String label,
    VoidCallback? onPressed, {
    int? lesson,
    int stars = 0,
    ConceptAnimation? lessonAnim,
  }) {
    final done = lesson == null
        ? (_done[_unit]?.contains(step) ?? false)
        : lessonStepDone(_done[_unit] ?? const {}, lesson, step);
    // CH-181：课内只显示本课对应的动画，没有对应的隐藏，不显示别课的字词。
    final anim = lesson == null
        ? conceptAnimationFor(_anims, step)
        : lessonAnim;
    final tryIt = lesson == null || onPressed == null
        ? onPressed
        : _gated(lesson, onPressed);
    return _stepRow(
      key: ValueKey('step-$step'),
      iconKey: ValueKey('step-$step-${done ? 'done' : 'todo'}'),
      done: done,
      label: onPressed == null
          ? '$label（题目补充中）'
          : (stars > 0 ? '$label  ${'★' * stars}' : label),
      onPressed: tryIt,
      bottom: anim == null
          ? null
          : Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                key: ValueKey('anim-$step'),
                style: TextButton.styleFrom(
                  minimumSize: const Size(64, 44),
                  padding: EdgeInsets.zero,
                ),
                // 首次进入不强制播放，学生主动点「看动画」（脚本：交互与接入约束）。
                onPressed: () {
                  // CH-196：课内优先看本课讲解片；地址没配好或打开失败时退回概念动画。
                  _push(
                    lesson == null
                        ? ConceptAnimationPage(animation: anim, onTryIt: tryIt)
                        : FilmOrAnimationPage(
                            film: _explain[lesson],
                            animation: anim,
                            backendFactory:
                                widget.storyFilmBackendFactory ??
                                VideoPlayerStoryFilmBackend.new,
                            onTryIt: tryIt,
                          ),
                  );
                },
                child: const Text('看动画'),
              ),
            ),
    );
  }

  /// 记下当前单元数据，课内胶囊判定三灯要用（不画任何东西）。
  Widget _navDataSet(ChineseUnitData data) {
    _navData = data;
    return const SizedBox.shrink();
  }

  /// 课卡（视觉 v2 §5.3 第 4 条）：共通 UnitTile，右侧状态标签，学、练、闯三盏灯，星级。
  /// 课的三盏灯状态（学、练、闯）。「闯」＝本课挂的剧情读完；没挂剧情的课没有「闯」（hasChallenge=false）。
  ({bool learned, bool practiced, bool challenged, bool hasChallenge})
  _lessonLamps(ChineseUnitData data, int lesson) {
    final done = _done[_unit] ?? const <String>{};
    return (
      learned: lessonLearned(done, lesson),
      // CH-205：星级需要答够题数且正确率达标才有；做完过的步骤（含课后题要点）也算练过，
      // 与单元完成判定同一口径，只认本课自己的步骤键，不串课。
      practiced:
          chineseLessonSteps.any(
            (s) => _lessonStepStars(data, lesson, s) >= 1,
          ) ||
          lessonPracticeDone(done, lesson) ||
          lessonBestStars(done, lesson, cumulative: 0) >= 1,
      hasChallenge: _storiesOfLesson(_unit, lesson).isNotEmpty,
      challenged:
          _storiesOfLesson(_unit, lesson).isNotEmpty &&
          lessonStepDone(done, lesson, chineseDareStep),
    );
  }

  /// CH-163：课学完＝学且练过。「闯」只点灯，不计入课与单元完成（已完成的课不会因新增的闯而退回）。
  bool _lessonFinished(ChineseUnitData data, int lesson) {
    final k = _lessonLamps(data, lesson);
    return lessonFinished(
      learned: k.learned,
      practiced: k.practiced,
      challenged: k.challenged,
      workshopEnabled: false,
    );
  }

  /// 课卡：共用模板 LessonCard（缩略图、课名、右侧星级/✓、下方学练闯三盏灯，灯可点）。
  Widget _lessonTile(ChineseUnitData data, TextbookLesson l) {
    final lamps = _lessonLamps(data, l.no);
    final learned = lamps.learned;
    final practiced = lamps.practiced;
    final stars = _lessonStarsOf(data, l.no);
    final finished = _lessonFinished(data, l.no);
    return LessonCard(
      key: ValueKey('lesson-${l.no}'),
      subject: 'chinese',
      lead: LessonCard.thumb(
        // 手机窄屏缩小缩略图，让「学练闯」三盏灯一行放下。
        width: MediaQuery.sizeOf(context).width < 500 ? 56 : 88,
        SceneAssets.lesson('chinese', data.unit, l.no) ??
            SceneAssets.unitThumb(
              'chinese',
              data.unit,
              fallback: UnitThumb(
                unit: _toc!.unit(data.unit),
                edition: widget.edition,
                volume: widget.volume,
              ),
            ),
      ),
      title: l.label,
      trailing: finished
          ? (stars > 0 ? '★' * stars.clamp(1, 3) : '✓')
          : (stars > 0 ? '★' * stars.clamp(0, 3) : null),
      trailingKey: ValueKey('lesson-stars-${l.no}'),
      bottom: Padding(
        padding: const EdgeInsets.only(top: 4),
        child: LessonLights(
          key: ValueKey('lesson-lights-${l.no}'),
          learned: learned,
          practiced: practiced,
          challenged: lamps.challenged,
          hasChallenge: lamps.hasChallenge,
          onTap: (lamp) => _onLampTap(lamp, l.no, learned, practiced),
        ),
      ),
      onTap: () => setState(() => _lesson = l.no),
    );
  }

  /// CH-203：点灯进对应环节；还不能进就提示一行。不改进度判定与解锁规则。
  void _onLampTap(String lamp, int lesson, bool learned, bool practiced) {
    final l = _learn[_unit]?.forLesson(lesson);
    switch (lamp) {
      case '学':
        if (l != null) {
          _openLearn(lesson, l);
        } else {
          setState(() => _lesson = lesson);
        }
      case '练':
        if (practiceNeedsLearn(
          hasLearnData: l != null,
          done: _done[_unit] ?? const {},
          lesson: lesson,
          unlockAll: widget.unlockAll,
        )) {
          _lampHint('先学完再练');
        } else {
          setState(() => _lesson = lesson);
        }
      default:
        // 闯＝本课剧情：直接打开第一章，读完点亮；没有剧情的课没有这盏灯。
        final stories = _storiesOfLesson(_unit, lesson);
        if (stories.isEmpty) {
          setState(() => _lesson = lesson);
        } else {
          final unit = _unit;
          _data?.then((d) {
            if (mounted && _unit == unit) {
              _openStory(stories.first, lesson, _storyTiles(d, lesson));
            }
          });
        }
    }
  }

  void _lampHint(String text) {
    ScaffoldMessenger.maybeOf(context)
      ?..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  /// 全册课数与已学课数（已学＝学习关完成，与进度环、横幅同一口径）。
  int get _totalLessons =>
      [for (final u in _toc!.unitNumbers) ..._toc!.lessonsOf(u)].length;

  int get _learnedLessons => [
    for (final u in _toc!.unitNumbers)
      for (final l in _toc!.lessonsOf(u))
        if (lessonLearned(_done[u] ?? const <String>{}, l.no)) l,
  ].length;

  /// 学科页场景横幅：语文横幅图 + 小雅；没有图时退回语文主题色 + 乐乐。
  /// 标题压在图上时用深色字 + 白色半透明底衬（对比度 ≥ 4.5）；不显示题量。
  Widget _subjectBanner(ChineseUnitData data) {
    final lessons = _toc!.lessonsOf(data.unit);
    final done = _done[_unit] ?? const <String>{};
    TextbookLesson? next;
    TextbookLesson? last;
    for (final l in lessons) {
      if (lessonLearned(done, l.no)) {
        last = l;
      } else {
        next ??= l;
      }
    }
    final target = next ?? (lessons.isEmpty ? null : lessons.first);
    final total = _totalLessons;
    final learned = _learnedLessons;
    final wide = MediaQuery.sizeOf(context).width >= 700;
    final narrow = MediaQuery.sizeOf(context).width < 640;
    final bg = SceneAssets.banner(
      'chinese',
      alignment: wide ? Alignment.centerRight : Alignment.centerLeft,
    );
    final ink = bg == null ? Colors.white : LxColors.text;
    final continueLabel = next == null && last != null
        ? '再学一遍'
        : (learned > 0 ? '继续学习' : '开始学习');
    return SceneBanner(
      key: const ValueKey('unit-banner'),
      minHeight: 220,
      colors: LxColors.gradientOf('chinese'),
      // 窄屏标题放不下「三年级上册 · 第一单元」会折成「第 / 一单元」：窄屏标题只放单元名，册名挪到副标题。
      title: narrow
          ? chineseUnitLabel(data.unit)
          : '${_toc!.volumeName} · ${chineseUnitLabel(data.unit)}',
      // 口径：已完成 N / M 课（本单元；完成＝学完且练到 1 星）。
      subtitle: lessons.isEmpty
          ? null
          : (narrow || last == null
                ? unitLearnedLabel(
                    _completedIn(data.unit, data),
                    lessons.length,
                  )
                : '${unitLearnedLabel(_completedIn(data.unit, data), lessons.length)} · 上次学到 ${last.label}'),
      background: bg,
      textBackdrop: bg == null ? null : const Color(0xE6FFFFFF),
      titleColor: ink,
      subtitleColor: bg == null ? Colors.white : LxColors.text,
      character:
          SceneAssets.character('zh_xiaoya_happy') ??
          const Mascot(MascotPose.cheer, size: 200),
      characterSize: 176,
      child: total <= 0
          ? null
          : ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(5),
                    child: Stack(
                      children: [
                        Container(
                          height: 10,
                          color: bg == null
                              ? const Color(0x4DFFFFFF)
                              : const Color(0x33000000),
                        ),
                        FractionallySizedBox(
                          widthFactor: lessons.isEmpty
                              ? 0
                              : (_completedIn(data.unit, data) / lessons.length)
                                    .clamp(0.0, 1.0),
                          child: Container(height: 10, color: ink),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 360),
                      child: LxButton.secondary(
                        key: const ValueKey('chinese-continue'),
                        label: continueLabel,
                        onPressed: () {
                          if (target != null) {
                            setState(() => _lesson = target.no);
                          }
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  /// 右栏进度卡：进度环 + 成长 + 当前单元各课对勾。
  Widget _progressCard(ChineseUnitData data) {
    final m = _m;
    final done = _done[_unit] ?? const <String>{};
    return ChineseProgressCard(
      // 口径：已完成＝学完且练到 1 星（全册各单元合计）。
      done: [for (final u in _toc!.unitNumbers) _completedIn(u, data)]
          .fold(0, (a, b) => a + b),
      total: _totalLessons,
      unitTitle: chineseUnitLabel(data.unit),
      lessons: [
        for (final l in _toc!.lessonsOf(data.unit))
          (label: '${l.no}. ${l.title}', learned: lessonLearned(done, l.no)),
      ],
      growth: m == null
          ? null
          : GrowthPanel(
              key: const ValueKey('growth-panel'),
              mastery: m,
              totalXp: _growth.totalXp,
            ),
    );
  }

  /// CH-163：单元页顶部「已完成 N / M 课」。
  /// 某单元「已完成」的课数：学完且练到 1 星。当前单元按真实星级；
  /// 别的单元没有题目数据，以「练过任一步」近似（选中该单元后会按星级校正）。
  int _completedIn(int unit, ChineseUnitData? data) {
    final done = _done[unit] ?? const <String>{};
    var n = 0;
    for (final l in _toc!.lessonsOf(unit)) {
      final practiced = unit == _unit && data != null
          ? _lessonLamps(data, l.no).practiced
          : lessonPracticeDone(done, l.no) ||
                lessonBestStars(done, l.no, cumulative: 0) >= 1;
      if (lessonCompleted(
        learned: lessonLearned(done, l.no),
        practiced: practiced,
      )) {
        n++;
      }
    }
    return n;
  }

  Widget _unitLearnedLine(ChineseUnitData data) {
    final lessons = _toc!.lessonsOf(data.unit);
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 4),
      child: Text(
        unitLearnedLabel(_completedIn(data.unit, data), lessons.length),
        key: const ValueKey('unit-learned-count'),
        style: const TextStyle(fontSize: 16, color: LxColors.text),
      ),
    );
  }

  /// CH-75：课内「练」里的「听写」（设计第 1.1 节）。本课「学」完成后出现（全部解锁时一律出现）；
  /// 只用本课会写字；不计星、不进课步骤，不改 completedSteps。
  List<Widget> _dictationEntry(int lesson) {
    final l = _learn[_unit]?.forLesson(lesson);
    if (l == null || l.writeChars.isEmpty) return const [];
    final learned = lessonLearned(_done[_unit] ?? const <String>{}, lesson);
    if (!learned && !widget.unlockAll) return const [];
    return [
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: _tile(
          key: const ValueKey('step-dictation'),
          title: '听写：看拼音，写在你的纸上',
          onTap: () => _push(
            DictationPage(
              cards: [
                for (final c in l.writeChars)
                  if (l.charCards[c] != null) l.charCards[c]!,
              ],
              onSpeakChar: CharVoice.ready ? _charVoice.play : null,
              onCharResult: _dictationReporter(_unit),
              onExit: () => Navigator.of(context).maybePop(),
            ),
          ),
        ),
      ),
    ];
  }

  /// CH-75：单元复习页的「听写」（设计第 1.1 节）：取本单元已学课的会写字，每次随机抽 5 个。
  List<Widget> _unitDictationEntry() {
    final u = _learn[_unit];
    if (u == null) return const [];
    final done = _done[_unit] ?? const <String>{};
    final cards = <CharCard>[
      for (final l in u.lessons)
        if (widget.unlockAll || lessonLearned(done, l.lesson))
          for (final c in l.writeChars)
            if (l.charCards[c] != null) l.charCards[c]!,
    ];
    if (cards.isEmpty) return const [];
    return [
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: _tile(
          key: const ValueKey('unit-dictation'),
          title: '单元听写：随机 5 个字',
          onTap: () => _push(
            DictationPage(
              cards: cards,
              rng: Random(),
              onSpeakChar: CharVoice.ready ? _charVoice.play : null,
              onCharResult: _dictationReporter(_unit),
              onExit: () => Navigator.of(context).maybePop(),
            ),
          ),
        ),
      ),
    ];
  }

  /// CH-137：课内「练」里的文字找茬与教材点连线入口（本单元数据，换数据不增加练习总量）。
  List<Widget> _lessonSpotAndLinkEntries(int lesson) {
    final spot = [
      for (final p in _spotPassages)
        if (p.unit == _unit) p,
    ];
    return [
      if (spot.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: _tile(
            key: const ValueKey('lesson-spot-entry'),
            title: '文字找茬：当小老师找错字',
            onTap: () => _push(
              SpotPage(
                passages: spot,
                onAnswer: _reporter(_unit, 'spot'),
                onExit: () => Navigator.of(context).maybePop(),
              ),
            ),
          ),
        ),
      // 字词连线（趣味 3 分、不合格）由课内「配对消除 · 字词」取代，同一批本单元字词数据。
      // 同类的配对消除收成一组，点开再看每一项（标题完整显示，不截断）。
      ...() {
        final tiles = <Widget>[
          for (final g in pinyinGroups(_pointGroups, unit: _unit))
            // CH-257：课页只列本课生字的连线，不再把整单元的都列在每一课。
            if (!isWordLinkGroup(g) &&
                pointGroupLesson(g) == lesson &&
                buildTextbookPointMatchConfig(g, _reporter(_unit, 'link')) !=
                    null)
              _tile(
                key: ValueKey('lesson-point-match-${g.id}'),
                title: pointMatchLabel(g),
                onTap: () {
                  final cfg = buildTextbookPointMatchConfig(
                    g,
                    _reporter(_unit, 'link'),
                  );
                  if (cfg == null) return;
                  // 字音连线趣味 3 分、不合格：同一批字音数据改用已合格的配对消除。
                  _push(
                    PairEliminatePage(
                      mode: PairMode.pinyin,
                      matchConfig: cfg,
                      onExit: () => Navigator.of(context).maybePop(),
                    ),
                  );
                },
              ),
        ];
        if (tiles.length <= 1) return tiles;
        return [
          _CollapseGroup(
            key: const ValueKey('lesson-point-match-group'),
            title: '配对消除：字与拼音',
            subtitle: '共 ${tiles.length} 组，点开选一组',
            children: tiles,
          ),
        ];
      }(),
    ];
  }

  /// 教材点专练（CH-96）：本单元的句中选词类教材点题，独立入口，不计入单元进度与成长。
  List<Widget> _textbookPointEntries() =>
      _pointEntriesAll().where((w) => !_isPlayEntry(w)).toList();

  /// 单元页的「玩一玩」：文字找茬、字音连线是动手玩的游戏，和读题做题的专练分栏。
  List<Widget> _unitPlayEntries() {
    final play = _pointEntriesAll().where(_isPlayEntry).toList();
    if (play.isEmpty) return const [];
    return [...play];
  }

  bool _isPlayEntry(Widget w) {
    final child = w is Padding ? w.child : null;
    final k = child?.key;
    if (k is! ValueKey<String>) return false;
    return k.value == 'spot-entry' || k.value.startsWith('point-match-');
  }

  List<Widget> _pointEntriesAll() {
    final spot = [
      for (final p in _spotPassages)
        if (p.unit == _unit) p,
    ];
    return [
      if (spot.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: _tile(
            key: const ValueKey('spot-entry'),
            title: '文字找茬：当小老师找错字',
            onTap: () => _push(
              SpotPage(
                passages: spot,
                onAnswer: _reporter(_unit, 'spot'),
                onExit: () => Navigator.of(context).maybePop(),
              ),
            ),
          ),
        ),
      for (final g in sentenceFillGroups(_pointGroups, unit: _unit))
        if (buildTextbookPointFillConfig(g, widget.onAnswer) != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _pointPracticeTile(
              g.point,
              key: ValueKey('point-${g.id}'),
              onPressed: () {
                final cfg = buildTextbookPointFillConfig(g, widget.onAnswer);
                if (cfg == null) return;
                _push(
                  SentenceFillPage(
                    unitTitle: chineseUnitLabel(_unit),
                    knowledge: _pointName(g.point),
                    // 手机上标题放不下「教材点专练 · …」会被截成省略号：标题只放点名，全名写进提示行。
                    title: g.point,
                    hint: '教材点专练：${g.point}。读一读题目，选出正确的答案',
                    config: cfg,
                    onExit: () => Navigator.of(context).maybePop(),
                  ),
                );
              },
            ),
          ),
      for (final g in pinyinGroups(_pointGroups, unit: _unit)) ...[
        if (buildTextbookPointChoiceConfig(g, widget.onAnswer) != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _pointPracticeTile(
              g.point,
              key: ValueKey('point-${g.id}'),
              onPressed: () {
                final cfg = buildTextbookPointChoiceConfig(g, widget.onAnswer);
                if (cfg == null) return;
                _push(
                  SentenceFillPage(
                    unitTitle: chineseUnitLabel(_unit),
                    knowledge: _pointName(g.point),
                    // 手机上标题放不下「教材点专练 · …」会被截成省略号：标题只放点名，全名写进提示行。
                    title: g.point,
                    hint: '教材点专练：${g.point}。读一读题目，选出正确的答案',
                    config: cfg,
                    onExit: () => Navigator.of(context).maybePop(),
                  ),
                );
              },
            ),
          ),
        if (!isWordLinkGroup(g) &&
            buildTextbookPointMatchConfig(g, _reporter(_unit, 'link')) != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _tile(
              key: ValueKey('point-match-${g.id}'),
              title: pointMatchLabel(g),
              onTap: () {
                final cfg = buildTextbookPointMatchConfig(
                  g,
                  _reporter(_unit, 'link'),
                );
                if (cfg == null) return;
                // 字音连线趣味 3 分、不合格：同一批字音数据改用已合格的配对消除。
                _push(
                  PairEliminatePage(
                    mode: PairMode.pinyin,
                    matchConfig: cfg,
                    onExit: () => Navigator.of(context).maybePop(),
                  ),
                );
              },
            ),
          ),
      ],
    ];
  }

  /// 语文园地学页（CH-106）：本单元园地各栏任务与方法、日积月累篇名、读书吧打卡清单；
  /// 练习为本单元园地、读书吧的选择题，独立入口，不计单元进度与成长。
  List<Widget> _gardenEntry() {
    final g = _gardenCards.where((e) => e.unit == _unit);
    if (g.isEmpty) return const [];
    final garden = g.first;
    final items = [
      for (final grp in pinyinGroups(_pointGroups, unit: _unit))
        if (grp.id.startsWith('garden') || grp.id.startsWith('reading-bar'))
          ...grp.items,
    ];
    final cfg = items.isEmpty
        ? null
        : buildTextbookPointChoiceConfig(
            TextbookPointGroup(
              id: 'garden-all-$_unit',
              unit: _unit,
              page: garden.page,
              point: garden.garden,
              template: 'pinyin-match',
              items: items,
            ),
            widget.onAnswer,
          );
    return [
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: _tile(
          key: const ValueKey('step-garden'),
          title: '${garden.garden}：读一读，练一练',
          onTap: () => _push(
            GardenCardsPage(
              garden: garden,
              onPractice: cfg == null
                  ? null
                  : () => _push(
                      SentenceFillPage(
                        unitTitle: chineseUnitLabel(_unit),
                        knowledge: _pointName(garden.garden),
                        title: garden.garden,
                        hint: '读一读题目，选出正确的答案',
                        config: cfg,
                        onExit: () => Navigator.of(context).maybePop(),
                      ),
                    ),
              onExit: () => Navigator.of(context).maybePop(),
            ),
          ),
        ),
      ),
    ];
  }

  /// 课后题要点（CH-100）：本课要点卡与选择题练习，独立入口，不计单元进度与成长。
  List<Widget> _afterClassEntry(int lesson) {
    final a = _afterClass.where((e) => e.lesson == lesson && e.unit == _unit);
    if (a.isEmpty) return const [];
    final l = a.first;
    // CH-205：课后题要点计入成长（经验、星级），并记本课完成，练灯随之亮。
    final cfg = buildTextbookPointChoiceConfig(
      l.group,
      _reporter(_unit, chineseAfterClassStep),
    );
    return [
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: _tile(
          key: const ValueKey('step-after-class'),
          title: '课后题要点：读一读，练一练',
          onTap: () => _push(
            AfterClassPage(
              lesson: l,
              onPractice: cfg == null
                  ? null
                  : () => _push(
                      SentenceFillPage(
                        unitTitle: chineseUnitLabel(_unit),
                        lessonName: _lessonLabel(_unit, l.lesson),
                        title: '课后题要点',
                        hint: '读一读题目，选出正确的答案',
                        config: cfg,
                        onComplete: () => _complete(
                          _unit,
                          chineseAfterClassStep,
                          lesson: l.lesson,
                          kps: [
                            for (final i in l.group.items)
                              _kp.kpFor(
                                _unit,
                                chineseAfterClassStep,
                                '${l.group.id}-${i.id}',
                              ),
                          ],
                        ),
                        onExit: () => Navigator.of(context).maybePop(),
                      ),
                    ),
              onExit: () => Navigator.of(context).maybePop(),
            ),
          ),
        ),
      ),
    ];
  }

  static const bool _workshopEntryEnabled = false;

  /// CH-66-e：汉字工坊（第一单元样板）。集齐本单元知识卡后开放。
  /// CH-94：教材全册正文没有偏旁讲法，汉字工坊入口下线（页面与题数据保留，不再从课页进入）。
  List<Widget> _workshopEntry(ChineseUnitData data, int lesson) {
    if (!_workshopEntryEnabled) return const [];
    final u = _learn[_unit];
    if (_unit != 1 || u == null || data.cardsOfLesson(lesson).isEmpty) {
      return const [];
    }
    final done = _done[_unit] ?? const <String>{};
    final open = u.lessons.every(
      (l) => lessonStepDone(done, l.lesson, chineseLearnStep),
    );
    final cleared = lessonStepDone(done, lesson, chineseWorkshopStep);
    final unit = _unit;
    final title = _toc!.lessonsOf(unit).firstWhere((l) => l.no == lesson).label;
    return [
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: _stepRow(
          key: const ValueKey('step-workshop'),
          iconKey: ValueKey('step-workshop-${cleared ? 'done' : 'todo'}'),
          done: cleared,
          label: open ? '闯：汉字工坊' : '闯：汉字工坊（集齐本单元知识卡后开放）',
          onPressed: !open
              ? null
              : () => _push(
                  WorkshopPage(
                    lessonTitle: title,
                    config: buildRadicalPickConfig(
                      data,
                      _reporter(unit, 'radical'),
                      lesson: lesson,
                      sound: false,
                    ),
                    onComplete: () =>
                        _complete(unit, chineseWorkshopStep, lesson: lesson),
                  ),
                ),
        ),
      ),
    ];
  }

  /// 整行入口卡（共用 LessonCard）：文字可换行、不截断；没有回调时压淡。
  Widget _tile({
    required Key key,
    required String title,
    String? subtitle,
    String? trailing,
    IconData icon = Icons.play_circle_outline,
    Widget? bottom,
    VoidCallback? onTap,
  }) => LessonCard(
    key: key,
    subject: 'chinese',
    lead: LessonCard.iconBlock('chinese', icon),
    title: title,
    subtitle: subtitle,
    trailing: trailing,
    bottom: bottom,
    locked: onTap == null,
    onTap: onTap,
  );

  /// 步骤入口卡：整行 LessonCard，完成打 ✓，可带「看动画」小按钮。
  Widget _stepRow({
    required Key key,
    required Key iconKey,
    required bool done,
    required String label,
    required VoidCallback? onPressed,
    Widget? bottom,
    String? subtitle,
  }) {
    return LessonCard(
      key: key,
      subject: 'chinese',
      lead: LessonCard.iconBlock(
        'chinese',
        done ? Icons.check_circle : Icons.radio_button_unchecked,
      ),
      title: label,
      subtitle: subtitle,
      // 完成状态给测试和读屏用：键放在右侧标记上。
      trailing: done ? '✓' : '○',
      trailingKey: iconKey,
      bottom: bottom,
      locked: onPressed == null,
      onTap: onPressed,
    );
  }

  /// 某课的六个掌握步骤；该课没有题的步骤置灰并提示「题目补充中」。
  List<Widget> _lessonSteps(ChineseUnitData data, int lesson) {
    final unit = _unit;
    final d = data.forLesson(lesson);
    final lessonRounds = [
      for (final r in _rounds)
        if (r.lesson == lesson) r,
    ];
    void done(String step) => _complete(
      unit,
      step,
      lesson: lesson,
      kps: [
        for (final id in _stepItemIds(data, lesson, step))
          _kp.kpFor(unit, step, id),
      ],
    );
    int stars(String step) => _lessonStepStars(data, lesson, step);
    final games = _gameEntries(data, d, lesson, lessonRounds);
    return [
      // CH-131：「练」以动手玩为主，游戏入口排最前；选择题类步骤只作巩固。
      if (games.isNotEmpty)
        const Padding(
          padding: EdgeInsets.only(bottom: 8),
          child: Text(
            '练：动手玩一玩',
            key: ValueKey('practice-play-title'),
            style: TextStyle(color: LxColors.text, fontWeight: FontWeight.w800),
          ),
        ),
      ...games,
      // 文字找茬、字音连线是动手玩的游戏，和上面的玩法放在一起。
      ..._lessonSpotAndLinkEntries(lesson),
      // 读题做题的几类（课后题要点、语文园地、教材点专练、单元阅读、单元听写）不算游戏，单独成栏。
      const Padding(
        padding: EdgeInsets.only(bottom: 8),
        child: Text(
          '练一练：读题做题',
          key: ValueKey('practice-quiz-title'),
          style: TextStyle(color: LxColors.text, fontWeight: FontWeight.w800),
        ),
      ),
      // CH-131：课后题要点（读一读+练一练）并入「练」的动手部分，不再排在选择题之后。
      ..._afterClassEntry(lesson),
      // CH-131：语文园地字卡（读一读，练一练）也从课内「练」点得到，不只在单元页。
      ..._gardenEntry(),
      const Padding(
        padding: EdgeInsets.only(bottom: 8),
        child: Text(
          '巩固：再玩几步',
          key: ValueKey('practice-review-title'),
          style: TextStyle(color: LxColors.text, fontWeight: FontWeight.w800),
        ),
      ),
      _stepButton(
        'match',
        '配对消除：字音连线（第一步 字义与词义）',
        d.matchPairs.isEmpty
            ? null
            : () => _pushPractice(
                lesson,
                // CH-211：字音连线改用已合格的配对消除（每组 5 对、一屏放得下），
                // 与原「玩一玩：配对消除」同一批字音数据，并成一个入口。
                PairEliminatePage(
                  mode: PairMode.pinyin,
                  matchConfig: buildMatchConfig(d, _reporter(unit, 'match')),
                  groupSize: 5,
                  onExit: () => Navigator.of(context).maybePop(),
                  onComplete: () => done('match'),
                ),
              ),
        lesson: lesson,
        stars: stars('match'),
        lessonAnim: matchAnimationForLesson(_anims, d.matchPairs),
      ),
      _stepButton(
        'radical',
        '找字：听读音找字（字音字形辨认）',
        data.cardsOfLesson(lesson).isEmpty
            ? null
            : () {
                // CH-211：优先用已合格的「找字」格子玩法；本课带拼音的字太少时退回原三选一。
                final grid = buildRadicalSoundGrid(
                  data,
                  _reporter(unit, 'radical'),
                  lesson: lesson,
                );
                _pushPractice(
                  lesson,
                  grid != null
                      ? RadicalGridPage(
                          key: const ValueKey('radical-sound-grid'),
                          config: grid.config,
                          question: grid.question,
                          onComplete: () => done('radical'),
                        )
                      : RadicalPickPage(
                          config: buildRadicalPickConfig(
                            data,
                            _reporter(unit, 'radical'),
                            lesson: lesson,
                            clues: _radicalClues(lesson),
                          ),
                          onComplete: () => done('radical'),
                        ),
                );
              },
        lesson: lesson,
        stars: stars('radical'),
      ),
      _stepButton(
        'wordchain',
        '词语接龙练习',
        lessonRounds.isEmpty
            ? null
            : () => _pushPractice(
                lesson,
                WordRoadPage(
                  title: '词语接龙练习',
                  rounds: roadRoundsForPlay(
                    lessonRounds,
                    _rounds,
                    rng: Random(),
                  ),
                  onAnswer: _reporter(unit, 'wordchain'),
                  onComplete: () => done('wordchain'),
                ),
              ),
        lesson: lesson,
        stars: stars('wordchain'),
      ),
      _stepButton(
        'sentence',
        '词卡拖拼：句中用词',
        wordTileFromUnitRecords(d.sentenceFills).isEmpty
            ? null
            : () => _pushPractice(
                lesson,
                WordTilePage(
                  items: wordTileFromUnitRecords(d.sentenceFills)
                      .take(12)
                      .toList(),
                  groupSize: 6,
                  onAnswer: _reporter(unit, 'sentence'),
                  onComplete: () => done('sentence'),
                ),
              ),
        lesson: lesson,
        stars: stars('sentence'),
      ),
      _stepButton(
        'falling',
        '找字：按题干点出要找的字（第三步 举一反三）',
        d.fallingTargets.isEmpty
            ? null
            : () => _pushPractice(
                lesson,
                RadicalGridPage(
                  config: buildFallingConfig(d, _reporter(unit, 'falling')),
                  question: d.fallingQuestion,
                  onComplete: () => done('falling'),
                ),
              ),
        lesson: lesson,
        stars: stars('falling'),
      ),
      _stepButton(
        'transfer',
        '词卡拖拼：举一反三',
        wordTileFromUnitRecords(d.transferFills).isEmpty
            ? null
            : () => _pushPractice(
                lesson,
                WordTilePage(
                  title: '举一反三 · 词卡拖拼',
                  items: wordTileFromUnitRecords(d.transferFills)
                      .take(12)
                      .toList(),
                  groupSize: 6,
                  onAnswer: _reporter(unit, 'transfer'),
                  onComplete: () => done('transfer'),
                ),
              ),
        lesson: lesson,
        stars: stars('transfer'),
      ),
    ];
  }

  MatchConfig? _lessonWordLinkConfig(int unit, int lesson) {
    final cards = _learn[unit]?.forLesson(lesson)?.charCards;
    if (cards == null || cards.isEmpty) return null;
    return buildLessonWordLinkConfig(
      cards,
      _reporter(unit, 'match'),
      idPrefix: 'wl-$unit-$lesson',
    );
  }

  /// CH-103：CH-86 重做的游戏页（配对消除、词卡拖拼、配对消除·字词）的课页入口。
  /// 独立入口，不计单元通关与星级；答题照常上报，计入游戏触及点。
  List<Widget> _gameEntries(
    ChineseUnitData data,
    ChineseUnitData d,
    int lesson,
    List<WordChainRound> lessonRounds,
  ) {
    final unit = _unit;
    Widget entry(String key, String label, Widget Function() page) => Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: _tile(
        key: ValueKey(key),
        title: label,
        onTap: () => _push(page()),
      ),
    );
    return [
      // CH-211：「玩一玩：配对消除」「玩一玩：词卡拖拼」与「巩固」里的字音连线、句中用词
      // 是同一批题，并成一个入口：留在「巩固」的步骤里（带进度与星级），这里不再重复。
      // 词牌搭路不再放进「玩一玩」：每课接龙题只有 1～6 条，各单元用生字卡和词语表
      // 也凑不满 8 条不同的路（1～5 条），重复多、趣味不够。字词改由配对消除·字词覆盖；
      // 「巩固」里的「词语接龙练习」步骤保留，只当练习，不算游戏。
      // 配对消除·字词：每课只用本课生字卡上的字和词语（不再整单元共用一组）。
      if (_lessonWordLinkConfig(unit, lesson) case final cfg?)
        entry(
          'game-pair-word-$lesson',
          '玩一玩：配对消除 · 字词',
          () => PairEliminatePage(
            mode: PairMode.pinyin,
            wordLink: true,
            matchConfig: cfg,
            onExit: () => Navigator.of(context).maybePop(),
          ),
        ),
    ];
  }

  Widget _unitBar(ChineseUnitData? data, {bool compact = false}) {
    return ChineseUnitGrid(
      key: const ValueKey('unit-bar'),
      compactWideColumns: compact ? 8 : null,
      cards: [
        for (final u in _toc!.unitNumbers)
          ChineseUnitCard(
            key: ValueKey('unit-$u'),
            label: _unlocked(u) && _unitComplete(u)
                ? '${chineseUnitLabel(u)} ✓'
                : chineseUnitLabel(u),
            // 主题名只认目录数据的 name；toc.json 没有主题名就一律不显示（不拿「习作单元」等代替，也不留空行）。
            theme: _toc!.units.any((x) => x.name != null)
                ? (MediaQuery.sizeOf(context).width < 600
                      ? null
                      : (_toc!.unit(u)?.name ?? '\u00A0'))
                : null,
            progress: !_unlocked(u)
                ? '未开放'
                : '已完成 ${_completedIn(u, data)} / ${_toc!.lessonsOf(u).length} 课',
            thumb: !_unlocked(u) || SceneAssets.unit('chinese', u) == null
                ? null
                : SizedBox(
                    key: ValueKey('unit-scene-$u'),
                    width: double.infinity,
                    height: double.infinity,
                    child: SceneAssets.unitThumb('chinese', u),
                  ),
            locked: !_unlocked(u),
            compact: compact,
            selected: u == _unit,
            onTap: _unlocked(u) ? () => _selectUnit(u) : null,
          ),
      ],
    );
  }

  /// 当前学习位置跟着本页的单元、课走（反馈入口据此补单元、课）。
  /// 练习、学习、阅读等页都是从这里压栈，进入前最近一次构建已写好位置。
  void _syncLocation() {
    if (_toc == null) return;
    final unit = '$_unit';
    final lesson = _lesson;
    if (lesson == null) {
      if (LearningLocation.subject != 'chinese' ||
          LearningLocation.unit != unit ||
          LearningLocation.lesson != null) {
        LearningLocation.enterUnit('chinese', unit);
      }
    } else if (LearningLocation.subject != 'chinese' ||
        LearningLocation.unit != unit ||
        LearningLocation.lesson != '$lesson') {
      LearningLocation.enterLesson('chinese', unit, '$lesson');
    }
  }

  @override
  Widget build(BuildContext context) {
    _syncLocation();
    final unit = _unit;
    if (_toc == null) {
      return LessonScaffold(
        subject: 'chinese',
        title: '乐乐学·语文',
        onClose: widget.onExit,
        body: _tocError != null
            ? const LxEmptyState(
                key: ValueKey('toc-error'),
                message: '课本目录加载失败，请稍后再试',
                illustration: Mascot(MascotPose.think),
              )
            : const Center(
                child: LxSkeleton(
                  height: 120,
                  width: 240,
                  delay: Duration.zero,
                ),
              ),
      );
    }
    return MinorModeScope(
      userId: widget.userId.value,
      transport: widget.minorStateTransport,
      child: PopScope(
        // 由本入口接管返回：先通知 hub，再由 hub 移除本路由。
        canPop: false,
        onPopInvokedWithResult: (didPop, result) {
          if (!didPop) widget.onExit();
        },
        child: LessonScaffold(
          subject: 'chinese',
          title: '乐乐学·语文',
          // 学科总览页不画学练闯环节条（与数学学科页一致）；进课后才有。
          onClose: widget.onExit,
          body: FutureBuilder<ChineseUnitData>(
            key: ValueKey('unit-body-$unit'),
            future: _data,
            builder: (context, snap) {
              if (snap.hasError) {
                return const LxEmptyState(
                  message: '题目加载失败，请稍后再试',
                  illustration: Mascot(MascotPose.think),
                );
              }
              final data = snap.data;
              if (data == null) {
                return const Center(
                  child: LxSkeleton(
                    height: 120,
                    width: 240,
                    delay: Duration.zero,
                  ),
                );
              }
              final overview = _lesson == null;
              // 未成年人提示：不占布局，浮在页面底部的轻量小条（见下方 Stack），点「知道了」后记住不再弹。
              final noticeText = MinorModeScope.of(context).noticeText;
              final showNotice = !_noticeDismissed && noticeText != null;
              final notice = <Widget>[
                if (_book
                    .planToday(widget.clock())
                    .knowledgePointIds
                    .isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      '今日有 ${_book.planToday(widget.clock()).knowledgePointIds.length} 个知识点该复习了：再玩一遍对应的步骤，答满 $reviewBatch 题就算一次复习',
                      key: const ValueKey('review-due'),
                      style: const TextStyle(color: LxColors.text),
                    ),
                  ),
              ];
              final progressText = Text(
                _progressText(unit),
                key: const ValueKey('unit-progress'),
                style: TextStyle(
                  color: overview ? LxColors.textSecondary : LxColors.text,
                  fontSize: overview ? 14 : null,
                ),
              );
              // 总览（学科页）：共用 UnitPageLayout（横幅 → 课卡 → 故事 → 其余入口）；
              // 进课后是共用 LessonStepsLayout，只留本课（不再画单元条与进度卡）。
              final unitHeading = Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  MediaQuery.sizeOf(context).width < 640
                      ? '${_toc!.volumeName} · 单元目录'
                      : '单元目录',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: LxColors.text,
                  ),
                ),
              );
              Widget stage(String key, String label) => Padding(
                padding: const EdgeInsets.only(top: 8, bottom: 8),
                child: Text(
                  label,
                  key: ValueKey(key),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: LxColors.text,
                  ),
                ),
              );
              final Widget content;
              if (overview) {
                final film = _storyFilmEntry();
                final films = _unitFilmEntries();
                final quiz = <Widget>[
                  ..._unitDictationEntry(),
                  ..._textbookPointEntries(),
                  ..._gardenEntry(),
                  ..._examEntries(unit),
                  _stepButton(
                    'reading',
                    '单元阅读：分析内容主要意思',
                    () => _push(
                      ReadingPage(
                        data: data.reading,
                        onAnswer: _reporter(unit, 'reading'),
                        onComplete: () => _complete(unit, 'reading'),
                      ),
                    ),
                  ),
                ];
                final play = _unitPlayEntries();
                content = UnitPageLayout(
                  listKey: const ValueKey('chinese-overview'),
                  banner: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ...notice,
                      if (_volumeDone(data)) _volumeDoneCard(),
                      _subjectBanner(data),
                      const SizedBox(height: 16),
                      unitHeading,
                      _unitBar(data),
                      const SizedBox(height: 8),
                      _unitLearnedLine(data),
                      progressText,
                      const SizedBox(height: 12),
                    ],
                  ),
                  story: film.isEmpty
                      ? null
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: film,
                        ),
                  entryLabel: '本单元的课',
                  tiles: [
                    for (final l in _toc!.lessonsOf(data.unit))
                      _lessonTile(data, l),
                  ],
                  sections: [
                    if (films.isNotEmpty)
                      UnitPageSection(label: '单元讲解片', tiles: films),
                    UnitPageSection(label: '练一练：读题做题', tiles: quiz),
                    if (play.isNotEmpty)
                      UnitPageSection(label: '玩一玩：找茬与连线', tiles: play),
                  ],
                  // 进度卡（进度环、成长）只留这一张，放在页面最底。
                  footer: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _progressCard(data),
                      if (_noticeDismissed && noticeText != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 16),
                          child: Text(
                            noticeText,
                            key: const ValueKey('minor-notice-line'),
                            style: const TextStyle(
                              color: LxColors.text,
                              fontSize: 12,
                            ),
                          ),
                        ),
                    ],
                  ),
                );
              } else {
                final lesson = _lesson!;
                final stories = _storiesOfLesson(unit, lesson);
                final learnEntries = _learnEntries(lesson);
                content = Column(
                  children: [
                    _navDataSet(data),
                    Expanded(
                      child: LessonStepsLayout(
                        art: LessonStepsLayout.artImage(
                          'chinese',
                          SceneAssets.lesson(
                                'chinese',
                                unit,
                                lesson,
                                fit: BoxFit.fill,
                              ) ??
                              SceneAssets.unit('chinese', unit),
                          key: const ValueKey('lesson-art'),
                        ),
                        heading: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                LxButton.secondary(
                                  key: const ValueKey('lesson-back'),
                                  label: '‹ 回到课列表',
                                  expand: false,
                                  onPressed: () =>
                                      setState(() => _lesson = null),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            LessonStepsLayout.headingText(
                              key: const ValueKey('lesson-heading'),
                              titleKey: const ValueKey('lesson-title'),
                              goalKey: const ValueKey('unit-progress'),
                              ordinal: chineseUnitLabel(unit),
                              title: _lessonLabel(unit, lesson),
                              goal: _progressText(unit),
                            ),
                          ],
                        ),
                        // 步骤分学、练、闯三段，只放本课的内容。
                        steps: [
                          ...notice,
                          if (learnEntries.isNotEmpty) ...[
                            stage('stage-learn', '学'),
                            ...learnEntries,
                          ],
                          stage('stage-practice', '练'),
                          ..._lessonSteps(data, lesson),
                          ..._dictationEntry(lesson),
                          if (stories.isNotEmpty ||
                              _workshopEntry(data, lesson).isNotEmpty) ...[
                            stage('stage-dare', '闯'),
                            for (final c in stories)
                              _storyButton(
                                context,
                                c,
                                lesson,
                                tiles: _storyTiles(data, lesson),
                              ),
                            ..._workshopEntry(data, lesson),
                          ],
                        ],
                      ),
                    ),
                  ],
                );
              }
              return Stack(
                children: [
                  Positioned.fill(bottom: showNotice ? 84 : 0, child: content),
                  if (showNotice)
                    Align(
                      alignment: Alignment.bottomCenter,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 720),
                          child: Material(
                            key: const ValueKey('minor-notice-banner'),
                            elevation: 6,
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(14, 6, 6, 6),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      noticeText,
                                      key: const ValueKey('minor-notice'),
                                      style: const TextStyle(
                                        fontSize: 13,
                                        color: LxColors.text,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  FilledButton(
                                    key: const ValueKey('minor-notice-dismiss'),
                                    onPressed: _dismissNotice,
                                    style: FilledButton.styleFrom(
                                      minimumSize: const Size(80, 44),
                                      backgroundColor: LxColors.subjectColor(
                                        'chinese',
                                      ),
                                      foregroundColor: Colors.white,
                                      textStyle: const TextStyle(
                                        fontFamily: LxTheme.fontFamily,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    child: const Text('知道了'),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// 教材点专练入口：点名可能很长（如「园地一·成语特点」），按钮一行放不下会被截成省略号、分不清哪一项。
/// 点名放在按钮上方并允许换行，按钮只写「教材点专练」。
Widget _pointPracticeTile(
  String point, {
  required Key key,
  required VoidCallback onPressed,
}) {
  // 整行卡片，点名写在卡片里、可换行（不再是孤零零的「教材点专练」按钮）。
  return LessonCard(
    key: key,
    subject: 'chinese',
    lead: LessonCard.iconBlock('chinese', Icons.edit_note),
    title: point,
    subtitle: '教材点专练',
    onTap: onPressed,
  );
}

/// 同类入口收成一组：整行卡片，点开显示每一项，再点收起。
class _CollapseGroup extends StatefulWidget {
  const _CollapseGroup({
    super.key,
    required this.title,
    required this.children,
    this.subtitle,
  });
  final String title;
  final String? subtitle;
  final List<Widget> children;

  @override
  State<_CollapseGroup> createState() => _CollapseGroupState();
}

class _CollapseGroupState extends State<_CollapseGroup> {
  bool _open = false;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      LessonCard(
        key: const ValueKey('group-toggle'),
        subject: 'chinese',
        lead: LessonCard.iconBlock('chinese', Icons.layers_outlined),
        title: widget.title,
        subtitle: widget.subtitle,
        trailing: _open ? '收起' : '展开',
        onTap: () => setState(() => _open = !_open),
      ),
      if (_open)
        Padding(
          padding: const EdgeInsets.only(left: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: widget.children,
          ),
        ),
    ],
  );
}
