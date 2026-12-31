import 'exam/chemistry_exam.dart';
import 'exam/chemistry_exam_sync.dart';

import 'package:shared/exam.dart' show ExamScope;

import 'dart:math' as math;

import 'content/game_shuffle.dart';
import 'content/play_coverage.dart';
import 'content/chemistry_assets.dart';
import 'content/fragment_words_model.dart';
import 'content/pour_sort_model.dart';
import 'content/valence_build_model.dart';
import 'content/oxygen_maker_model.dart';
import 'content/practice_lab_model.dart';
import 'content/water_filter_model.dart';
import 'content/triple_match_model.dart';

import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:shared/feedback/learning_location.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/lesson_lamps.dart';
import 'package:shared/progress/persistent_progress_storage.dart';
import 'package:shared/progress/progress_store.dart';
import 'package:shared/progress/resume_target.dart';
import 'package:shared/widgets/widgets.dart';

import 'config.dart';
import 'slices/fragment_words/fragment_words_page.dart';
import 'slices/pour_sort/balance_level_page.dart';
import 'slices/valence/valence_build_page.dart';
import 'slices/gas_trial/oxygen_maker_page.dart';
import 'slices/sim_trial/sim_trial_page.dart';
import 'slices/practice_lab/air_station_page.dart';
import 'slices/practice_lab/atom_model_page.dart';
import 'slices/water_filter/water_filter_page.dart';
import 'slices/pour_sort/collect_level_page.dart';
import 'slices/pour_sort/invariant_level_page.dart';
import 'slices/pour_sort/pour_sort_page.dart';
import 'slices/triple_match/triple_match_page.dart';
import 'content/appendix_review_loader.dart';
import 'slices/learn/review_appendix_page.dart';
import 'data/platform_sync.dart';
import 'content/basket_model.dart';
import 'content/build_loader.dart';
import 'content/build_run_model.dart';
import 'content/lab_bench_model.dart';
import 'content/phenomenon_model.dart';
import 'content/unit1_experiment_loader.dart';
import 'content/unit2_experiment_loader.dart';
import 'content/unit3_experiment_loader.dart';
import 'content/unit4_experiment_loader.dart';
import 'content/unit6_experiment_loader.dart';
import 'content/unit5_experiment_loader.dart';
import 'content/unit7_experiment_loader.dart';
import 'content/chemistry_guide.dart';
import 'content/display_name.dart';
import 'content/experiment_models.dart';
import 'content/lesson_question_loader.dart';
import 'content/chemistry_catalog.dart';
import 'content/chemistry_edition.dart';
import 'content/lessons.dart';
import 'content/recipe_data.dart';
import 'learn/challenge_progress.dart';
import 'learn/explain_data.dart';
import 'learn/learn_data.dart';
import 'learn/learn_progress.dart';
import 'slices/learn/learn_page.dart';
import 'slices/unit_story_page.dart';

import 'package:shared/story_film/story_film_widgets.dart';

import 'slices/lesson_lights.dart';
import 'slices/lesson_picture.dart';
import 'slices/recipe/recipe_page.dart';
import 'content/sort_loader.dart';
import 'content/step_flow_adapter.dart';
import 'content/question.dart';
import 'content/unit1_question_loader.dart';
import 'content/unit_gate.dart';
import 'content/unit_lessons_done.dart';
import 'content/unit_manifest.dart';
import 'content/chemistry_unit1_drop_content.dart';
import 'content/chemistry_unit1_drop_level2_content.dart';
import 'scoring/chemistry_scoring.dart';
import 'scoring/progress_repository.dart';
import 'scoring/review_queue.dart';
import 'slices/e1_collect_method/e1_page.dart';
import 'slices/e2_h2o2_oxygen/e2_page.dart';
import 'slices/e3_oxygen_test/e3_page.dart';
import 'slices/e4_charcoal_iron/e4_page.dart';
import 'slices/experiment/prediction_page.dart';
import 'slices/experiment/fix_setup_page.dart';
import 'slices/experiment/spot_error_page.dart';
import 'slices/experiment/variable_dial_page.dart';
import 'slices/f01_build/formula_build_run_page.dart';
import 'slices/particle/particle_bench_page.dart';
import 'slices/particle/particle_run_page.dart';
import 'content/particle_bench_model.dart';
import 'slices/basket/basket_page.dart';
import 'slices/f01_build/build_page.dart';
import 'slices/lab_bench/lab_bench_page.dart';
import 'slices/phenomenon/phenomenon_page.dart';
import 'slices/f01_build/build_run_page.dart';
import 'slices/f02_sort/sort_page.dart';
import 'slices/chem_svg.dart';
import 'slices/progress_page.dart';
import 'slices/quiz_page.dart';
import 'slices/review/review_page.dart';
import 'slices/intro_gate.dart';
import 'slices/u1_drop_select/change_animation.dart';
import 'slices/u1_drop_select/property_animation.dart';
import 'slices/u1_drop_select/u1_drop_select_page.dart';
import 'slices/u1_match/instrument_use_animation.dart';
import 'slices/u1_safety/u1_safety_page.dart';
import 'slices/u1_match/u1_match_page.dart';
import 'slices/unit_animation/unit_animation_page.dart';

/// hub 调用的学科入口（契约 #141 第 2 节）。
///
/// 只接收 [userId] 与 [subject]，返回时调用 [onExit]，由 hub 回到入口页。
/// 独立运行的 main.dart 保留，不受影响。
/// 可选 [stage] 为学生资料中的学段（0029 第 3 条）；null 表示用学科自身起步学段。当前不改变内容（S-19-c）。
Widget buildSubjectEntry({
  required UserId userId,
  required SubjectCode subject,
  required VoidCallback onExit,
  Stage? stage,
  // 学科进度存储（0031 第 1 条）。未传入时用内存实现（仅开发与测试，不落盘）。
  ProgressStorage? storage,
  // 掌握事件来源（C1-07-b，D-18d）。由平台出口提供后传入；未传入时学习进度页只显示本地计分。
  MasteryEventSource? masteryEvents,
  // 会话令牌（hub-contract.md §9，S-49-a）：每次发请求时调用取当前值；null 或函数返回 null 时不发服务端请求，只存本地。
  String? Function()? sessionToken,
  // 401 后取新令牌重发一次（S-81-k、C-IN-262）；hub 注入 AuthController.renewToken，未传入则不重发。
  Future<String?> Function(String? failed)? renewToken,
  // 数据平台地址与 HTTP 客户端：默认取 LELEXUE_DATA_PLATFORM_BASE_URL；仅测试注入。
  String? dataPlatformBaseUrl,
  http.Client? httpClient,
  // 学习数据资源包：默认化学资源包；仅测试注入（C-IN-12）。
  AssetBundle? learnBundle,
  // 版本与册（S-54-a 第 2.2 节，hub 选册后传入）；null、未发布或读不到时回落缺省册。
  String? edition,
  String? volume,
}) {
  return _ChemistryEntry(
    edition: edition,
    volume: volume,
    userId: userId,
    onExit: onExit,
    storage: storage,
    masteryEvents: masteryEvents,
    sessionToken: sessionToken,
    renewToken: renewToken,
    dataPlatformBaseUrl: dataPlatformBaseUrl,
    httpClient: httpClient,
    learnBundle: learnBundle,
  );
}

/// 目录、课与关卡入口的统一样式（视觉 v2，C-IN-25）：白卡柔阴影，行高≥56，标题字号≥16，右侧箭头；
/// [onTap] 为空表示未开放（降低不透明度）。
class _EntryCard extends StatelessWidget {
  const _EntryCard({required this.label, required this.onTap, this.cardKey});

  final String label;
  final VoidCallback? onTap;
  final Key? cardKey;

  @override
  Widget build(BuildContext context) {
    if (onTap == null) {
      // 未开放：共通 UnitTile 锁定态（视觉 v2 §5.4）。
      return UnitTile(
        key: cardKey,
        subject: 'chemistry',
        title: label,
        status: UnitStatus.locked,
        onTap: null,
      );
    }
    return LxCard(
      key: cardKey,
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: 28),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: LxColors.text,
                ),
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: LxColors.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}

/// 内容区最大宽度（宽屏居中，不整屏拉伸）。
const double _contentMaxWidth = 840;

/// 拉取当前用户的掌握事件。失败时调用方按空列表处理。
typedef MasteryEventSource = Future<List<MasteryChanged>> Function();

class _ChemistryEntry extends StatefulWidget {
  const _ChemistryEntry({
    required this.userId,
    required this.onExit,
    this.storage,
    this.masteryEvents,
    this.sessionToken,
    this.renewToken,
    this.dataPlatformBaseUrl,
    this.httpClient,
    this.learnBundle,
    this.edition,
    this.volume,
  });

  final String? edition;
  final String? volume;
  final AssetBundle? learnBundle;
  final MasteryEventSource? masteryEvents;
  final String? Function()? sessionToken;
  final Future<String?> Function(String? failed)? renewToken;
  final String? dataPlatformBaseUrl;
  final http.Client? httpClient;

  final UserId userId;
  final VoidCallback onExit;
  final ProgressStorage? storage;

  @override
  State<_ChemistryEntry> createState() => _ChemistryEntryState();
}

class _ChemistryEntryState extends State<_ChemistryEntry> {
  @override
  void initState() {
    super.initState();
    LearningLocation.enterSubject('chemistry');
    _units.then((d) {
      if (mounted) setState(() => _unitsData = d);
    }, onError: (_) {});
  }

  /// 题目数据（加载完成后才有）；用来按「学完且练到 1★」数已完成的课。
  _UnitsData? _unitsData;

  /// 本册已完成课数：学完且练习至少 1★（与单元页「已完成 N / M 课」同口径，C-IN-324）。
  /// 题目数据未到位时只数学完的课。
  bool _lessonDone(ChemistryLesson l) {
    final learnLesson = _learnLib[l.id];
    final learned = learnLesson == null || _learn.isLearned(l.id);
    final data = _unitsData;
    if (data == null) return learnLesson != null && _learn.isLearned(l.id);
    final qs = data.questions[l.unit];
    if (qs == null) return false;
    final practiced =
        lessonStars(l, qs.sets.values.expand((x) => x), _scoring) >= 1;
    return learned && practiced;
  }

  // 复习间隔由后台配置下发（lib/config.dart）；未配置时 3★ 不启用。
  // 进度按 UserId 键读写（C1-10-b）：每次作答后保存，进入时先读取，读完前不显示练习入口。
  late final ChemistryProgressRepository _repo = ChemistryProgressRepository(
    storage: widget.storage ?? ProgressStorageHolder.current,
    userId: widget.userId,
  );
  // 无令牌或未配置地址时为 null：不发任何请求（§9.1、§9.5）。
  late final ChemistryPlatformSync? _sync = _createSync();

  ChemistryPlatformSync? _createSync() {
    final token = widget.sessionToken;
    if (token == null) return null;
    final base = parseDataPlatformBaseUrl(
      widget.dataPlatformBaseUrl ?? dataPlatformBaseUrlFromEnv,
    );
    if (base == null) return null;
    return ChemistryPlatformSync(
      userId: widget.userId,
      baseUrl: base,
      sessionToken: token,
      renewToken: widget.renewToken,
      client: widget.httpClient,
    );
  }

  // 进度取回（S-53-a）：无令牌或未配置地址时不发请求。
  late final ChemistryProgressPull? _pull = _createPull();

  ChemistryProgressPull? _createPull() {
    final token = widget.sessionToken;
    if (token == null) return null;
    final base = parseDataPlatformBaseUrl(
      widget.dataPlatformBaseUrl ?? dataPlatformBaseUrlFromEnv,
    );
    if (base == null) return null;
    return ChemistryProgressPull(
      sessionToken: token,
      renewToken: widget.renewToken,
      baseUrl: base,
      client: widget.httpClient,
    );
  }

  /// 启动取回没成功时为 false：本次运行不上传得分快照。
  bool _uploadOk = true;

  late final ChemistryScoring _scoring = ChemistryScoring(
    userId: widget.userId,
    reviewInterval: chemistryReviewInterval,
    onChanged: () async {
      // 本地存储为准：先落本地，再尝试上传。
      await _repo.save(_scoring);
      if (_uploadOk) await _sync?.onProgressChanged(_scoring);
    },
  );
  // 先学后练（C-IN-12）：学习进度与学习数据；数据缺失时该课不出现「学」，练习照常。
  late final LearnProgress _learn = LearnProgress(
    storage: widget.storage ?? ProgressStorageHolder.current,
    userId: widget.userId,
  );
  LearnLibrary _learnLib = const {};
  ExplainLibrary _explainLib = const {};
  // 实验配方（H-9）：从数据文件后台加载。
  List<Recipe> _recipes = const [];
  // 碎片拼词（C-IN-83）：后台加载，读取失败时不显示入口。
  List<FragmentLevel> _fragments = const [];
  // 备用关（twinOnly）：不进课里入口，只在答错回到学习后换关时用（C-IN-284）。
  List<FragmentLevel> _fragmentTwins = const [];
  List<PourLevel> _pourTwins = const [];
  List<TripleLevel> _tripleTwins = const [];
  // 倒水分类、三合一消除（C-IN-82）：后台加载，读取失败时不显示入口。
  List<PourLevel> _pours = const [];
  List<TripleLevel> _triples = const [];
  List<BasketQuestion> _baskets = const [];
  // 本次进入后玩过的玩法关 id：答错回到学习后换同考点另一关时，优先换没玩过的（C-IN-284）。
  final Set<String> _gamesSeen = {};
  // 「闯」进度（C-IN-15）：实验配方通关与待回收错步。
  late final ChallengeProgress _challenge = ChallengeProgress(
    storage: widget.storage ?? ProgressStorageHolder.current,
    userId: widget.userId,
  );
  // 版本与册（hub 选册后传入）：先读 editions.json 装入上下文，再读目录、进度与题目。
  // 读不到 editions.json（测试用的假资源包）时沿用已装入的册。
  late final Future<void> _editionReady =
      loadChemistryEditions(widget.learnBundle ?? chemistryBundle)
          .then((e) {
            e.install(widget.edition, widget.volume);
          })
          .catchError((_) {});

  late final Future<bool> _progressLoaded = _editionReady
      .then((_) => loadLegacyKpSplit(widget.learnBundle ?? chemistryBundle))
      .then((_) => _repo.load(_scoring))
      .then((r) async {
        // 目录装入后才知道有几个单元（学习数据按单元数读）。
        try {
          await _catalog;
        } catch (_) {}
        // 先取回合并，再上传，避免空本地覆盖服务端（S-53-a）。
        final pulled = await _pull?.pullAndMerge(_scoring.toJson());
        if (pulled != null) {
          try {
            _scoring.restore(pulled);
            await _repo.save(_scoring);
          } on FormatException {
            // 合并结果不合法：保留本地进度。
          }
        }
        // 取回失败（断网、401…）不上传：上传是按单元整份替换，会盖掉服务端另一台设备的进度。
        final pl = _pull;
        _uploadOk = pl == null || pl.lastPullOk;
        if (_uploadOk) _sync?.enqueueFullProgress(_scoring);
        await _learn.load();
        // 学完的课：并入别的设备上学完的；取回成功后才开始上传（取回失败不传，免得盖掉服务端的）。
        final pull = _pull;
        if (pull != null) {
          await _learn.mergeLearned(pull.remoteLearned);
          if (pull.lastPullOk) {
            _learn.onLearnedChanged = (l) => _sync?.enqueueLearned(l);
            _sync?.enqueueLearned(_learn.learnedLessons);
          }
        }
        await _challenge.load();
        // 「闯」进度同理：并入别的设备的，取回成功后才上传。
        if (pull != null) {
          final rd = pull.remoteDare;
          if (rd != null) await _challenge.mergeRemote(rd);
          if (pull.lastPullOk) {
            _challenge.onChanged = (snap) => _sync?.enqueueDare(snap);
            _sync?.enqueueDare(_challenge.snapshot());
          }
        }
        // 学习数据后台加载，到位后刷新；不挡住练习入口。
        loadGuides(widget.learnBundle ?? chemistryBundle).then((_) {
          if (mounted) setState(() {});
        });
        loadRecipes(widget.learnBundle ?? chemistryBundle).then((rs) {
          _recipes = rs;
          if (mounted) setState(() {});
        });
        loadFragmentLevels(widget.learnBundle ?? chemistryBundle)
            .then((fs) {
              _fragments = [
                for (final f in fs)
                  if (!f.twinOnly) f,
              ];
              _fragmentTwins = [
                for (final f in fs)
                  if (f.twinOnly) f,
              ];
              if (mounted) setState(() {});
            })
            .catchError((_) {});
        loadPourLevels(widget.learnBundle ?? chemistryBundle)
            .then((ps) {
              _pours = [
                for (final p in ps)
                  if (!p.twinOnly) p,
              ];
              _pourTwins = [
                for (final p in ps)
                  if (p.twinOnly) p,
              ];
              if (mounted) setState(() {});
            })
            .catchError((_) {});
        loadTripleLevels(widget.learnBundle ?? chemistryBundle)
            .then((ts) {
              _triples = [
                for (final t in ts)
                  if (!t.twinOnly) t,
              ];
              _tripleTwins = [
                for (final t in ts)
                  if (t.twinOnly) t,
              ];
              if (mounted) setState(() {});
            })
            .catchError((_) {});
        loadBasketQuestions(widget.learnBundle ?? chemistryBundle)
            .then((bs) {
              _baskets = bs;
              if (mounted) setState(() {});
            })
            .catchError((_) {});
        loadExplainLibrary(
          widget.learnBundle ?? chemistryBundle,
          chemistryCatalog.shortId,
        ).then((lib) {
          _explainLib = lib;
          if (mounted) setState(() {});
        });
        loadLearnLibrary(widget.learnBundle ?? chemistryBundle).then((lib) {
          _learnLib = lib;
          if (mounted) setState(() {});
        });
        return r;
      });

  // 单元清单与各单元题目从数据文件加载（0024，C2-00）。
  // 课表等目录数据先装入，再加载依赖它的内容（C-IN-19）。
  late final Future<ChemistryCatalog> _catalog = _editionReady.then(
    (_) => loadChemistryCatalog(chemistryBundle),
  );
  late final Future<_UnitsData> _units = _catalog.then(
    (_) => _loadUnits(chemistryBundle),
  );
  late final Future<Map<int, _PlayEntries>> _play = _catalog.then(
    (_) => _loadPlay(chemistryBundle),
  );

  /// 按课补题（C-IN-6 数据）：读取失败时为空，只少这些入口。
  late final Future<Map<String, List<Question>>> _lessonQs =
      loadLessonQuestions(chemistryBundle)
          .catchError((_) => const <String, List<Question>>{});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: LxColors.background,
      appBar: AppBar(
        title: const Text(
          '乐乐学·化学',
          style: TextStyle(fontWeight: FontWeight.w800, color: LxColors.text),
        ),
        backgroundColor: LxColors.background,
        surfaceTintColor: LxColors.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: LxIconButton(
          icon: Icons.arrow_back_rounded,
          tooltip: '返回',
          onPressed: widget.onExit,
        ),
      ),
      body: FutureBuilder<bool>(
        future: _progressLoaded,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Padding(
              padding: EdgeInsets.all(16),
              child: LxSkeleton(height: 160, delay: Duration.zero),
            );
          }
          return _buildBody(context);
        },
      ),
    );
  }

  // 课内玩法页顶部「学练闯」胶囊的登记（共用 LessonPhaseTabs）。
  LessonPhaseNav? _phaseNav;
  String? _navLesson;
  final Map<String, LessonLampState> _navStates = {};
  final Map<String, bool> _navDareOpen = {};
  final Map<String, Map<LessonLampSlot, VoidCallback?>> _navOpen = {};

  LessonLampState _navStatesNow() =>
      _navStates[_navLesson] ??
      judgeLessonLamps(
        const LessonLampFacts(learned: false, practiced: false, dared: false),
      );

  void _navOpenSlot(LessonLampSlot slot) {
    if (!mounted) return;
    _navOpen[_navLesson]?[slot]?.call();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_phaseNav == null) {
      final route = ModalRoute.of(context);
      _phaseNav = LessonPhaseNav(
        states: _navStatesNow,
        open: _navOpenSlot,
        unlockAll: chemistryUnlockAll,
        route: route,
        enabled: () =>
            _navStates.containsKey(_navLesson) && !(route?.isCurrent ?? true),
        // 闯：集齐本单元知识卡才开放（与课页入口同一规则）。
        extraLock: (slot) =>
            slot == LessonLampSlot.dare && !(_navDareOpen[_navLesson] ?? true)
            ? '先学完本单元知识卡，闯关就开了'
            : null,
      );
      LessonPhaseNav.install(_phaseNav!);
    }
  }

  @override
  void dispose() {
    _rev.dispose();
    if (_phaseNav != null) LessonPhaseNav.remove(_phaseNav!);
    super.dispose();
  }

  /// 打开页面，返回后刷新（作答可能开放了新的单元或星级）。
  Future<void> _open(Widget Function() page) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => page()));
    if (mounted) {
      setState(() {});
      _rev.value++; // 单元页、课页是单独的路由，返回后跟着刷新星级和灯
    }
  }

  /// 单元页、课页随进度刷新的信号（作答返回后加 1）。
  final ValueNotifier<int> _rev = ValueNotifier<int>(0);

  /// 单元页、课页共用的外壳：顶栏返回 + 标题，内容随 [_rev] 刷新。
  Widget _screen(String title, Widget Function(BuildContext) body, {Key? key}) {
    return Scaffold(
      key: key,
      backgroundColor: LxColors.background,
      appBar: AppBar(
        title: Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            color: LxColors.text,
            fontSize: 18,
          ),
        ),
        backgroundColor: LxColors.background,
        surfaceTintColor: LxColors.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: LxIconButton(
          icon: Icons.arrow_back_rounded,
          tooltip: '返回',
          onPressed: () => Navigator.of(context).maybePop(),
        ),
      ),
      body: ValueListenableBuilder<int>(
        valueListenable: _rev,
        builder: (ctx, _, _) => LxTheme.ultraScaled(ctx, body(ctx)),
      ),
    );
  }

  /// 练习答错后「回到学习」：打开该课学习关，落在讲这道题的那一屏（C-IN-284，按题干、
  /// 解释、正确选项与讲解屏的相似度找）；找不到时落在第一个小检查所指的屏（无小检查则第 1 屏）。
  Future<void> _backToLearn(LearnLesson lesson, String title, [Question? q]) =>
      _backToLearnText(
        lesson,
        title,
        q == null
            ? null
            : '${q.prompt}${q.explanation}${q.options[q.answerIndex]}',
      );

  /// 四种玩法页（倒水分类含读数不变与收集气体、分类篮、碎片拼词、三合一）按关列成统一引用，
  /// 答错回到学习后按同考点、同星级换另一关用（C-IN-284）。
  List<_GameRef> get _gameRefs => [
    for (final f in [..._fragments, ..._fragmentTwins])
      _GameRef(
        f.id,
        f.knowledgePointId,
        f.level,
        f.title,
        (back, r) => FragmentWordsPage(
          scoring: _scoring,
          level: r == null ? f : shuffledFragments(f, r),
          onBackToLearn: back,
        ),
      ),
    for (final p in [..._pours, ..._pourTwins])
      _GameRef(p.id, p.knowledgePointId, p.level, p.title, (back, r) {
        final lv = r == null ? p : shuffledPour(p, r);
        return p.mode == 'balance'
            ? BalanceLevelPage(scoring: _scoring, level: lv)
            : p.mode == 'invariant'
            ? InvariantLevelPage(
                scoring: _scoring,
                level: lv,
                onBackToLearn: back,
              )
            : p.mode == 'collect'
            ? CollectLevelPage(
                scoring: _scoring,
                level: lv,
                onBackToLearn: back,
              )
            : PourSortPage(scoring: _scoring, level: lv, onBackToLearn: back);
      }),
    for (final t in [..._triples, ..._tripleTwins])
      _GameRef(
        t.id,
        t.knowledgePointId,
        t.level,
        t.title,
        (back, r) => TripleMatchPage(
          scoring: _scoring,
          level: r == null ? t : shuffledTriple(t, r),
          onBackToLearn: back,
        ),
      ),
    for (final b in _baskets)
      _GameRef(
        b.id,
        b.knowledgePointId,
        b.level,
        '${b.title}${b.items.map((i) => i.label).join()}',
        (back, r) => BasketPage(
          scoring: _scoring,
          question: r == null ? b : shuffledBasket(b, r),
          onBackToLearn: back,
        ),
      ),
  ];

  /// 同考点、同星级的另一关：优先没玩过的；没有第二关返回 null（留在原关继续）。
  _GameRef? _twinGame(String curId, String kp, int level) {
    final same = [
      for (final g in _gameRefs)
        if (g.kp == kp && g.level == level && g.id != curId) g,
    ];
    if (same.isEmpty) return null;
    return same.firstWhere(
      (g) => !_gamesSeen.contains(g.id),
      orElse: () => same.first,
    );
  }

  /// 玩法页「回到学习」：先落在讲这一关的那一屏；学完回来换同考点另一关，没有就留在原关。
  VoidCallback? _gameBackFor(
    LearnLesson? lesson,
    String title,
    String id,
    String kp,
    int level,
    String text,
  ) {
    if (lesson == null) return null;
    return () async {
      await _backToLearnText(lesson, title, text);
      if (!mounted) return;
      _gamesSeen.add(id);
      // 有同考点另一关就换它；没有就重玩同一关，题目和选项顺序打乱（协调者 12/30 定）。
      final next =
          _twinGame(id, kp, level) ??
          _gameRefs.where((g) => g.id == id).firstOrNull;
      if (next == null) return;
      _gamesSeen.add(next.id);
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => next.page(
            _gameBackFor(
              lesson,
              title,
              next.id,
              next.kp,
              next.level,
              next.text,
            ),
            math.Random(),
          ),
        ),
      );
    };
  }

  /// 玩法页连续答错 2 次后「回到学习」（C-IN-284）：[text] 是该玩法的题名与要点文字，
  /// 按相似度落在讲它的那一屏；找不到时落在第一个小检查所指的屏。
  Future<void> _backToLearnText(
    LearnLesson lesson,
    String title,
    String? text,
  ) {
    var at = 0;
    for (final s in lesson.screens) {
      if (s.check != null) {
        at = s.check!.replayScreen;
        break;
      }
    }
    if (text != null) {
      final hit = lesson.screenFor(text);
      if (hit != null) at = hit;
    }
    return Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => LearnPage(
          lesson: lesson,
          title: title,
          progress: _learn,
          startAt: at,
          explain: _explainLib[lesson.shortId],
        ),
      ),
    );
  }

  /// 按 kind 派发课内专用玩法入口（H-4）；未知 kind 返回 null。
  Widget? _entryButton(
    LessonEntryDef def, {
    VoidCallback? Function(String id, String kp, int level, String text)?
    gameBack,
  }) {
    switch (def.kind) {
      case 'drop':
        return _dropButton(
          stepLabel(1, def.label),
          def.introTitle,
          const ChangeAnimation(),
          loadU1Drop,
          null,
        );
      case 'drop2':
        return _dropButton(
          stepLabel(2, def.label),
          def.introTitle,
          const PropertyAnimation(),
          loadU1DropLevel2,
          def.title,
        );
      case 'phenomenon':
        // C-R3 现象播放：def.page 为预测题 id，题面与场景全在 JSON。
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: _EntryCard(
            label: stepLabel(1, def.label),
            onTap: () async {
              final sets = [
                await loadUnit1Experiments(chemistryBundle),
                await loadUnit2Experiments(chemistryBundle),
                await loadUnit3Experiments(chemistryBundle),
                await loadUnit4Experiments(chemistryBundle),
                await loadUnit5Experiments(chemistryBundle),
                await loadUnit6Experiments(chemistryBundle),
                await loadUnit7Experiments(chemistryBundle),
              ];
              final scenes = await loadPhenomenonScenes(chemistryBundle);
              final e = sets
                  .expand((x) => x.predictions)
                  .where((x) => x.id == def.page)
                  .firstOrNull;
              final scene = e == null ? null : scenes[e.phenomenonKey];
              if (!mounted || e == null || scene == null) return;
              await _open(() => PhenomenonPage(experiment: e, scene: scene));
            },
          ),
        );
      case 'labbench':
        // C-R2 实验台：def.page 为题目 id，题面全在 chemistry_lab_bench.json。
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: _EntryCard(
            label: stepLabel(1, def.label),
            onTap: () async {
              final qs = await loadLabBenchQuestions(chemistryBundle);
              final q = qs.where((x) => x.id == def.page).firstOrNull;
              if (!mounted || q == null) return;
              await _open(() => LabBenchPage(scoring: _scoring, question: q));
            },
          ),
        );
      case 'basket':
      case 'basket2':
        // C-R1 分类篮：def.page 为题目 id，题面全在 chemistry_basket.json。
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: _EntryCard(
            label: stepLabel(1, def.label),
            onTap: () async {
              VoidCallback? basketBack(BasketQuestion q) => gameBack?.call(
                q.id,
                q.knowledgePointId,
                q.level,
                '${q.title}${q.items.map((i) => i.label).join()}',
              );
              final qs = await loadBasketQuestions(chemistryBundle);
              final q = qs.where((x) => x.id == def.page).firstOrNull;
              if (!mounted || q == null) return;
              if (def.introTitle.isNotEmpty) {
                // 仪器归位：先看仪器用途动画，再动手把仪器按用途放好（取代原仪器配对）。
                await _open(
                  () => IntroGate(
                    title: def.introTitle,
                    intro: const InstrumentUseAnimation(),
                    next: BasketPage(
                      scoring: _scoring,
                      question: q,
                      onBackToLearn: basketBack(q),
                    ),
                  ),
                );
                return;
              }
              await _open(
                () => BasketPage(
                  scoring: _scoring,
                  question: q,
                  onBackToLearn: basketBack(q),
                ),
              );
            },
          ),
        );
      case 'waterfilter':
        // 实践活动3 自制净水器试验：自由选层、排顺序、倒浑水看结果，数据在 chemistry_water_filter.json。
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: _EntryCard(
            label: experimentLabel(def.label),
            onTap: () async {
              final spec = await loadWaterFilter(chemistryBundle);
              if (!mounted) return;
              await _open(() => WaterFilterPage(scoring: _scoring, spec: spec));
            },
          ),
        );
      case 'airstation':
        // 第二单元实践活动1 微型空气质量检测站：选传感器、接线、换地点试测，数据在 chemistry_air_station.json。
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: _EntryCard(
            label: experimentLabel(def.label),
            onTap: () async {
              final spec = await loadAirStation(chemistryBundle);
              if (!mounted) return;
              await _open(() => AirStationPage(scoring: _scoring, spec: spec));
            },
          ),
        );
      case 'atommodel':
        // 第三单元实践活动2 原子模型：选模型、用实验现象检验，数据在 chemistry_atom_model.json。
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: _EntryCard(
            label: experimentLabel(def.label),
            onTap: () async {
              final spec = await loadAtomModel(chemistryBundle);
              if (!mounted) return;
              await _open(() => AtomModelPage(scoring: _scoring, spec: spec));
            },
          ),
        );
      case 'sim':
        // 实践活动 5、6：可调参数的小模拟，def.page 为 sim-lowcarbon / sim-fuel。
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: _EntryCard(
            label: experimentLabel(def.label),
            onTap: () async {
              await _open(
                () => def.page == 'sim-fuel'
                    ? HomeFuelPage(scoring: _scoring)
                    : LowCarbonPage(scoring: _scoring),
              );
            },
          ),
        );
      case 'oxygenmaker':
        // 实践活动4 简易供氧器试验：自选做法、试运行看气泡和漏气，数据在 chemistry_oxygen_maker.json。
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: _EntryCard(
            label: experimentLabel(def.label),
            onTap: () async {
              final spec = await loadOxygenMaker(chemistryBundle);
              if (!mounted) return;
              await _open(() => OxygenMakerPage(scoring: _scoring, spec: spec));
            },
          ),
        );
      case 'valence':
        // 化合价积木：由化合价搭化学式，题面全在 chemistry_valence_build.json。
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: _EntryCard(
            label: experimentLabel(def.label),
            onTap: () async {
              final lv = await loadValenceLevel(chemistryBundle);
              if (!mounted) return;
              await _open(() => ValenceBuildPage(scoring: _scoring, level: lv));
            },
          ),
        );
      case 'match':
        return _button(
          stepLabel(1, def.label),
          () => IntroGate(
            title: def.introTitle,
            intro: const InstrumentUseAnimation(),
            next: U1MatchLoader(scoring: _scoring),
          ),
        );
      case 'safety':
        return _button(experimentLabel(def.label), () => const U1SafetyPage());
      case 'experiment':
        final page = <String, Widget Function()>{
          'e1': () => E1Page(scoring: _scoring),
          'e2': () => E2Page(scoring: _scoring),
          'e3': () => E3Page(scoring: _scoring),
          'e4': () => E4Page(scoring: _scoring),
        }[def.page];
        return page == null ? null : _button(experimentLabel(def.label), page);
    }
    return null;
  }

  Widget _dropButton(
    String label,
    String introTitle,
    Widget intro,
    Future<dynamic> Function(AssetBundle) load,
    String? pageTitle,
  ) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: _EntryCard(
      label: label,
      onTap: () async {
        final q = await load(chemistryBundle);
        if (!mounted) return;
        await _open(
          () => IntroGate(
            title: introTitle,
            intro: intro,
            next: pageTitle == null
                ? U1DropSelectPage(scoring: _scoring, questions: q)
                : U1DropSelectPage(
                    scoring: _scoring,
                    questions: q,
                    title: pageTitle,
                  ),
          ),
        );
      },
    ),
  );

  Widget _button(
    String label,
    Widget Function() page, {
    Key? key,
    int? level,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: _EntryCard(
      cardKey: key,
      label: displayName(label, level: level),
      onTap: () => _open(page),
    ),
  );

  /// 未开放的星级题组：按钮不可点，并说明先做什么。
  Widget _lockedButton(String label, int needLevel, {Key? key, int? level}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: _EntryCard(
          cardKey: key,
          label: '${displayName(label, level: level)}（先让本组知识点达到 $needLevel★）',
          onTap: null,
        ),
      );

  Widget _buildBody(BuildContext context) {
    // 版心分档：<1000 沿用 840；1000–1599 为 1200，≥1600 为 1580 且文字 ×1.15（LxTheme）。
    final w = LxTheme.contentWidthFor(
      MediaQuery.sizeOf(context).width,
      narrow: _contentMaxWidth,
    );
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: w),
        child: LxTheme.ultraScaled(context, _buildList(context)),
      ),
    );
  }

  /// 各单元标题的定位键：单元条点一下滚到该单元（后面的单元要滚两屏以上才看得到）。
  final Map<int, GlobalKey> _unitKeys = {};
  GlobalKey _unitKey(int n) => _unitKeys.putIfAbsent(n, GlobalKey.new);
  bool _jumpedToCurrent = false;

  /// 当前要学的单元：第一节还没学完的课所在的单元，没有就是第 1 单元。
  int _currentUnit() {
    for (final l in chemistryLessons) {
      if (_learnLib[l.id] == null || _learn.isLearned(l.id)) continue;
      final m = RegExp(r'^u0?(\d+)\.').firstMatch(l.id);
      if (m != null) return int.parse(m.group(1)!);
    }
    return 1;
  }

  void _jumpToUnit(int n, {bool animate = true}) {
    final ctx = _unitKeys[n]?.currentContext;
    if (ctx == null) return;
    Scrollable.ensureVisible(
      ctx,
      alignment: 0.02,
      duration: animate ? const Duration(milliseconds: 300) : Duration.zero,
      curve: Curves.easeOut,
    );
  }

  /// 化学横幅上的深色字（浅薄荷底 + 白色底衬上 ≥ 4.5:1，约 11:1）。
  static const Color _bannerInk = Color(0xFF0F3D2E);

  int get _learnedCount => chemistryLessons.where(_lessonDone).length;

  /// 当前要学的一课（第一节有学习数据且没学完的）与上一节学完的课。
  (ChemistryLesson?, ChemistryLesson?) _nextAndLast() {
    ChemistryLesson? next;
    ChemistryLesson? last;
    for (final l in chemistryLessons) {
      if (_learnLib[l.id] == null) continue;
      if (_learn.isLearned(l.id)) {
        last = l;
      } else {
        next ??= l;
      }
    }
    return (next, last);
  }

  /// 场景横幅（SceneBanner）：化学横幅图 + 陈老师；没有图退回主题色渐变 + 乐乐。
  /// 只写课名、已学课数、进度条与「继续学习/开始学习」，不给孩子看题量。
  Widget _banner() {
    final (next, _) = _nextAndLast();
    final total = chemistryLessons.length;
    final done = _learnedCount;
    final wide = MediaQuery.sizeOf(context).width >= 700;
    final bg = SceneAssets.banner(
      'chemistry',
      alignment: wide ? Alignment.centerRight : Alignment.centerLeft,
    );
    final ink = bg == null ? Colors.white : _bannerInk;
    final title = next?.title ?? (_learnLib.isEmpty ? '乐乐学 · 化学' : '本册的课都学完了');
    return SceneBanner(
      key: const Key('chem-banner'),
      minHeight: 220,
      colors: LxColors.gradientOf('chemistry'),
      title: title,
      subtitle: '${ChemistryEdition.current.label} · 已完成 $done / $total 课',
      background: bg,
      textBackdrop: bg == null ? null : const Color(0xCCFFFFFF),
      titleColor: ink,
      subtitleColor: ink,
      character:
          SceneAssets.character('ch_chen_beaker') ??
          const Mascot(MascotPose.cheer, size: 200),
      characterSize: 176,
      child: ConstrainedBox(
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
                        : const Color(0x330F3D2E),
                  ),
                  FractionallySizedBox(
                    widthFactor: total == 0
                        ? 0
                        : (done / total).clamp(0.0, 1.0),
                    child: Container(height: 10, color: ink),
                  ),
                ],
              ),
            ),
            if (next != null) ...[
              const SizedBox(height: 14),
              Align(
                alignment: Alignment.centerLeft,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 360),
                  child: LxButton.secondary(
                    key: const Key('chem-continue'),
                    label: done > 0 ? '继续学习' : '开始学习',
                    onPressed: () => _open(
                      () => LearnPage(
                        lesson: _learnLib[next.id]!,
                        explain: _explainLib[next.id],
                        title: next.title,
                        progress: _learn,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// 右侧进度卡：进度环（已学 N / 28 课）+ 当前单元各课（对勾＝已学）。
  Widget _progressCard() {
    final total = chemistryLessons.length;
    final done = _learnedCount;
    final cur = _currentUnit();
    final lessons = lessonsOfUnit(cur);
    final color = LxColors.subjectColor('chemistry');
    return LxCard(
      key: const Key('chem-progress-card'),
      large: true,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              ProgressRing(
                done: done,
                total: total,
                size: 88,
                color: color,
                trackColor: LxColors.subjectTint('chemistry'),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  '已完成 $done / $total 课',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: LxColors.text,
                  ),
                ),
              ),
            ],
          ),
          if (lessons.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              '第 $cur 单元 · ${lessons.length} 课',
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: LxColors.text,
              ),
            ),
            const SizedBox(height: 6),
            for (final l in lessons)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Icon(
                      _lessonDone(l)
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_unchecked_rounded,
                      size: 20,
                      color: _lessonDone(l) ? color : LxColors.textSecondary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l.title,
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
        ],
      ),
    );
  }

  /// 三个入口：学习进度、知识卡册、复习与提高，一行小胶囊（高 44，手机横排一行）。
  Widget _entryPills(BuildContext context) {
    Future<void> openProgress() async {
      var events = const <MasteryChanged>[];
      try {
        events = await widget.masteryEvents?.call() ?? events;
      } catch (_) {
        // 平台出口不可用时退回本地计分，不影响进度页。
      }
      if (!context.mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ProgressPage(
            scoring: _scoring,
            masteryEvents: events,
            persistent:
                widget.storage != null || ProgressStorageHolder.isPersistent,
          ),
        ),
      );
    }

    Future<void> openReview() async {
      // 本册没有「复习与提高」数据时不崩，给出提示。
      final messenger = ScaffoldMessenger.of(context);
      List<UnitReview> reviews;
      List<AppendixInstrument> instruments;
      try {
        reviews = parseUnitReviews(
          await chemistryBundle.loadString(unitReviewsAssetPath),
        );
        instruments = parseAppendixInstruments(
          await chemistryBundle.loadString(appendixInstrumentsAssetPath),
        );
      } catch (_) {
        if (!mounted) return;
        messenger.showSnackBar(const SnackBar(content: Text('这一册的复习与提高还没准备好')));
        return;
      }
      if (!mounted) return;
      await _open(
        () => ReviewAppendixPage(reviews: reviews, instruments: instruments),
      );
    }

    void openAlbum() => _open(
      () => KnowledgeAlbumPage(
        lessons: _learnLib.values.toList(),
        progress: _learn,
        titleOf: (id) => chemistryLessons
            .firstWhere(
              (l) => l.id == id,
              orElse: () => ChemistryLesson(id, id, LessonKind.lesson),
            )
            .title,
      ),
    );
    Widget pill(String label, IconData icon, VoidCallback onTap, {Key? key}) =>
        Expanded(
          child: Material(
            key: key,
            color: Colors.white,
            shape: const StadiumBorder(
              side: BorderSide(color: LxColors.outline, width: 1.5),
            ),
            child: InkWell(
              customBorder: const StadiumBorder(),
              onTap: onTap,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 44),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      icon,
                      size: 18,
                      color: LxColors.subjectColor('chemistry'),
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: LxColors.text,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
    final pills = <Widget>[
      pill('学习进度', Icons.insights_rounded, openProgress),
      if (_learnLib.isNotEmpty)
        pill(
          '知识卡册',
          Icons.collections_bookmark_rounded,
          openAlbum,
          key: const Key('chem-album'),
        ),
      pill(
        '复习与提高',
        Icons.replay_rounded,
        openReview,
        key: const Key('chem-review'),
      ),
    ];
    return Row(
      children: [
        for (var i = 0; i < pills.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          pills[i],
        ],
      ],
    );
  }

  Widget _buildList(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _banner(),
        const SizedBox(height: 12),
        // 三个入口收成一行小胶囊（图标 + 文字），课列表上移。
        _entryPills(context),
        const SizedBox(height: 12),
        // 宽屏：左单元/课列表，右进度环 + 三个入口；窄屏单列，三个入口并排放在列表上方。
        LayoutBuilder(
          builder: (context, c) {
            final wide = c.maxWidth >= 1000;
            return TwoColumnLayout(
              gap: 20,
              main: _unitsColumn(context),
              // 宽屏右栏只放进度环卡；窄屏单列，不再重复。
              side: wide ? _progressCard() : const SizedBox.shrink(),
            );
          },
        ),
      ],
    );
  }

  Widget _unitsColumn(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 按单元分组，按教材顺序开放（全面自评 2026-12-13，见 content/unit_gate.dart）。
        FutureBuilder<_UnitsData>(
          future: _units,
          builder: (context, snap) {
            final data = snap.data;
            if (data == null) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Center(
                  child: snap.hasError
                      ? const LxEmptyState(
                          message: '题目加载失败，请稍后重试',
                          illustration: Mascot(MascotPose.think),
                        )
                      : const LxSkeleton(height: 120, delay: Duration.zero),
                ),
              );
            }
            final gate = ChemistryUnitGate(data.questions, _scoring);
            if (!_jumpedToCurrent) {
              _jumpedToCurrent = true;
              // 进科目页时直接停在当前要学的单元（第 1 单元不用动）。
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (!mounted) return;
                // 首页「继续学」带来的单元优先；没有就停在当前要学的单元。
                final resume = ResumeRequest.take('chemistry');
                final cur = resume?.unitNo ?? _currentUnit();
                if (cur > 1) _jumpToUnit(cur, animate: false);
              });
            }
            final opened = data.manifest
                .where((u) => gate.unitUnlocked(u.unit))
                .length;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '已开放 $opened / ${data.manifest.length} 个单元；'
                  '本单元知识点全部达到 1★ 后开放下一单元',
                  key: const Key('chem-progress'),
                ),
                const SizedBox(height: 8),
                const SizedBox(height: 4),
                for (final unit in data.manifest)
                  ..._unitSection(context, unit, data, gate),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    _examButton(
                      const Key('chem-midterm-exam'),
                      '期中考试',
                      const ExamScope.midterm(),
                      '期中考试',
                    ),
                    _examButton(
                      const Key('chem-final-exam'),
                      '期末考试',
                      const ExamScope.final_(),
                      '期末考试',
                    ),
                  ],
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 24),
        // 3★ 间隔复习：只有到期且间隔已配置时才出现（config.dart 未配置时为空）。
        // 题池取自第一单元数据文件（0024），与旧的 Dart 常量题池等价。
        FutureBuilder<_UnitsData>(
          future: _units,
          builder: (context, snap) {
            final data = snap.data;
            if (data == null) return const SizedBox.shrink();
            final pool = data.reviewPool();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final question in dueReviewQuestions(
                  scoring: _scoring,
                  pool: pool,
                  now: DateTime.now().toUtc(),
                ))
                  _button(
                    '复查（3★）',
                    () => ReviewPage(question: question, scoring: _scoring),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }

  // 考试：本课 2★ 达标才算够开考（没到不锁，只提示还差几课；LELEXUE_UNLOCK_ALL 恒开放）。
  Future<void> _openExam(ExamScope scope, String title) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final spec = await loadChemistryExamSpec();
      final unitIds = [for (final u in spec.unitsIn(scope)) u.unitId];
      final bank = await loadChemistryExamBank(unitIds);
      final data = await _units;
      if (!mounted) return;
      if (bank.isEmpty || unitIds.isEmpty) {
        messenger.showSnackBar(const SnackBar(content: Text('这场考试还在准备')));
        return;
      }
      var remaining = 0;
      for (final id in unitIds) {
        final n = int.parse(id.substring(1));
        final qs =
            data.questions[n]?.sets.values.expand((l) => l) ??
            const <Question>[];
        for (final l in lessonsOfUnit(n)) {
          if (!chemistryLessonReadyForExam(l, qs, _scoring)) remaining++;
        }
      }
      await openChemistryExam(
        context,
        userId: widget.userId,
        storage: widget.storage ?? ProgressStorageHolder.current,
        scope: scope,
        title: title,
        spec: spec,
        bank: bank,
        readiness: chemistryExamReadiness(
          remaining,
          unlockAll: chemistryUnlockAll,
        ),
        sync: createChemistryExamSync(
          storage: widget.storage ?? ProgressStorageHolder.current,
          userId: widget.userId,
          bookId: spec.bookId,
          sessionToken: widget.sessionToken,
          renewToken: widget.renewToken,
          baseUrl: widget.dataPlatformBaseUrl,
        ),
        onStudyLesson: (lessonId) {
          final lesson = _learnLib[lessonId];
          if (lesson == null || !mounted) return;
          _open(
            () => LearnPage(
              lesson: lesson,
              explain: _explainLib[lessonId],
              title:
                  lessonsOfUnit(int.parse(lessonId.substring(1, 3)))
                      .where((l) => l.id == lessonId)
                      .map((l) => l.title)
                      .firstOrNull ??
                  '',
              progress: _learn,
            ),
          );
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

  /// 某单元「已完成 N / M 课」（C-IN-103、C-IN-324）：学完且练到 1★ 算完成，闯是加分项。
  int _unitDoneCount(int n, _UnitsData data) {
    final questions = data.questions[n]!;
    return lessonsDoneCount([
      for (final l in lessonsOfUnit(n))
        LessonDoneFlags(
          hasLearn: _learnLib[l.id] != null,
          learned: _learn.isLearned(l.id),
          practiced:
              lessonStars(
                l,
                questions.sets.values.expand((x) => x),
                _scoring,
              ) >=
              1,
          hasChallenge: recipeIn(_recipes, l.id) != null,
          challenged: _challenge.isCleared(
            recipeIn(_recipes, l.id)?.lessonShortId ?? l.id,
          ),
        ),
    ]);
  }

  /// 科目页上的单元入口：共用 [LessonCard]（单元小图、单元名、已完成 N / M 课）；
  /// 未开放的单元压淡并写开放条件。点开进单元页（[UnitPageLayout]）。
  List<Widget> _unitSection(
    BuildContext context,
    UnitManifestEntry unit,
    _UnitsData data,
    ChemistryUnitGate gate,
  ) {
    final n = unit.unit;
    final unlocked = gate.unitUnlocked(n);
    final title = unit.title.startsWith('第')
        ? unit.title
        : '第 $n 单元 · ${unit.title}';
    final thumb = SceneAssets.unitThumb(
      'chemistry',
      n,
      fallback: ChemSvg(
        unit.thumbnailAssetPath,
        key: Key('chem-unit-$n-thumb'),
        size: 40,
      ),
    );
    if (!unlocked) {
      return [
        KeyedSubtree(
          key: _unitKey(n),
          child: LessonCard(
            key: Key('chem-unit-$n'),
            subject: 'chemistry',
            lead: LessonCard.thumb(thumb, key: Key('chem-unit-$n-thumb')),
            title: title,
            subtitle: '还没开放',
            locked: true,
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            '（第 ${n - 1} 单元知识点全部达到 1★ 后开放）',
            key: Key('chem-unit-$n-hint'),
            style: const TextStyle(color: LxColors.textSecondary),
          ),
        ),
      ];
    }
    final total = lessonsOfUnit(n).length;
    final done = _unitDoneCount(n, data);
    return [
      KeyedSubtree(
        key: _unitKey(n),
        child: KeyedSubtree(
          key: Key('chem-unit-$n'),
          child: LessonCard(
            subject: 'chemistry',
            lead: LessonCard.thumb(
              SceneAssets.unit(
                    'chemistry',
                    n,
                    alignment: const Alignment(0.7, 0),
                  ) ??
                  ChemSvg(unit.thumbnailAssetPath, size: 52),
              key: Key('chem-unit-$n-thumb'),
            ),
            title: title,
            subtitle: unitLessonsDoneText(done, total),
            onTap: () => _openUnit(unit, data, gate),
          ),
        ),
      ),
    ];
  }

  void _openUnit(
    UnitManifestEntry unit,
    _UnitsData data,
    ChemistryUnitGate gate,
  ) {
    final n = unit.unit;
    final title = unit.title.startsWith('第')
        ? unit.title
        : '第 $n 单元 · ${unit.title}';
    _open(
      () => _screen(
        title,
        (ctx) => _unitPage(ctx, unit, data, gate),
        key: Key('chem-unit-page-$n'),
      ),
    );
  }

  /// 单元页（共用 [UnitPageLayout]）：横幅（单元场景 + 已完成 N / M 课）→ 看故事 → 课卡。
  Widget _unitPage(
    BuildContext context,
    UnitManifestEntry unit,
    _UnitsData data,
    ChemistryUnitGate gate,
  ) {
    final n = unit.unit;
    final questions = data.questions[n]!;
    final unitLessons = lessonsOfUnit(n);
    final done = _unitDoneCount(n, data);
    final title = unit.title.startsWith('第')
        ? unit.title
        : '第 $n 单元 · ${unit.title}';
    // 电脑上头图高一些、取景偏下，试管和蜡烛完整露出；手机保持矮横幅。
    final wideScreen =
        MediaQuery.sizeOf(context).width >= kTemplateWideBreakpoint;
    final bg = SceneAssets.unit(
      'chemistry',
      n,
      alignment: wideScreen
          ? const Alignment(0.75, 0.7)
          : const Alignment(0.7, 0),
    );
    final ink = bg == null ? Colors.white : _bannerInk;
    final banner = SceneBanner(
      key: Key('chem-unit-$n-banner'),
      minHeight: wideScreen ? 320 : 150,
      colors: LxColors.gradientOf('chemistry'),
      title: title,
      subtitle: unitLessonsDoneText(done, unitLessons.length),
      background: bg,
      textBackdrop: bg == null ? null : const Color(0xCCFFFFFF),
      titleColor: ink,
      subtitleColor: ink,
      child: const SizedBox.shrink(),
    );

    // 单元故事片（C-IN-28）：没有片子不显示；点开才播放。
    final film = unit.storyFilm;
    final story = film == null
        ? null
        : StoryFilmCard(
            key: Key('chem-unit-$n-story'),
            film: film,
            // 没有封面时用本单元场景图，不显示灰块。
            fallbackCover: SceneAssets.unit('chemistry', n),
            onOpen: () => _open(() => UnitStoryPage(film: film)),
          );

    // 兜底：没有归入任何课的知识点与玩法，放进「其他练习」，保证不丢入口。
    final owned = unitLessons.expand((l) => l.points).toSet();
    final strayPoints = {
      for (final q in questions.sets.values.expand((l) => l))
        if (!owned.any((p) => q.knowledgePointId.endsWith('.$p')))
          chemistryCatalog.shortId(q.knowledgePointId),
    }.toList();
    final stray = ChemistryLesson(
      'u${n.toString().padLeft(2, '0')}.other',
      '其他练习',
      LessonKind.lesson,
      points: strayPoints,
    );
    // 单元动画（C-IN-3）：第 2–7 单元各一段，可跳过。
    final spec = chemistryCatalog.animations[n];

    return FutureBuilder<Map<int, _PlayEntries>>(
      future: _play,
      builder: (context, snap) => FutureBuilder<Map<String, List<Question>>>(
        future: _lessonQs,
        builder: (context, qsSnap) {
          final d = snap.data?[n];
          final lq = qsSnap.data ?? const <String, List<Question>>{};
          final strayPlay = d != null && _hasStrayPlay(n, d);
          Widget tile(ChemistryLesson lesson) {
            final parts = _lessonParts(
              context,
              unit,
              lesson,
              data,
              gate,
              d,
              lq,
            );
            if (parts.locked) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  KeyedSubtree(
                    key: Key('chem-lesson-${lesson.id}'),
                    child: LessonCard(
                      subject: 'chemistry',
                      lead: _lessonThumb(n, lesson),
                      title: lesson.title,
                      subtitle: '还没开放',
                      locked: true,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(left: 4, bottom: 8),
                    child: Text(
                      '（上一课达到 1★ 后开放）',
                      key: Key('chem-lesson-${lesson.id}-locked'),
                      style: const TextStyle(color: LxColors.textSecondary),
                    ),
                  ),
                ],
              );
            }
            final suffix = switch (lesson.kind) {
              LessonKind.lesson => '',
              LessonKind.activity => '（实验活动）',
              LessonKind.practice => '（实践活动）',
            };
            return KeyedSubtree(
              key: Key('chem-lesson-${lesson.id}'),
              child: LessonCard(
                subject: 'chemistry',
                lead: _lessonThumb(n, lesson),
                title: '${lesson.title}$suffix',
                trailing: lesson.points.isEmpty
                    ? null
                    : '${'★' * parts.stars}${'☆' * (3 - parts.stars)}',
                trailingKey: Key('chem-lesson-${lesson.id}-stars'),
                bottom: parts.lights,
                onTap: () => _openLesson(unit, lesson, data, gate),
              ),
            );
          }

          return UnitPageLayout(
            listKey: Key('lesson-list-$n'),
            banner: banner,
            story: story,
            tiles: [
              if (spec != null)
                LessonCard(
                  key: Key('chem-unit-$n-animation'),
                  subject: 'chemistry',
                  lead: LessonCard.iconBlock(
                    'chemistry',
                    Icons.play_circle_rounded,
                  ),
                  title: '看动画 · ${spec.title}',
                  onTap: () => _open(() => UnitAnimationPage(spec: spec)),
                ),
              for (final lesson in unitLessons) tile(lesson),
              if (strayPoints.isNotEmpty || strayPlay) tile(stray),
              _examButton(
                Key('chem-unit-$n-exam'),
                '单元测试',
                ExamScope.unit('u${n.toString().padLeft(2, '0')}'),
                '第 $n 单元 单元测试',
              ),
            ],
          );
        },
      ),
    );
  }

  /// 本课场景图（没有本课图退回单元图），没有就 null。
  Widget? _sceneOf(ChemistryLesson lesson) {
    final own = chemLessonPicture(context, lesson.id);
    if (own != null) return own;
    final m = RegExp(r'^u0?(\d+)\.').firstMatch(lesson.id);
    if (m == null) return null;
    return SceneAssets.unit(
      'chemistry',
      int.parse(m.group(1)!),
      alignment: const Alignment(0.7, 0),
    );
  }

  /// 课卡左图：本课情景图，没有就用本单元场景图；电脑上放大。都没有才用图标块。
  Widget _lessonThumb(int n, ChemistryLesson lesson) {
    final wide = MediaQuery.sizeOf(context).width >= kTemplateWideBreakpoint;
    final img =
        chemLessonPicture(
          context,
          lesson.id,
          alignment: const Alignment(0.6, 1),
        ) ??
        SceneAssets.unit('chemistry', n, alignment: const Alignment(0.75, 0.7));
    if (img == null) {
      return LessonCard.iconBlock('chemistry', Icons.science_rounded);
    }
    return wide
        ? LessonCard.thumb(img, width: 300, height: 180)
        : LessonCard.thumb(img);
  }

  void _openLesson(
    UnitManifestEntry unit,
    ChemistryLesson lesson,
    _UnitsData data,
    ChemistryUnitGate gate,
  ) {
    _open(
      () => _screen(
        lesson.title,
        (ctx) => _lessonPage(ctx, unit, lesson, data, gate),
        key: Key('chem-lesson-page-${lesson.id}'),
      ),
    );
  }

  /// 课页（共用 [LessonStepsLayout]）：第一屏是本课现象画面 + 课名；右侧（手机在下）是学、练、闯各步。
  Widget _lessonPage(
    BuildContext context,
    UnitManifestEntry unit,
    ChemistryLesson lesson,
    _UnitsData data,
    ChemistryUnitGate gate,
  ) {
    final n = unit.unit;
    final art = LessonStepsLayout.artImage(
      'chemistry',
      chemLessonPicture(
            context,
            lesson.id,
            alignment: Alignment.bottomCenter,
          ) ??
          SceneAssets.unit('chemistry', n),
      key: Key('chem-lesson-art-${lesson.id}'),
    );
    return FutureBuilder<Map<int, _PlayEntries>>(
      future: _play,
      builder: (context, snap) => FutureBuilder<Map<String, List<Question>>>(
        future: _lessonQs,
        builder: (context, qsSnap) {
          final d = snap.data?[n];
          final lq = qsSnap.data ?? const <String, List<Question>>{};
          final parts = _lessonParts(context, unit, lesson, data, gate, d, lq);
          return Listener(
            behavior: HitTestBehavior.translucent,
            onPointerDown: (_) =>
                LearningLocation.enterLesson('chemistry', '$n', lesson.id),
            child: LessonStepsLayout(
              art: art,
              heading: LessonStepsLayout.headingText(
                ordinalKey: Key('chem-lesson-ordinal-${lesson.id}'),
                ordinal: '第 $n 单元',
                title: lesson.title,
                goal: _learnLib[lesson.id]?.goal,
              ),
              steps: [
                if (parts.lessonPageLights != null) parts.lessonPageLights!,
                for (final g in parts.groups)
                  if (g.$2.isNotEmpty) ...[
                    Padding(
                      key: Key('chem-lesson-${lesson.id}-group-${g.$1}'),
                      padding: const EdgeInsets.fromLTRB(4, 12, 4, 8),
                      child: Row(
                        children: [
                          Container(
                            width: 28,
                            height: 28,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: LxColors.subjectColor('chemistry'),
                              shape: BoxShape.circle,
                            ),
                            child: Text(
                              g.$1,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            switch (g.$1) {
                              '学' => '先学一学',
                              '练' => '练一练',
                              _ => '闯一闯',
                            },
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: LxColors.text,
                            ),
                          ),
                        ],
                      ),
                    ),
                    ...g.$2,
                  ],
              ],
            ),
          );
        },
      ),
    );
  }

  /// 玩法条目的课归属键：预测题用 id，搭建/排序题用标题首词（编号）。
  static String _playKey(String titleOrId) => titleOrId.split(' ').first;

  /// 去掉标题开头的编号（如 B2-1），只留主题。
  static String _playTitle(String title) =>
      title.replaceFirst(RegExp(r'^[A-Z]+\d+(-\d+)*\s+'), '');

  bool _hasStrayPlay(int n, _PlayEntries d) =>
      d.predictions.any((e) => lessonOfPlay(n, e.id) == null) ||
      d.builds.any((q) => lessonOfPlay(n, _playKey(q.title)) == null) ||
      d.sorts.any((q) => lessonOfPlay(n, _playKey(q.title)) == null) ||
      d.spots.any((e) => lessonOfPlay(n, e.id) == null) ||
      d.dials.any((e) => lessonOfPlay(n, e.id) == null);

  /// 第四～七单元（C-IN-111～113）：某一星级的三选一，其知识点在该星级都已有操作式玩法
  /// （倒水分类、碎片拼词、三合一）时不再出三选一入口，题目仍留在题库里。
  bool _coveredByPlay(
    int unit,
    List<Question> qs,
    int level, [
    ChemistryLesson? lesson,
  ]) {
    if (qs.isEmpty) return false;
    // C-IN-281：玩法累计计分作答 ≥5 次才隐藏同点同星级的三选一，不足就恢复入口。
    return qs.every(
      (q) => playCovers(
        q.knowledgePointId,
        level,
        pours: _pours,
        fragments: _fragments,
        triples: _triples,
      ),
    );
  }

  /// 「练」灯没亮时写明还差什么：1★（或当前未达标的星级）知识点达标数。
  String? _practiceNeedText(ChemistryLesson lesson, List<Question> unitQs) {
    final need = lessonPracticeNeed(lesson, unitQs, _scoring);
    if (need == null) return null;
    return '「练」点亮条件：本课 ${need.level}★ 的知识点都答对达标，'
        '现在 ${need.done}/${need.total}，还差：';
  }

  /// 「练」灯还差的知识点：每个给出题干摘要，点一下就用该点该星级的题开练。
  List<MissingPoint> _practiceMissing(
    ChemistryLesson lesson,
    List<Question> unitQs,
  ) {
    final need = lessonPracticeNeed(lesson, unitQs, _scoring);
    if (need == null) return const [];
    final byKp = <String, List<Question>>{};
    for (final q in unitQs) {
      if (q.level == need.level && lesson.ownsPoint(q.knowledgePointId)) {
        byKp.putIfAbsent(q.knowledgePointId, () => []).add(q);
      }
    }
    return [
      for (final e in byKp.entries)
        if (!_scoring.isMastered(e.key, need.level))
          MissingPoint(
            label: _pointLabel(e.value.first.prompt),
            onTap: () => _open(
              () => QuizPage(
                title: '${lesson.title} · ${need.level}★ 补练',
                questions: e.value,
                scoring: _scoring,
              ),
            ),
          ),
    ];
  }

  String _pointLabel(String prompt) {
    final t = prompt.replaceAll(RegExp(r'\s+'), ' ').trim();
    return t.length > 16 ? '${t.substring(0, 16)}…' : t;
  }

  /// 「闯」灯没亮时写明条件：集齐本单元知识卡（再通关本课实验配方才亮）。
  String? _challengeNeedText(
    int unit,
    ChemistryLesson lesson,
    ChemistryUnitGate gate,
  ) {
    final recipe = recipeIn(_recipes, lesson.id);
    if (recipe == null || _challenge.isCleared(recipe.lessonShortId)) {
      return null;
    }
    final cardsDone = lessonsOfUnit(unit)
        .every((l) => _learnLib[l.id] == null || _learn.isLearned(l.id));
    return cardsDone || gate.unlockAll
        ? '「闯」点亮条件：通关「闯 · ${recipe.title}」'
        : '「闯」点亮条件：先集齐本单元知识卡，再通关「闯 · ${recipe.title}」';
  }

  /// 一节课：星级、三盏灯，以及该课的掌握步骤按钮（题组按课筛选）。
  _LessonParts _lessonParts(
    BuildContext context,
    UnitManifestEntry unit,
    ChemistryLesson lesson,
    _UnitsData data,
    ChemistryUnitGate gate,
    _PlayEntries? play,
    Map<String, List<Question>> lessonQs,
  ) {
    final n = unit.unit;
    final isStray = lesson.id.endsWith('.other');
    final questions = data.questions[n]!;
    final extra = lessonQs[lesson.id] ?? const <Question>[];
    final unitQs = [
      ...questions.sets.values.expand((l) => l),
      ...extra.where((q) => lesson.ownsPoint(q.knowledgePointId)),
    ];
    final stars = lessonStars(lesson, unitQs, _scoring);
    if (!isStray &&
        !lessonUnlocked(lesson, unitQs, _scoring, unlockAll: gate.unlockAll)) {
      return const _LessonParts(locked: true);
    }
    // 先学后练：课页第一项是「学」；首次学完才开放练习，UNLOCK_ALL 不拦并保留「先去学」。
    final learnLesson = isStray ? null : _learnLib[lesson.id];
    final learned = learnLesson != null && _learn.isLearned(lesson.id);
    final practiceGated = learnLesson != null && !learned && !gate.unlockAll;
    final learnTitle = lesson.title;
    final buttons = <Widget>[];
    final challengeButtons = <Widget>[];
    // 「练一练」：只考记忆、名称与符号配对的关卡，目录 practiceIds 指定，不算游戏。
    final practiceButtons = <Widget>[];
    List<Widget> bucket(String id) =>
        lesson.practiceIds.contains(id) ? practiceButtons : buttons;

    List<Question> mine(List<Question> qs) =>
        qs.where((q) => lesson.ownsPoint(q.knowledgePointId)).toList();

    // 专用玩法入口（H-4）：由课表数据 entries 声明，按 kind 派发。
    // C-IN-74：E1–E4 是选择题实验页，改排到本课动手玩法之后，只作巩固。
    final quizTail = <Widget>[];
    for (final def in lesson.entries) {
      if (def.kind == 'basket2') continue; // 2★ 入口在题组循环里按星级插入
      final w = _entryButton(
        def,
        gameBack: (id, kp, level, text) =>
            _gameBackFor(learnLesson, learnTitle, id, kp, level, text),
      );
      if (w == null) continue;
      // 只考记忆的入口（分类篮、现象播放、安全讲解等）按 page（无 page 用 label）列入 practiceIds，归练一练。
      if (lesson.practiceIds.contains(
        def.page.isEmpty ? def.label : def.page,
      )) {
        practiceButtons.add(w);
        continue;
      }
      (def.kind == 'experiment' ? quizTail : buttons).add(w);
    }

    // C-IN-109：1★「认识」三选一已被本课动手玩法覆盖的知识点不再单列入口，
    // 题库仍留在数据里（掌握度由动手玩法按同一知识点记录）。
    // C-IN-281：三类玩法按累计计分作答 ≥5 次才算覆盖；分类篮等整课型入口仍整体覆盖。
    final entryCovered = lesson.entries.any(
      (e) => const {'basket', 'labbench', 'match', 'drop'}.contains(e.kind),
    );
    final opsCovered = <String>{
      for (final id in {
        for (final f in _fragments)
          if (f.level == 1) f.knowledgePointId,
        for (final p in _pours)
          if (p.level == 1) p.knowledgePointId,
        for (final t in _triples)
          if (t.level == 1) t.knowledgePointId,
      })
        if (playCovers(
          id,
          1,
          pours: _pours,
          fragments: _fragments,
          triples: _triples,
        ))
          id,
      if (entryCovered)
        for (final p in lesson.points) chemistryCatalog.fullId(p),
    };
    bool level1Covered(List<Question> qs) =>
        qs.isNotEmpty &&
        qs.every((q) => opsCovered.contains(q.knowledgePointId));

    // 清单驱动的选择题题组（0024）：只取本课知识点的题，按 1★ → 2★ → 3★ 排列并依序开放。
    for (final level in [1, 2, 3]) {
      for (final entry in unit.questionSets) {
        final qs = mine(questions.of(entry.set));
        if (qs.isEmpty || ChemistryUnitGate.levelOf(qs) != level) continue;
        if ((n < 4 && level == 1 && level1Covered(qs)) ||
            _coveredByPlay(n, qs, level, lesson)) {
          continue;
        }
        if (gate.blockers(n, qs).isNotEmpty) {
          buttons.add(
            _lockedButton(
              stepLabel(level, entry.label),
              level - 1,
              level: level,
            ),
          );
          continue;
        }
        buttons.add(
          _button(
            stepLabel(level, entry.label),
            level: level,
            () => QuizPage(
              title: entry.quizTitle,
              questions: qs,
              scoring: _scoring,
              safetyNotice: entry.safetyNotice,
              scene: _sceneOf(lesson),
              lessonName: lesson.title,
            ),
          ),
        );
      }
      if (level == 2) {
        for (final def in lesson.entries.where((e) => e.kind == 'basket2')) {
          final label = stepLabel(2, def.label);
          // 只考记忆的应用篮题：practiceIds 里列了它的 page 就归练一练。
          final zone = lesson.practiceIds.contains(def.page)
              ? practiceButtons
              : buttons;
          if (chemistryUnlockAll || _scoring.isMastered(_u1DropPoint, 1)) {
            zone.add(
              _entryButton(
                def,
                gameBack: (id, kp, level, text) =>
                    _gameBackFor(learnLesson, learnTitle, id, kp, level, text),
              )!,
            );
          } else {
            zone.add(_lockedButton(label, 1, level: 2));
          }
        }
      }
      if (level == 2) {
        for (final item in chemistryCatalog.level2Entries) {
          if (item.unit != n) continue;
          final pointId = chemistryCatalog.fullId(item.point);
          if (!lesson.ownsPoint(pointId)) continue;
          // 题组号不写在代码里：取本单元数据中该知识点的 2★ 题（0082 第 9～12 条）。
          final qs = questions.sets.values
              .expand((l) => l)
              .where((q) => q.level == 2 && q.knowledgePointId == pointId)
              .toList();
          if (_coveredByPlay(n, qs, 2, lesson)) continue;
          if (gate.blockers(n, qs).isNotEmpty) {
            buttons.add(_lockedButton(stepLabel(2, item.title), 1, level: 2));
            continue;
          }
          buttons.add(
            _button(
              stepLabel(2, item.title),
              level: 2,
              () => QuizPage(
                title: item.title,
                questions: qs,
                scoring: _scoring,
                safetyNotice: item.safetyNotice,
                guideOpening: unit2OpeningLine,
                guideCleared: unit2ClearedLine,
                scene: _sceneOf(lesson),
                lessonName: lesson.title,
              ),
            ),
          );
        }
      }
    }

    // 按课补题（C-IN-6 数据）：补齐本课缺少的 1★、2★、3★ 步骤，按步骤依序开放。
    final lessonPool = [...questions.sets.values.expand((l) => l), ...extra];
    for (final level in [1, 2, 3]) {
      final step = extra.where((q) => q.level == level).toList();
      if (step.isEmpty) continue;
      if ((n < 4 && level == 1 && level1Covered(step)) ||
          _coveredByPlay(n, step, level, lesson)) {
        continue;
      }
      final label = stepLabel(level, lessonShortName(lesson));
      // 按课补的三选一若只考记忆，practiceIds 里写 extra-$level 就归练一练。
      final extraZone = lesson.practiceIds.contains('extra-$level')
          ? practiceButtons
          : buttons;
      if (!gate.unlockAll &&
          lessonStepLocked(level, step, lessonPool, _scoring)) {
        extraZone.add(_lockedButton(label, level - 1, level: level));
        continue;
      }
      extraZone.add(
        _button(
          label,
          level: level,
          () => QuizPage(
            title: '${lesson.title} $level★',
            questions: step,
            scoring: _scoring,
            onBackToLearn: learnLesson == null
                ? null
                : (q) => _backToLearn(learnLesson, learnTitle, q),
            twinPool: lessonPool,
            scene: _sceneOf(lesson),
            lessonName: lesson.title,
          ),
          key: Key('chem-lesson-${lesson.id}-extra-$level'),
        ),
      );
    }

    // 实验与玩法页（C-IN-1）：现象预测、拖拽搭建、步骤排序，按课挂载。
    bool inLesson(String key) => isStray
        ? lessonOfPlay(n, key) == null
        : lessonOfPlay(n, key)?.id == lesson.id;
    if (play != null) {
      final preds = play.predictions.where((e) => inLesson(e.id)).toList();
      for (var i = 0; i < preds.length; i++) {
        final e = preds[i];
        final no = preds.length > 1 ? ' ${i + 1}' : '';
        // C-IN-74：预测后播放真实现象（有场景时），不再只是选择题；缺场景才退回预测页。
        bucket(e.id).add(
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _EntryCard(
              cardKey: Key('chem-lesson-${lesson.id}-play-${i + 1}'),
              label: displayName(experimentLabel('现象预测$no')),
              onTap: () async {
                final scenes = await loadPhenomenonScenes(chemistryBundle);
                if (!mounted) return;
                final scene = scenes[e.phenomenonKey];
                await _open(
                  () => scene == null
                      ? PredictionPage(experiment: e)
                      : PhenomenonPage(experiment: e, scene: scene),
                );
              },
            ),
          ),
        );
      }
      for (final e in play.spots.where((e) => inLesson(e.id))) {
        bucket(e.id).add(
          _button(
            experimentLabel(
              '${e.fix != null ? '动手改' : '查错'}：${e.title ?? '找出装置里的错误'}',
            ),
            () => e.fix != null
                ? FixSetupPage(experiment: e)
                : SpotErrorPage(experiment: e),
            key: Key('chem-lesson-${lesson.id}-spot-${e.id}'),
          ),
        );
      }
      for (final e in play.dials.where((e) => inLesson(e.id))) {
        bucket(e.id).add(
          _button(
            experimentLabel('变量旋钮：${e.varied}'),
            () => VariableDialPage(experiment: e),
            key: Key('chem-lesson-${lesson.id}-dial-${e.id}'),
          ),
        );
      }
      final lessonParticles = [
        for (final t in play.particles)
          if (isStray
              ? !chemistryLessons.any(
                  (l) => l.unit == n && l.ownsPoint(t.knowledgePointId),
                )
              : lesson.ownsPoint(t.knowledgePointId))
            t,
      ];
      // 同一类规则（搭化学式、配平、比例）有两道以上时合成一个入口连续出题。
      final byKind = <String, List<ParticleTask>>{};
      for (final t in lessonParticles) {
        (byKind[t.rules.first.type] ??= []).add(t);
      }
      for (final group in byKind.values) {
        if (group.length == 1) {
          final t = group.first;
          buttons.add(
            _button(
              experimentLabel(t.title),
              () => ParticleBenchPage(scoring: _scoring, task: t),
              key: Key('chem-lesson-${lesson.id}-particle-${t.id}'),
            ),
          );
        } else {
          buttons.add(
            _button(
              experimentLabel(
                '${group.first.title.split('：').first}（连做 ${group.length} 题）',
              ),
              () => ParticleRunPage(scoring: _scoring, tasks: group),
              key: Key(
                'chem-lesson-${lesson.id}-particle-run-${group.first.id}',
              ),
            ),
          );
        }
      }
      // 搭分子（课题3，有目标分子的搭建题）合成一个入口连做，过一关直接进下一关。
      final moleculeBuilds = [
        for (final q in play.builds)
          if (q.target != null &&
              play.runs[buildRunKey(q)] != null &&
              inLesson(_playKey(q.title)))
            q,
      ];
      if (moleculeBuilds.isNotEmpty) {
        buttons.add(
          _button(
            experimentLabel('拖拽搭建：搭分子（连做 ${moleculeBuilds.length} 关）'),
            () => FormulaBuildRunPage(
              scoring: _scoring,
              questions: moleculeBuilds,
              runs: play.runs,
            ),
            key: Key('chem-lesson-${lesson.id}-formula-build'),
          ),
        );
      }
      for (final q in play.builds.where(
        (q) => q.target == null && inLesson(_playKey(q.title)),
      )) {
        final run = play.runs[buildRunKey(q)];
        bucket(_playKey(q.title)).add(
          _button(
            experimentLabel('拖拽搭建：${_playTitle(q.title)}'),
            () => run == null
                ? BuildPage(scoring: _scoring, question: q)
                : BuildRunPage(scoring: _scoring, question: q, run: run),
          ),
        );
      }
      for (final q in play.sorts.where((q) => inLesson(_playKey(q.title)))) {
        bucket(_playKey(q.title)).add(
          // C-IN-81 ⑥：步骤排序是真排序，不再复用实验台。
          _button(
            experimentLabel('步骤排序：${_playTitle(q.title)}'),
            () => SortPage(scoring: _scoring, question: q),
          ),
        );
      }
    }

    // 倒水分类、碎片拼词、三合一：统一从 _gameRefs 造页面，答错 2 次回到学习，回来换同考点另一关（C-IN-284）。
    Widget gamePage(String id) {
      final g = _gameRefs.firstWhere((g) => g.id == id);
      _gamesSeen.add(g.id);
      return g.page(
        _gameBackFor(learnLesson, learnTitle, g.id, g.kp, g.level, g.text),
        null,
      );
    }

    if (!isStray) {
      for (final f in _fragments.where(
        (f) => lesson.ownsPoint(f.knowledgePointId),
      )) {
        bucket(f.id).add(
          _button(
            experimentLabel(f.title),
            () => gamePage(f.id),
            key: Key('chem-lesson-${lesson.id}-fragment-${f.id}'),
          ),
        );
      }
      for (final p in _pours.where(
        (p) => lesson.ownsPoint(p.knowledgePointId),
      )) {
        bucket(p.id).add(
          _button(
            experimentLabel(p.title),
            () => gamePage(p.id),
            key: Key('chem-lesson-${lesson.id}-pour-${p.id}'),
          ),
        );
      }
      for (final t in _triples.where(
        (t) => lesson.ownsPoint(t.knowledgePointId),
      )) {
        bucket(t.id).add(
          _button(
            experimentLabel(t.title),
            () => gamePage(t.id),
            key: Key('chem-lesson-${lesson.id}-triple-${t.id}'),
          ),
        );
      }
    }

    buttons.addAll(quizTail);

    Widget learnButton(String label, {int? startAt}) => Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: _EntryCard(
        cardKey: Key('chem-lesson-${lesson.id}-learn'),
        label: label,
        onTap: () => _open(
          () => LearnPage(
            lesson: learnLesson!,
            title: learnTitle,
            progress: _learn,
            startAt: startAt,
            explain: _explainLib[lesson.id],
          ),
        ),
      ),
    );

    // 闯（C-IN-15）：实验配方；集齐本单元知识卡才开放单元挑战，UNLOCK_ALL 不拦。
    final recipe = isStray ? null : recipeIn(_recipes, lesson.id);
    if (recipe != null) {
      final cardsDone = lessonsOfUnit(n)
          .every((l) => _learnLib[l.id] == null || _learn.isLearned(l.id));
      final wrong = _challenge.wrongSteps(recipe.lessonShortId);
      if (cardsDone || gate.unlockAll) {
        challengeButtons.add(
          _button(
            '闯 · ${recipe.title}',
            () => RecipePage(recipe: recipe, progress: _challenge),
            key: Key('chem-lesson-${lesson.id}-challenge'),
          ),
        );
        if (wrong.isNotEmpty) {
          challengeButtons.add(
            _button(
              '错题回收小关（${wrong.length} 步）',
              () => RecipePage(
                recipe: recipe,
                progress: _challenge,
                onlySteps: wrong,
              ),
              key: Key('chem-lesson-${lesson.id}-recycle'),
            ),
          );
        }
      } else {
        challengeButtons.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              '集齐本单元知识卡后开放单元挑战',
              key: Key('chem-lesson-${lesson.id}-challenge-locked'),
            ),
          ),
        );
      }
    }

    // 课内玩法页顶部「学练闯」胶囊要用的本课事实与去向（共用 LessonPhaseTabs）。
    final dareOpen =
        recipe != null &&
        (chemistryUnlockAll ||
            gate.unlockAll ||
            (lessonsOfUnit(
              n,
            ).every((l) => _learnLib[l.id] == null || _learn.isLearned(l.id))));
    if (!isStray) {
      _navStates[lesson.id] = judgeLessonLamps(
        LessonLampFacts(
          learned: learned,
          practiced: stars >= 1,
          dared: _challenge.isCleared(
            recipeIn(_recipes, lesson.id)?.lessonShortId ?? lesson.id,
          ),
          hasLearn: learnLesson != null,
          hasDare: recipe != null,
        ),
      );
      _navDareOpen[lesson.id] = dareOpen;
      _navOpen[lesson.id] = {
        LessonLampSlot.learn: learnLesson == null
            ? null
            : () => _open(
                () => LearnPage(
                  lesson: learnLesson,
                  title: learnTitle,
                  progress: _learn,
                  explain: _explainLib[lesson.id],
                ),
              ),
        LessonLampSlot.practice: _firstEntryTap([
          ...buttons,
          ...practiceButtons,
        ]),
        LessonLampSlot.dare: _firstEntryTap(challengeButtons),
      };
    }
    Widget? lightsOf({required bool showNeed}) => isStray
        ? null
        : LessonLights(
            lessonId: lesson.id,
            learned: learned,
            practiced: stars >= 1,
            challenged: _challenge.isCleared(
              recipeIn(_recipes, lesson.id)?.lessonShortId ?? lesson.id,
            ),
            challengeOpen: recipeIn(_recipes, lesson.id) != null,
            onLearn: learnLesson == null
                ? null
                : () => _open(
                    () => LearnPage(
                      lesson: learnLesson,
                      title: learnTitle,
                      progress: _learn,
                      explain: _explainLib[lesson.id],
                    ),
                  ),
            onPractice: practiceGated
                ? null
                : _firstEntryTap([...buttons, ...practiceButtons]),
            practiceHint: practiceGated
                ? '先学完再练'
                : (stars >= 1
                      ? '本课练习准备中'
                      : _practiceNeedText(lesson, unitQs) ?? '本课练习准备中'),
            practiceNeed: practiceGated || stars >= 1
                ? null
                : _practiceNeedText(lesson, unitQs),
            practiceMissing: practiceGated || stars >= 1
                ? const []
                : _practiceMissing(lesson, unitQs),
            onChallenge: _firstEntryTap(challengeButtons),
            challengeHint: '先学完本单元知识卡再闯',
            challengeNeed: _challengeNeedText(n, lesson, gate),
            showNeed: showNeed,
          );
    final Widget? lights = lightsOf(showNeed: false);
    final Widget? lessonPageLights = lightsOf(showNeed: true);
    final learnGroup = <Widget>[
      if (learnLesson != null)
        learnButton(learned ? '学 · 重看本课（已学完）' : '学 · 先看本课'),
    ];
    final practiceGroup = <Widget>[
      if (practiceGated)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text(
            '学完本课题要点后开放练习',
            key: Key('chem-lesson-${lesson.id}-practice-locked'),
            style: const TextStyle(color: LxColors.text),
          ),
        )
      else if (buttons.isEmpty && practiceButtons.isEmpty)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text(
            '本课练习准备中',
            key: Key('chem-lesson-${lesson.id}-empty'),
            style: const TextStyle(color: LxColors.text),
          ),
        )
      else ...[
        if (learnLesson != null && !learned)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              '建议先去学',
              key: Key('chem-lesson-${lesson.id}-learn-hint'),
              style: const TextStyle(color: LxColors.text),
            ),
          ),
        ..._foldEntries(
          lesson.id,
          _dedupeEntries(_withoutPractice(buttons, practiceButtons)),
        ),
        if (practiceButtons.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.only(top: 4, bottom: 8),
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '练一练',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  TextSpan(text: '  记一记、配一配', style: TextStyle(fontSize: 12)),
                ],
              ),
              key: Key('chem-lesson-${lesson.id}-practice-title'),
              style: const TextStyle(color: LxColors.text),
            ),
          ),
          ..._foldPractice(lesson.id, _dedupeEntries(practiceButtons)),
        ],
      ],
    ];
    // 手指按在本课任何入口上，就记下「现在在这一课」，进玩法页后胶囊据此判定。
    List<Widget> wrap(List<Widget> ws) => [
      for (final w in ws)
        Listener(
          // 沿用子项的键身份，折叠、展开等状态不因多包一层而丢。
          key: w.key == null ? null : ValueKey(('nav', w.key)),
          behavior: HitTestBehavior.translucent,
          onPointerDown: (_) {
            _navLesson = lesson.id;
            LearningLocation.enterLesson('chemistry', '$n', lesson.id);
          },
          child: w,
        ),
    ];
    return _LessonParts(
      locked: false,
      stars: stars,
      lights: lights,
      lessonPageLights: lessonPageLights,
      groups: [
        ('学', wrap(learnGroup)),
        ('练', wrap(practiceGroup)),
        ('闯', wrap(challengeButtons)),
      ],
    );
  }
}

/// 一节课算出来的版面部件：星级、「学练闯」三盏灯、各步入口；未开放时 [locked]。
class _LessonParts {
  const _LessonParts({
    required this.locked,
    this.stars = 0,
    this.lights,
    this.lessonPageLights,
    this.groups = const [],
  });
  final bool locked;
  final int stars;
  final Widget? lights;
  final Widget? lessonPageLights;

  /// 按「学 / 练 / 闯」分好组的入口（组名，入口们）；空组不显示。
  final List<(String, List<Widget>)> groups;

  List<Widget> get steps => [for (final g in groups) ...g.$2];
}

/// C-IN-170：入口列表里第一个能点的入口，供「练」「闯」灯跳转；没有则为 null。
VoidCallback? _firstEntryTap(List<Widget> items) {
  for (final w in items) {
    final c = w is Padding ? w.child : null;
    if (c is _EntryCard && c.onTap != null) return c.onTap;
  }
  return null;
}

/// C-IN-120 ③：同一课里标题相同的入口只留第一个。
/// 已归入练一练的入口，同名的三选一不再在游戏区重复出现。
List<Widget> _withoutPractice(List<Widget> items, List<Widget> practice) {
  final names = {
    for (final w in practice)
      if (_entryLabel(w) != null) _entryLabel(w)!,
  };
  return [
    for (final w in items)
      if (_entryLabel(w) == null || !names.contains(_entryLabel(w))) w,
  ];
}

List<Widget> _dedupeEntries(List<Widget> items) {
  final seen = <String>{};
  return [
    for (final w in items)
      if (_entryLabel(w) == null || seen.add(_entryLabel(w)!)) w,
  ];
}

String? _entryLabel(Widget w) {
  if (w is Padding) {
    final c = w.child;
    if (c is _EntryCard) return c.label;
  }
  return null;
}

/// 入口多于 [_foldAfter] 个时，前面的直接显示，其余折叠到「更多练习」，并写出推荐下一步。
const _foldAfter = 3;

List<Widget> _foldEntries(String lessonId, List<Widget> items) {
  if (items.length <= _foldAfter + 1) return items;
  String? next;
  for (final w in items) {
    final c = w is Padding ? w.child : null;
    if (c is _EntryCard && c.onTap != null) {
      next = c.label;
      break;
    }
  }
  return [
    if (next != null)
      Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(
          '推荐下一步：$next',
          key: Key('chem-lesson-$lessonId-recommend'),
          style: const TextStyle(color: LxColors.text),
        ),
      ),
    ...items.take(_foldAfter),
    _MoreEntries(
      key: Key('chem-lesson-$lessonId-more'),
      children: items.sublist(_foldAfter),
    ),
  ];
}

/// 「练一练」默认显示 [_practiceShown] 关，其余折叠到「更多练一练」。
const _practiceShown = 2;

List<Widget> _foldPractice(String lessonId, List<Widget> items) {
  if (items.length <= _practiceShown + 1) return items;
  return [
    ...items.take(_practiceShown),
    _MoreEntries(
      key: Key('chem-lesson-$lessonId-practice-more'),
      label: '更多练一练',
      children: items.sublist(_practiceShown),
    ),
  ];
}

class _MoreEntries extends StatefulWidget {
  const _MoreEntries({super.key, required this.children, this.label = '更多练习'});
  final List<Widget> children;
  final String label;

  @override
  State<_MoreEntries> createState() => _MoreEntriesState();
}

class _MoreEntriesState extends State<_MoreEntries> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_open) ...widget.children,
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: _EntryCard(
            label: _open ? '收起' : '${widget.label}（${widget.children.length}）',
            onTap: () => setState(() => _open = !_open),
          ),
        ),
      ],
    );
  }
}

/// 第一单元下落选择的知识点（unit1_drop.json、unit1_drop_level2.json），取自目录数据。
String get _u1DropPoint => chemistryCatalog.fullId(chemistryCatalog.dropPoint);

/// 实验与玩法页的题目集合（C-IN-1）。
class _PlayEntries {
  const _PlayEntries(
    this.predictions,
    this.builds,
    this.sorts,
    this.runs, [
    this.stepFlows = const {},
    this.spots = const [],
    this.dials = const [],
    this.particles = const [],
  ]);
  final List<PredictionExperiment> predictions;

  /// C-IN-72：查错热点、变量旋钮、粒子台（原先只有测试引用，现按课挂入口）。
  final List<SpotErrorExperiment> spots;
  final List<VariableControlExperiment> dials;
  final List<ParticleTask> particles;
  final List<BuildQuestion> builds;
  final List<SortQuestion> sorts;

  /// C-R4 试运行数据（键为标题首词）；无数据的搭建题回退到 BuildPage。
  final Map<String, BuildRunSpec> runs;

  /// C-R5 步骤执行数据（键为排序题 id）；无数据的排序题回退到 SortPage。
  final Map<String, StepFlowSpec> stepFlows;
}

/// 各单元的实验与玩法页（C-IN-1 第 2 单元；全面自评 2026-12-13 补第 3、4、6、7 单元已有数据）。
/// 某个单元读不到时只跳过该单元，不影响其他单元。
/// 题 id 形如 chemistry.g9.v1.u04.sort.002：多个单元共用的数据文件按单元号取题。
bool _belongsToUnit(String id, int unit) =>
    id.contains('.u${unit.toString().padLeft(2, '0')}.');

Future<Map<int, _PlayEntries>> _loadPlay(AssetBundle bundle) async {
  Future<T> safe<T>(Future<T> Function() f, T empty) async {
    try {
      return await f();
    } catch (_) {
      return empty;
    }
  }

  // 各单元的数据文件由目录数据（chemistry_catalog.json 的 playFiles）列出，
  // 不再按单元号手写加载函数（C-IN-19，H-5）。
  final runs = await safe(
    () => loadBuildRunSpecs(bundle),
    const <String, BuildRunSpec>{},
  );
  final flows = await safe(
    () => loadStepFlowSpecs(bundle),
    const <String, StepFlowSpec>{},
  );
  final particleTasks = await safe(
    () async =>
        parseParticleTasks(await bundle.loadString(particleBenchAssetPath)),
    const <ParticleTask>[],
  );
  // 粒子台按知识点（chemistry.g9.v1.uNN.kNNN）归到单元。
  final particleByUnit = <int, List<ParticleTask>>{};
  for (final t in particleTasks) {
    final m = RegExp(r'\.u(\d\d)\.').firstMatch(t.knowledgePointId);
    if (m != null) {
      (particleByUnit[int.parse(m.group(1)!)] ??= []).add(t);
    }
  }
  final result = <int, _PlayEntries>{};
  final files = {
    for (final u in particleByUnit.keys) u: const CatalogPlayFiles(),
    ...chemistryCatalog.playFiles,
  };
  for (final e in files.entries) {
    final f = e.value;
    final exp = f.experiments;
    final builds = f.builds;
    final sorts = f.sorts;
    final set = exp == null
        ? null
        : await safe<ExperimentSet?>(
            () async => parseExperimentSet(await bundle.loadString(exp)),
            null,
          );
    result[e.key] = _PlayEntries(
      exp == null
          ? const <PredictionExperiment>[]
          : await safe(
              () async =>
                  parseExperimentSet(await bundle.loadString(exp)).predictions,
              const <PredictionExperiment>[],
            ),
      [
        for (final path in builds)
          ...await safe(
            () async =>
                parseBuildQuestions(await bundle.loadString(path))
                    .where((q) => _belongsToUnit(q.id, e.key))
                    .toList(),
            const <BuildQuestion>[],
          ),
      ],
      [
        for (final path in sorts)
          ...await safe(
            () async =>
                parseSortQuestions(await bundle.loadString(path))
                    .where((q) => _belongsToUnit(q.id, e.key))
                    .toList(),
            const <SortQuestion>[],
          ),
      ],
      runs,
      flows,
      set?.spotErrors ?? const <SpotErrorExperiment>[],
      set?.variableControls ?? const <VariableControlExperiment>[],
      particleByUnit[e.key] ?? const <ParticleTask>[],
    );
  }
  return result;
}

/// 第一单元可用于 3★ 复习的题库（复习题只从第一单元题库取，0035 第 7 条）。

/// 第二单元 3★ 入口由单元清单（chemistry_units.json）生成，不在此处硬编码（C2-08）。

/// 单元清单与各单元已加载题组。
class _UnitsData {
  const _UnitsData(this.manifest, this.questions);

  final List<UnitManifestEntry> manifest;
  final Map<int, UnitQuestionSet> questions;

  /// 3★ 复习题池：清单中标记 review 的题组（0035 第 7 条：复习题只从第一单元题库取，由清单决定）。
  List<Question> reviewPool() => [
    for (final unit in manifest)
      for (final entry in unit.questionSets)
        if (entry.review) ...questions[unit.unit]!.of(entry.set),
  ];
}

Future<_UnitsData> _loadUnits(AssetBundle bundle) async {
  final manifest = await loadUnitManifest(bundle);
  final questions = <int, UnitQuestionSet>{
    for (final unit in manifest)
      unit.unit: await loadUnitQuestions(bundle, unit.unit),
  };
  return _UnitsData(manifest, questions);
}

/// 一个玩法关的统一引用（C-IN-284 换同考点另一关用）：[page] 按给定的「回到学习」回调造页面。
class _GameRef {
  const _GameRef(this.id, this.kp, this.level, this.text, this.page);

  final String id;
  final String kp;
  final int level;

  /// 用来在学页里找落点的文字（关名，分类篮再加物品名）。
  final String text;
  final Widget Function(VoidCallback? back, math.Random? shuffle) page;
}
