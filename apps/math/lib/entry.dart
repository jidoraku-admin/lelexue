// hub 调用的数学入口（#3、#191；契约见 #23 / #141 第 2 节）。
// 进入后可选第 1 单元「观察物体」，含 k001–k006 全部关卡。
// 独立运行的 main.dart 保留，不受影响；hub 注册表由共通负责登记。
import 'exam/math_exam_data.dart';
import 'exam/math_exam_flow.dart';
import 'exam/math_exam_sync.dart';
import 'exam/math_exam_gate.dart';
import 'exam/math_exam_launch.dart';
import 'feedback/math_feedback.dart';


import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart' hide XpBar;
import 'package:shared/core/core.dart';
import 'package:shared/exam.dart' show ExamHistoryStore, ExamKind, ExamQuestion, ExamScope, ExamSpec;
import 'package:shared/feedback/learning_location.dart';
import 'package:shared/progress/persistent_progress_storage.dart';
import 'package:shared/progress/progress_pull.dart' show ProgressPullClient;

import 'package:shared/mastery_loop.dart' show LessonSummary;
import 'package:shared/spaced_review/spaced_review.dart';
import 'learn/practice_position.dart';
import 'learn/review_schedule_store.dart';
import 'growth_export.dart' show installMathReviewDueReader;
import 'learn/wrong_book.dart';
import 'unit01/items_loader.dart';
import 'unit01/unit01_page.dart';

import 'package:shared/progress/progress_store.dart';
import 'package:shared/progress/resume_target.dart';

import 'build/math_settlement.dart';
import 'build/angle_page.dart';
import 'build/place_value_page.dart';
import 'catalog/math_catalog.dart';
import 'build/expr_page.dart';
import 'build/find_angle_page.dart';
import 'build/fraction_ops_page.dart';
import 'build/fraction_page.dart';
import 'build/geometry_page.dart';
import 'build/length_page.dart';
import 'build/net_page.dart';
import 'build/pairing_page.dart';
import 'build/sum_pick_page.dart';
import 'build/line_clear_page.dart';
import 'build/tile_page.dart';
import 'build/measure_page.dart';
import 'build/ruler_page.dart';
import 'layout/math_layout.dart';
import 'learn/learn_data.dart';
import 'learn/learn_page.dart';
import 'learn/learn_state.dart';
import 'learn/practice_shell.dart';
import 'mastery/mastery_publisher.dart';
import 'mastery/mastery_tracker.dart';
import 'progress/math_progress.dart';
import 'progress/progress_scope.dart';
import 'sync/progress_pull.dart';
import 'sync/server_sync.dart';
import 'unlock/island1_intro.dart';
import 'unlock/island2_unlock.dart';
import 'unlock/island_entry_page.dart';
import 'unlock/island_unlock.dart';
import 'unlock/tool_unlock.dart';
import 'tools/tool_pages.dart';
import 'unit01/unit01_loader.dart';
import 'units/lesson_manifest.dart';
import 'units/lesson_pages.dart';
import 'units/lesson_progress.dart';
import 'units/unit_manifest.dart';
import 'xp/xp_effects.dart';
import 'xp/xp_ledger.dart';

/// hub 调用的学科入口。只接收 [userId] 与 [subject]，返回时调用 [onExit]。
/// 可选 [stage] 为学生资料中的学段（0029 第 3 条）；null 表示用学科自身起步学段。当前不改变内容（S-19-c）。
Widget buildSubjectEntry({
  required UserId userId,
  required SubjectCode subject,
  required VoidCallback onExit,
  Stage? stage,
  String? Function()? sessionToken,
  Future<String?> Function(String? failed)? renewToken,
  String? edition,
  String? volume,
}) {
  return MathCatalogGate(
    edition: edition,
    volume: volume,
    child: MathEntry(
      sessionToken: sessionToken,
      renewToken: renewToken,
      userId: userId,
      // S-47-a：经共通持有者取存储；hub 启动时注入持久化实现，重启不清空，未注入时回退内存。
      storage: ProgressStorageHolder.current,
      onExit: onExit,
      // hub 引用数学包时必须用包路径，否则第 1 单元读取失败（#191）。
      // 取当前册的第一单元数据文件（换册后不能沿用默认册的路径）。
      loadUnit01Source: () => rootBundle.loadString(
        packageAssetPath(mathUnitManifest.first.dataFile!),
      ),
    ),
  );
}

/// 目录数据加载门（MA-49-a）：目录装好前显示加载圈，失败时给出提示；已装好则直接进入。
///
/// [edition]、[volume]（S-54-a 第 2.2 节）为 hub 选定的版本与册；null 沿用已装目录或默认册，
/// 未发布的册回落默认册。装入的册与所选不同则重装（换册）。
class MathCatalogGate extends StatefulWidget {
  const MathCatalogGate({
    super.key,
    required this.child,
    this.edition,
    this.volume,
    this.read,
  });

  final Widget child;
  final String? edition;
  final String? volume;

  /// 资源读取（仅测试注入；默认读包内资源）。
  final MathAssetReader? read;

  @override
  State<MathCatalogGate> createState() => _MathCatalogGateState();
}

class _MathCatalogGateState extends State<MathCatalogGate> {
  Future<void>? _ready;

  /// 已装目录是否就是所选的册（未指定则认当前已装的）。
  bool _satisfied() {
    if (!MathCatalogRegistry.isInstalled) return false;
    final c = MathCatalogRegistry.current;
    final e = widget.edition, v = widget.volume;
    if (v == null && e == null) return true;
    return (e == null || e == c.edition) && (v == null || v == c.volume);
  }

  void _prepare() {
    if (_satisfied()) {
      _ready = null;
      return;
    }
    _ready = loadMathCatalog(
      widget.read ?? loadMathAsset,
      edition: widget.edition,
      volume: widget.volume,
      force: true,
    ).then((_) {});
  }

  @override
  void initState() {
    super.initState();
    _prepare();
  }

  @override
  void didUpdateWidget(MathCatalogGate old) {
    super.didUpdateWidget(old);
    if (old.edition != widget.edition || old.volume != widget.volume) {
      _prepare();
    }
  }

  @override
  Widget build(BuildContext context) {
    final ready = _ready;
    if (ready == null) {
      final c = MathCatalogRegistry.current;
      return KeyedSubtree(
        key: ValueKey('math-vol-${c.edition}-${c.volume}'),
        child: widget.child,
      );
    }
    return FutureBuilder<void>(
      future: ready,
      builder: (context, snap) {
        if (snap.hasError) {
          return mathLoadFrame(
            context,
            const Center(child: Text('课程目录加载失败，请稍后重试')),
          );
        }
        if (snap.connectionState != ConnectionState.done) {
          return mathLoadFrame(
            context,
            const Center(
              child: LxSkeleton(delay: Duration.zero, height: 120, width: 240),
            ),
          );
        }
        final c = MathCatalogRegistry.current;
        return KeyedSubtree(
          key: ValueKey('math-vol-${c.edition}-${c.volume}'),
          child: widget.child,
        );
      },
    );
  }
}

class MathEntry extends StatefulWidget {
  const MathEntry({
    super.key,
    required this.userId,
    required this.onExit,
    this.loadUnit01Source,
    this.loadAsset,
    this.storage,
    this.masterySender,
    this.sessionToken,
    this.renewToken,
    this.dataPlatformBaseUrl = dataPlatformBaseUrlFromEnv,
    this.httpClient,
    this.playIsland1Intro = false,
    this.playIsland2Unlock = true,
    this.unlockAllLessons = mathUnlockAll,
  });

  final UserId userId;
  final VoidCallback onExit;

  /// 进度存储（MA-12-a）；为空则不持久化。
  final ProgressStorage? storage;

  /// 掌握事件发布函数（MA-26）；由数据平台接入后传入，为空则不发布。
  final MasteryPublisherSender? masterySender;

  /// 会话令牌读取函数（S-49-a）：每次发请求时调用，未登录返回 null；不缓存、不落盘。
  final String? Function()? sessionToken;

  /// 401 后换令牌函数（MA-193）；hub 注入后进度推送与取回遇 401 重发一次。
  final Future<String?> Function(String? failed)? renewToken;

  /// 数据平台地址；默认取 LELEXUE_DATA_PLATFORM_BASE_URL，为空则不发请求。
  final String dataPlatformBaseUrl;

  /// 测试可替换的 HTTP 客户端。
  final http.Client? httpClient;

  /// 第 1 单元数据读取方式；测试时可替换。
  final Future<String> Function()? loadUnit01Source;

  /// 各单元题目与 2★ 应用题的读取方式（按资源路径）；为空时用包内资源。测试可替换。
  final Future<String> Function(String dataFile)? loadAsset;

  /// 首次进入第 1 岛时播放入岛过场（MA-02-c，可跳过）；测试可关闭。
  final bool playIsland1Intro;

  /// 第 2 岛首次开放时，升级特效结束后播放解锁过场（MA-10-c，可跳过）；测试可关闭。
  final bool playIsland2Unlock;

  /// 全部课开放（LELEXUE_UNLOCK_ALL 同口径；测试可显式打开）。
  final bool unlockAllLessons;

  @override
  State<MathEntry> createState() => _MathEntryState();
}

class _MathEntryState extends State<MathEntry> {
  // 经验与等级（#191）：按 UserId 从存储恢复，获得经验后写回（MA-12-a）。
  XpLedger _ledger = XpLedger();
  MathProgressRepository? _repo;
  LearnStateRepository? _learnRepo;
  Set<String> _learned = {};
  // 各单元有基础练习题的知识点（算「完成」要看 1★）；读完前为空，此时不算完成。
  Map<int, Set<String>> _kpsItems = {};
  PracticePositionRepository? _posRepo;
  Map<String, int> _positions = {};
  WrongBookRepository? _wrongRepo;
  Map<String, Set<String>> _wrongBook = {};
  ReviewScheduleRepository? _reviewRepo;
  Map<String, ReviewSchedule> _reviews = {};
  MasteryPublisher? _publisher;
  ProgressUploader? _uploader;
  ProgressPullClient? _puller;
  bool _introPlayed = false;

  /// 登录后的取回完成前不上传：本机可能还是空的，传上去会盖掉服务端另一台设备的进度。
  bool _pullDone = false;

  @override
  void initState() {
    super.initState();
    LearningLocation.enterSubject('math');
    var sender = widget.masterySender;
    final tokenFn = widget.sessionToken;
    if (tokenFn != null) {
      final client = DataPlatformClient(
        baseUrl: widget.dataPlatformBaseUrl,
        sessionToken: tokenFn,
        renewToken: widget.renewToken,
        client: widget.httpClient,
      );
      _uploader = ProgressUploader(userId: widget.userId.value, client: client);
      _puller = buildMathPullClient(
        baseUrl: widget.dataPlatformBaseUrl,
        sessionToken: tokenFn,
        renewToken: widget.renewToken,
        client: widget.httpClient,
      );
      sender ??= client.sendMastery;
    }
    if (sender != null) {
      _publisher = MasteryPublisher(userId: widget.userId, sender: sender);
    }
    _loadKpsItems();
    final storage = widget.storage;
    if (storage == null) return;
    final scope = MathCatalogRegistry.isInstalled
        ? MathProgressScope(
            edition: MathCatalogRegistry.current.edition,
            volume: MathCatalogRegistry.current.volume,
          )
        : const MathProgressScope.legacy();
    final repo = MathProgressRepository(
      storage,
      userId: widget.userId,
      scope: scope,
    );
    _repo = repo;
    final learnRepo = LearnStateRepository(
      storage,
      userId: widget.userId,
      scope: scope,
    );
    _learnRepo = learnRepo;
    final posRepo = PracticePositionRepository(
      storage,
      userId: widget.userId,
      scope: scope,
    );
    _posRepo = posRepo;
    final wrongRepo = WrongBookRepository(
      storage,
      userId: widget.userId,
      scope: scope,
    );
    _wrongRepo = wrongRepo;
    final reviewRepo = ReviewScheduleRepository(
      storage,
      userId: widget.userId,
      scope: scope,
    );
    _reviewRepo = reviewRepo;
    reviewRepo.load().then((m) {
      if (mounted) _reviews = {...m, ..._reviews};
    });
    // 今日待复习数＝已登记且到期的知识点数（成长页读取）。
    installMathReviewDueReader(
      (_) async => dueReviewCount(_reviews, DateTime.now()),
    );
    wrongRepo.load().then((m) {
      if (mounted) setState(() => _wrongBook = {...m, ..._wrongBook});
    });
    posRepo.load().then((m) {
      if (mounted) setState(() => _positions = {...m, ..._positions});
    });
    final learnLoaded = learnRepo.load().then((s) {
      if (mounted) setState(() => _learned = {..._learned, ...s});
    });
    final repoLoaded = repo.load();
    // 首页「继续学」直达：等级、已学课读完后再打开目标单元与课。
    Future.wait([learnLoaded, repoLoaded]).then((_) => _applyResume());
    repoLoaded.then((p) async {
      // 读取期间若已有新经验，以内存为准，避免覆盖。
      if (mounted && _ledger.xp <= 0) {
        setState(() => _ledger = p.toLedger());
      }
      // 先取回再合并上传：不能先把本机（可能是空的）传上去，否则会盖掉服务端另一台设备的进度。
      await _pullFromServer();
    });
  }

  Future<void> _loadKpsItems() async {
    final out = <int, Set<String>>{};
    for (final u in mathUnitManifest) {
      if (u.dataFile == null) continue;
      try {
        final raw = await _readLessonSource(u.unitNo, LessonStepKind.observe);
        if (raw != null) out[u.unitNo] = summarizeItems(raw).kps;
      } catch (_) {}
    }
    if (mounted) setState(() => _kpsItems = out);
    _loadFinalScore();
  }

  /// 期末考试最近一次成绩（没考过为 null）；给首页「本册学完啦」卡显示成绩与「换题重考」。
  int? _finalScore;

  Future<void> _loadFinalScore() async {
    final storage = widget.storage;
    if (storage == null || !mathMidFinalEnabled) return;
    try {
      final spec = await loadMathExamSpec(widget.loadAsset ?? loadMathAsset);
      final h = await ExamHistoryStore(
        storage: storage,
        subject: SubjectCode.math,
        userId: widget.userId,
        bookId: spec.bookId,
      ).load(const ExamScope.final_());
      final score = h.combinedScore ?? h.latest?.score;
      if (mounted && score != _finalScore) setState(() => _finalScore = score);
    } catch (_) {}
  }

  /// 整册 40 课的学、练、闯灯全亮（#8988 的 isVolumeDone）；题目数据还没读完时不算。
  bool get _volumeDone {
    if (_kpsItems.isEmpty) return false;
    final awarded = _ledger.awardedKeys;
    return isVolumeDone(
      starsOf: (l) => lessonStars(
        l,
        awarded,
        kpsWithItems: _kpsItems[l.unitNo] ?? const <String>{},
      ),
      done: _learned,
    );
  }

  Widget _volumeDoneCard() => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: VolumeDoneCard(
      subject: 'math',
      message: '本册学完啦！休息一下，看看远处吧。',
      examLabel: '去期末考试',
      onExam: () => _openMidFinal(ExamKind.final_),
      score: _finalScore,
      scoreLabel: _finalScore == null ? null : '期末考试 $_finalScore 分',
      retakeLabel: '换题重考',
    ),
  );

  /// 一课「完成」＝学完且练到 1★（闯不计）；题目数据还没读完时不算。
  bool _lessonDone(LessonSpec l) {
    final items = _kpsItems[l.unitNo];
    if (items == null) return false;
    return lessonCompleted(
      l,
      learned: _learned.contains(learnLessonId(l)),
      awarded: _ledger.awardedKeys,
      kpsWithItems: items,
    );
  }

  int _doneIn(int unitNo) => lessonsOfUnit(unitNo).where(_lessonDone).length;

  // MA-47：登录后取回服务端进度并合并（并集、取较大值）；失败或未登录保持本地不变。
  Future<void> _pullFromServer() async {
    final puller = _puller;
    final repo = _repo;
    if (puller == null || repo == null || !mounted) return;
    try {
      final r = await pullMathProgress(puller, _localProgress());
      if (r == null || !mounted) return;
      // 取回期间可能又得了经验：再与当前内存取并集/较大值，避免覆盖。
      final cur = _localProgress();
      final merged = MathProgress(
        xp: r.merged.xp >= cur.xp ? r.merged.xp : cur.xp,
        awarded: {...r.merged.awarded, ...cur.awarded},
        learned: {...r.merged.learned, ...cur.learned},
      );
      final newLearned = merged.learned.difference(_learned).isNotEmpty;
      setState(() {
        _ledger = merged.toLedger();
        if (newLearned) _learned = {..._learned, ...merged.learned};
      });
      await repo.save(_ledger);
      if (newLearned) await _learnRepo?.save(_learned); // 另一台设备上学过的，本机也记上
      _pullDone = true;
      _uploader?.submit(_progressJson(merged)); // 取回合并后传一次，另一台设备取到的也是全的
    } catch (_) {}
  }

  /// 本机当前进度：经验、已发放，加上已学/练/闯记录（后者随快照上传、换设备取回）。
  MathProgress _localProgress() {
    final p = MathProgress.fromLedger(_ledger);
    return MathProgress(xp: p.xp, awarded: p.awarded, learned: _learned);
  }

  Map<String, Object?> _progressJson(MathProgress p) => p.toSnapshot();

  void _uploadProgress() {
    if (!_pullDone) {
      _pullFromServer(); // 取回还没成功：先取回（成功后会连同本机一起上传），不直接覆盖服务端
      return;
    }
    _uploader?.submit(_progressJson(_localProgress()));
  }

  // MA-43-c：单元 → 课 → 该课掌握步骤。单元页是课列表，题目按课所挂知识点筛选。
  void _openUnit(UnitSpec spec, {int? initialLesson}) {
    LearningLocation.enterUnit('math', '${spec.unitNo}');
    final nav = Navigator.of(context);
    void openUnit() => nav.push(
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: mathAppBar(
            '乐乐学 · 数学',
            actions: [if (spec.tool != null) _toolButton(spec)],
          ),
          body: LessonListPage(
            unitNo: spec.unitNo,
            initialLesson: initialLesson,
            read: _readLessonSource,
            awardedKeys: () => _ledger.awardedKeys,
            openStep: _openLessonStep,
            openChallengeStep: (l, k, s, n) =>
                _openLessonStep(l, k, s, n, dare: true, leaveIsNext: true),
            openChallenge: (l, k, s, finish) {
              // 闯关里「过没过」看这一关的结算成绩：首次答对至少拿 1 星才算过；1～2 题的小关不按比例（见 mathDarePassed）。
              var passed = false;
              _openLessonStep(
                l,
                k,
                s,
                () => finish(passed),
                dare: true,
                leaveIsNext: true,
                onResult: (c, t) => passed = mathDarePassed(c, t),
              );
            },
            onSettled: _markSettled,
            unlockAll: widget.unlockAllLessons,
            readLearn: _readLearnSource,
            learned: () => _learned,
            onLearned: _markLearned,
            wrongIds: (l) => _wrongBook[learnLessonId(l)] ?? const {},
            onRecycle: _openRecycle,
            storyFilm: spec.storyFilm,
            openExam: widget.storage == null ? null : (l) => _openExam(spec, l),
          ),
        ),
      ),
    );
    if (spec.intro != 'island1' || !widget.playIsland1Intro || _introPlayed) {
      openUnit();
      return;
    }
    _introPlayed = true;
    // 过场播完或跳过后关闭过场，进入单元页。
    nav.push(
      MaterialPageRoute(
        builder: (_) => Island1IntroPage(
          onDone: () {
            nav.pop();
            openUnit();
          },
        ),
      ),
    );
  }

  // MA-201：单元测试。组卷评分存储在共通；这里读数学的规则与题库，并处理「回去补学」。
  Future<void> _openExam(UnitSpec spec, MathExamLaunch launch) async {
    final nav = Navigator.of(context);
    final storage = widget.storage;
    if (storage == null) return;
    final read = widget.loadAsset ?? loadMathAsset;
    final loaded = await Future.wait([
      loadMathExamSpec(read),
      loadMathExamBank([launch.unitNo], read, (n) => unitSpecFor(n)?.dataFile),
    ]);
    if (!mounted) return;
    nav.push(
      MaterialPageRoute(
        builder: (ctx) => MathExamFlow(
          unitNo: launch.unitNo,
          title: '${mathUnitLabel(launch.unitNo)} 单元测试',
          spec: loaded[0] as ExamSpec,
          bank: loaded[1] as List<ExamQuestion>,
          userId: widget.userId,
          storage: storage,
          readiness: launch.readiness,
          sync: createMathExamSync(
            storage: storage,
            userId: widget.userId,
            bookId: (loaded[0] as ExamSpec).bookId,
            sessionToken: widget.sessionToken,
            renewToken: widget.renewToken,
            baseUrl: widget.dataPlatformBaseUrl,
          ),
          onStudyLesson: (lessonId) {
            Navigator.of(ctx).pop();
            launch.openLesson(lessonId);
          },
          onExit: () => Navigator.of(ctx).pop(),
        ),
      ),
    );
  }

  // 期中、期末：范围按 spec（期中 midtermUnitIds，期末全册）；就绪＝范围内各课 2★。
  Future<void> _openMidFinal(ExamKind kind) async {
    final nav = Navigator.of(context);
    final storage = widget.storage;
    if (storage == null) return;
    final read = widget.loadAsset ?? loadMathAsset;
    final spec = await loadMathExamSpec(read);
    final scope = kind == ExamKind.midterm ? const ExamScope.midterm() : const ExamScope.final_();
    final unitNos = [
      for (final u in spec.unitsIn(scope)) int.parse(u.unitId.substring(1)),
    ];
    final bank = await loadMathExamBank(unitNos, read, (n) => unitSpecFor(n)?.dataFile);
    final awarded = _ledger.awardedKeys;
    final catalogs = {
      for (final n in unitNos) n: await LessonCatalog.load(n, _readLessonSource),
    };
    final readiness = mathScopeExamReadiness(
      unitNos,
      (n) => (l) => lessonStars(l, awarded, kpsWithItems: catalogs[n]!.kpsWithItems),
      unlockAll: widget.unlockAllLessons,
      hasItemsOfUnit: (n) => (l) => catalogs[n]!.stepsOf(l).isNotEmpty,
    );
    if (!mounted) return;
    await nav.push(
      MaterialPageRoute(
        builder: (ctx) => MathExamFlow(
          scope: scope,
          title: kind == ExamKind.midterm ? '期中考试' : '期末考试',
          spec: spec,
          bank: bank,
          userId: widget.userId,
          storage: storage,
          readiness: readiness,
          sync: createMathExamSync(
            storage: storage,
            userId: widget.userId,
            bookId: spec.bookId,
            sessionToken: widget.sessionToken,
            renewToken: widget.renewToken,
            baseUrl: widget.dataPlatformBaseUrl,
          ),
          onStudyLesson: (lessonId) {
            Navigator.of(ctx).pop();
            for (final n in unitNos) {
              for (final l in lessonsOfUnit(n)) {
                if (learnLessonId(l) == lessonId) {
                  _openUnit(unitSpecFor(n)!);
                  return;
                }
              }
            }
          },
          onExit: () => Navigator.of(ctx).pop(),
        ),
      ),
    );
    if (kind == ExamKind.final_) _loadFinalScore();
  }

  // MA-46-b：学习数据 assets/pep/g3a/learn/unitNN.json；读不到返回 null，课页不显示「学」。
  Future<String?> _readLearnSource(int unitNo) async {
    try {
      final read = widget.loadAsset ?? loadMathAsset;
      final f = unitSpecFor(unitNo)?.learnFile;
      if (f == null) return null;
      return await read(f);
    } catch (_) {
      return null;
    }
  }

  String _posKey(LessonSpec lesson, LessonStepKind kind) =>
      '${learnLessonId(lesson)}|${kind.name}';

  // 练习位置：随时退出下次接着做（A3）；做完一组回 0。
  void _savePosition(String key, int index) {
    if (index <= 0) {
      _positions.remove(key);
    } else {
      _positions[key] = index;
    }
    _posRepo?.save(_positions);
  }

  // 应用挑战分局累计成绩（首次答对数、作答数），编码进同一张位置表：答对×1000＋作答。
  (int, int) _applyCarry(LessonSpec lesson, LessonStepKind kind) {
    final v = _positions['${_posKey(lesson, kind)}|score'] ?? 0;
    return (v ~/ 1000, v % 1000);
  }

  void _saveApplyCarry(String key, int correct, int total) {
    final k = '$key|score';
    if (total <= 0) {
      if (_positions.remove(k) == null) return;
    } else {
      _positions[k] = correct * 1000 + total;
    }
    _posRepo?.save(_positions);
  }

  // 错题本：每题首次作答后记录，答对移出（MA-46-e）。
  void _onItemResult(
    LessonSpec lesson,
    String itemId,
    bool correct, [
    String? kpId,
  ]) {
    final next = recordWrongBook(
      _wrongBook,
      learnLessonId(lesson),
      itemId,
      correct,
      legacyKpId: kpId,
    );
    // MA-191：答错后课页要当场出现「错题回收小关」，故走 setState（原先只改字段，列表不重绘）。
    if (mounted) {
      setState(() => _wrongBook = next);
    } else {
      _wrongBook = next;
    }
    _wrongRepo?.save(next);
  }

  // 错题回收小关：本课仍答错的基础练习题，最多 3 道。
  void _openRecycle(LessonSpec lesson, String observeSource) {
    final wrong = _wrongBook[learnLessonId(lesson)] ?? const <String>{};
    final spec = unitSpecFor(lesson.unitNo);
    final items = recycleItems(
      parseUnit01Items(observeSource, allowedGames: spec?.allowedGames),
      wrong,
      (i) => i.itemId,
      legacyIdOf: (i) => i.kpId,
    );
    if (items.isEmpty) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(
            leading: const MathBackButton(),
            title: const Text('错题回收小关'),
            actions: [
              MathFeedback.forGame(
                gameId: 'recycle',
                unit: lesson.unitNo,
                lesson: lesson.lessonNo,
              ),
            ],
          ),
          body: Unit01Page(
            items: items,
            spec: spec,
            onItemAnswered: (item, ok) =>
                _onItemResult(lesson, item.itemId, ok, item.kpId),
          ),
        ),
      ),
    );
  }

  // MA-187：基础练习、应用挑战结算后记「练/闯」事实，刷新、重启后仍在（与「学」同存）。
  /// 记下这一课最好的一次得星（结算口径 0～3）；只增不减，随「已学/练/闯」事实键保存与上传。
  void _markBestStars(LessonSpec lesson, int stars) {
    if (stars <= 0) return;
    var best = 0;
    for (var s = 3; s >= 1; s--) {
      if (_learned.contains(bestStarsDoneId(lesson, s))) {
        best = s;
        break;
      }
    }
    if (stars > best) _markLearned(bestStarsDoneId(lesson, stars));
  }

  void _markSettled(LessonSpec lesson, {required bool dare}) =>
      _markLearned(dare ? dareDoneId(lesson) : practiceDoneId(lesson));

  void _markLearned(String lessonId) {
    if (_learned.contains(lessonId)) return;
    setState(() => _learned = {..._learned, lessonId});
    _learnRepo?.save(_learned);
    _uploadProgress(); // 已学/练/闯也上传，换浏览器能取回
  }

  // 读取某单元某步骤的全部题目数据（未按课筛选）；该单元没有这种步骤时返回 null。
  Future<String?> _readLessonSource(int unitNo, LessonStepKind kind) async {
    final spec = unitSpecFor(unitNo);
    final read = widget.loadAsset ?? loadMathAsset;
    Future<String> pkg(String path) =>
        rootBundle.loadString(packageAssetPath(path));
    // 步骤数据由目录的 stepFiles 决定；该单元没有这一步时返回 null。
    // 测试可经 loadAsset 按路径注入；否则读包内资源。
    Future<String>? step(String key) {
      final f = spec?.stepFiles[key];
      if (f == null) return null;
      final inject = widget.loadAsset;
      return inject != null ? inject(f) : pkg(f);
    }

    switch (kind) {
      case LessonStepKind.observe:
        if (spec?.dataFile == null) return null;
        if (unitNo == mathUnitManifest.first.unitNo &&
            widget.loadUnit01Source != null) {
          return widget.loadUnit01Source!();
        }
        return read(spec!.dataFile!);
      case LessonStepKind.apply:
        final f = spec?.applyDataFile;
        return f == null ? null : read(f);
      case LessonStepKind.net:
        return step('net');
      case LessonStepKind.length:
        return step('length');
      case LessonStepKind.ruler:
        return step('ruler');
      case LessonStepKind.measure:
        return step('measure');
      case LessonStepKind.expr:
        return step('expr');
      case LessonStepKind.angle:
        return step('angle');
      case LessonStepKind.findAngle:
        return step('findAngle');
      case LessonStepKind.geometry:
        return step('geometry');
      case LessonStepKind.fraction:
        return step('fraction');
      case LessonStepKind.fractionOps:
        return step('fractionOps');
      case LessonStepKind.pairing:
        return step('pairing');
      case LessonStepKind.placeValue:
        return step('placeValue');
      case LessonStepKind.sumPick:
        return step('sumPick');
      case LessonStepKind.tilePlace:
        return step('tilePlace');
      case LessonStepKind.lineClear:
        return step('lineClear');
    }
  }

  // 打开课内一个步骤；[source] 已按本课知识点筛选。经验与等级结算仍走 _onMasteryDrafts。
  Future<void> _openLessonStep(
    LessonSpec lesson,
    LessonStepKind kind,
    String source,
    VoidCallback? openNext, {
    bool dare = false,
    void Function(int firstTryCorrect, int total)? onResult,
    bool leaveIsNext = false,
  }) async {
    final nextName = LessonStepHint.take();
    LearnLesson? learn;
    final rawLearn = await _readLearnSource(lesson.unitNo);
    if (rawLearn != null) learn = parseLearnUnit(rawLearn)[learnLessonId(lesson)];
    if (!mounted) return;
    // 答错回到学习（MA-204 / MA-303）：回到讲这种玩法的「动一动」屏；没有就回本课知识点的方法屏。
    final LearnLesson? lessonLearn = learn;
    final VoidCallback? backToLearn = lessonLearn == null
        ? null
        : () => _openLearnAt(
            lesson,
            lessonLearn,
            lessonLearn.screenForGame(kind.name, lesson.kpIds),
            phase: dare ? 2 : 1,
          );
    Future<String> src() => Future.value(source);
    final Widget body;
    switch (kind) {
      case LessonStepKind.observe:
      case LessonStepKind.apply:
        final read = widget.loadAsset ?? loadMathAsset;
        body = Unit01Loader(
          unitNo: lesson.unitNo,
          lessonNo: lesson.lessonNo,
          applyOnly: kind == LessonStepKind.apply,
          guideOpening: lessonGuideOpening(lesson.unitNo, lesson.lessonNo),
          loadSource: kind == LessonStepKind.observe ? src : null,
          // 应用题文件与题目一样按本课知识点筛选；基础练习步骤不读应用题。
          loadAsset: (f) async =>
              filterItemsByKnowledgePoints(await read(f), lesson.kpIds),
          onMasteryDrafts: _onMasteryDrafts,
          onItemAnswered: (item, ok) =>
              _onItemResult(lesson, item.itemId, ok, item.kpId),
          onSettled: (apply) => _markSettled(lesson, dare: apply),
          initialIndex: _positions[_posKey(lesson, kind)] ?? 0,
          onPositionChanged: (i) => _savePosition(_posKey(lesson, kind), i),
          // 应用挑战分局：前面各局累计成绩随续做位置一起存，退出再进不丢星。
          initialApplyCorrect: _applyCarry(lesson, kind).$1,
          initialApplyTotal: _applyCarry(lesson, kind).$2,
          onApplyCarryChanged: (c, t) =>
              _saveApplyCarry(_posKey(lesson, kind), c, t),
          learnLesson: learn,
          onBackToLearn: learn == null
              ? null
              : (screen) =>
                    _openLearnAt(lesson, learn!, screen, phase: dare ? 2 : 1),
          onLessonSummary: _registerReviews,
        );
      case LessonStepKind.net:
        body = NetPracticeLoader(
          loadSource: src,
          onBackToLearn: backToLearn,
          onMasteryDrafts: _onMasteryDrafts,
        );
      case LessonStepKind.length:
        body = LengthPracticeLoader(
          loadSource: src,
          onBackToLearn: backToLearn,
          onMasteryDrafts: _onMasteryDrafts,
        );
      case LessonStepKind.ruler:
        body = RulerPracticeLoader(
          loadSource: src,
          onBackToLearn: backToLearn,
          onMasteryDrafts: _onMasteryDrafts,
        );
      case LessonStepKind.measure:
        body = MassPracticeLoader(
          loadSource: src,
          onBackToLearn: backToLearn,
          onMasteryDrafts: _onMasteryDrafts,
        );
      case LessonStepKind.expr:
        body = ExprPracticeLoader(
          loadSource: src,
          onBackToLearn: backToLearn,
          onMasteryDrafts: _onMasteryDrafts,
        );
      case LessonStepKind.fraction:
        body = FractionPracticeLoader(
          loadSource: src,
          onBackToLearn: backToLearn,
          onMasteryDrafts: _onMasteryDrafts,
        );
      case LessonStepKind.fractionOps:
        body = FractionOpsPracticeLoader(
          loadSource: src,
          onBackToLearn: backToLearn,
          onMasteryDrafts: _onMasteryDrafts,
        );
      case LessonStepKind.pairing:
        body = PairingPracticeLoader(
          loadSource: src,
          onBackToLearn: backToLearn,
          onMasteryDrafts: _onMasteryDrafts,
        );
      case LessonStepKind.findAngle:
        body = FindAnglePracticeLoader(
          loadSource: src,
          onBackToLearn: backToLearn,
          onMasteryDrafts: _onMasteryDrafts,
        );
      case LessonStepKind.geometry:
        body = GeometryPracticeLoader(
          loadSource: src,
          onBackToLearn: backToLearn,
          onMasteryDrafts: _onMasteryDrafts,
        );
      case LessonStepKind.angle:
        body = AnglePracticeLoader(
          loadSource: src,
          onBackToLearn: backToLearn,
          onMasteryDrafts: _onMasteryDrafts,
        );
      case LessonStepKind.placeValue:
        body = PlaceValuePracticeLoader(
          loadSource: src,
          onBackToLearn: backToLearn,
          onMasteryDrafts: _onMasteryDrafts,
        );
      case LessonStepKind.sumPick:
        body = SumPickPracticeLoader(
          loadSource: src,
          onBackToLearn: backToLearn,
          onMasteryDrafts: _onMasteryDrafts,
        );
      case LessonStepKind.tilePlace:
        body = TilePracticeLoader(
          loadSource: src,
          onBackToLearn: backToLearn,
          onMasteryDrafts: _onMasteryDrafts,
        );
      case LessonStepKind.lineClear:
        body = LineClearPracticeLoader(
          loadSource: src,
          onBackToLearn: backToLearn,
          onMasteryDrafts: _onMasteryDrafts,
        );
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PracticeShell(
          title: kind.label,
          gameId: kind.name,
          unitNo: lesson.unitNo,
          lessonNo: lesson.lessonNo,
          phase: dare ? 2 : 1,
          body: MathStepFlow(
            isLast: openNext == null,
            nextName: nextName,
            dare: dare,
            onResult: (c, t) {
              if (t > 0) {
                _markBestStars(
                  lesson,
                  mathDareStarsOverride(
                        dare: dare,
                        firstTryCorrect: c,
                        total: t,
                      ) ??
                      settlementStars(c, t),
                );
              }
              onResult?.call(c, t);
            },
            leaveIsNext: leaveIsNext,
            onSettled:
                kind == LessonStepKind.observe || kind == LessonStepKind.apply
                ? null
                : () => _markLearned(stepDoneId(lesson, kind)),
            onNext: () {
              final nav = Navigator.of(context);
              nav.pop();
              if (openNext != null) openNext();
            },
            child: body,
          ),
          learn: _readLearnLesson(lesson),
          onLearned: () => _markLearned(learnLessonId(lesson)),
        ),
      ),
    );
  }

  // 课末小结：已掌握的点登记 1/3/7/15 天后复习（MA-208）；同一点重复登记不重置进度。
  void _registerReviews(LessonSummary summary) {
    _reviews = summary.reviewsToRegister(
      scheduler: DefaultSpacedReviewScheduler(),
      existing: _reviews,
      today: DateTime.now(),
    );
    _reviewRepo?.save(_reviews);
  }

  // 打开学习页并跳到指定屏（答错回讲解）。
  // [phase] 来自练习（1）或闯（2）时，学页多一个「回到刚才那题」，步骤条保持原状态。
  void _openLearnAt(
    LessonSpec lesson,
    LearnLesson learn,
    int screen, {
    int? phase,
  }) => Navigator.of(context).push(
    MaterialPageRoute(
      builder: (ctx) => LearnPage(
        title: '学：${lesson.name}',
        lesson: learn,
        jumpTo: screen,
        phase: phase ?? 0,
        onBackToQuestion: phase == null
            ? null
            : () => Navigator.of(ctx).maybePop(),
        goal: lessonGoal(lesson.unitNo, lesson.lessonNo),
        onLearned: () => _markLearned(learnLessonId(lesson)),
      ),
    ),
  );

  // 本课学习数据；没有或损坏时返回 null（练习页不显示「回到学习」）。
  Future<LearnLesson?> _readLearnLesson(LessonSpec lesson) async {
    final raw = await _readLearnSource(lesson.unitNo);
    if (raw == null) return null;
    return parseLearnUnit(raw)[learnLessonId(lesson)];
  }

  // MA-66：单元自己的缩略图；缺图用学科主插画。
  String? _unitThumb(UnitSpec u) =>
      u.thumbFile ?? MathCatalogRegistry.current.subjectArt;

  // MA-40-a：关卡内的工具入口；未开放时提示升级条件，不进入。
  Widget _toolButton(UnitSpec spec) {
    const table = ToolUnlockTable();
    final tool = spec.tool!;
    final st = table.statusFor(spec.unitNo, _ledger.level);
    final open = st == null || st.unlocked;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ActionChip(
        key: Key('tool-button-${spec.unitNo}'),
        tooltip: open ? tool.name : st.lockedHint,
        avatar: Icon(open ? Icons.handyman : Icons.lock, size: 16),
        label: const Text('学习工具'),
        visualDensity: VisualDensity.compact,
        onPressed: () {
          final cur = table.statusFor(spec.unitNo, _ledger.level);
          if (cur != null && !cur.unlocked) {
            ScaffoldMessenger.maybeOf(context)?.showSnackBar(
              mathToast(
                '${tool.name}：${cur.lockedHint}',
                key: const Key('tool-locked-toast'),
              ),
            );
            return;
          }
          Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => ToolPage(tool: tool)));
        },
      ),
    );
  }

  // 特效 A：获得经验飘字，盖在当前页面上，不拦截操作，约 1.5 秒后移除。
  void _showXpGain(int gained) {
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;
    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) =>
          XpGainEffect(gained: gained, onDone: () => entry.remove()),
    );
    overlay.insert(entry);
  }

  // 特效 B：升级（约 4 秒，可跳过），压在当前页面之上，结束后回到原页面。
  void _showLevelUp(int level, {bool thenUnlock2 = false}) {
    final nav = Navigator.maybeOf(context, rootNavigator: true);
    if (nav == null) return;
    nav.push(
      MaterialPageRoute(
        builder: (_) => LevelUpPage(
          level: level,
          onDone: () {
            nav.pop();
            if (thenUnlock2) _showIsland2Unlock(nav);
          },
        ),
      ),
    );
  }

  // MA-10-c：升级特效结束后播放第 2 岛解锁过场，结束回到入口页（按钮已为可点击态）。
  void _showIsland2Unlock(NavigatorState nav) {
    nav.push(
      MaterialPageRoute(
        builder: (_) => Island2UnlockPage(
          neededLevel: _unlocks.levelFor(2),
          onDone: () => nav.pop(),
        ),
      ),
    );
  }

  // 岛屿解锁门槛（占位，见 unlock/island_unlock.dart）。
  static const _unlocks = IslandUnlockTable();

  // 已开放且有题目数据的岛直接进入关卡（MA-22 二：第 2 岛按数据解锁并可进入）；
  // 未开放时显示锁定页（升到 N 级开放）。
  /// 首页「继续学」带来的位置：直接打开该单元、该课；没有这一单元或未开放就留在数学首页。
  void _applyResume() {
    if (!mounted) return;
    final t = ResumeRequest.take('math');
    if (t == null) return;
    final u = unitSpecFor(t.unitNo);
    if (u == null || !u.hasData) return;
    if (u.unitNo != mathUnitManifest.first.unitNo &&
        !_unlocks.isUnlocked(u.unitNo, _ledger.level)) {
      return;
    }
    _openUnit(u, initialLesson: t.lessonNo);
  }

  void _openIsland(UnitSpec u) {
    if (_unlocks.isUnlocked(u.unitNo, _ledger.level) && u.hasData) {
      _openUnit(u);
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => IslandEntryPage(
          island: mathIslands.firstWhere((i) => i.number == u.unitNo),
          level: _ledger.level,
          table: _unlocks,
        ),
      ),
    );
  }

  void _onMasteryDrafts(List<MasteryDraft> drafts) {
    _publisher?.enqueue(drafts);
    _publisher?.flush();
    final before = _unlocks.unlockedAt(_ledger.level);
    final levelBefore = _ledger.level;
    var gained = 0;
    setState(() => gained = _ledger.award(drafts));
    if (gained > 0) {
      _repo?.save(_ledger);
      _uploadProgress();
    }
    if (gained > 0) _showXpGain(gained);
    // 等级只增不减，新开放的岛只提示一次。
    final opened = _unlocks
        .unlockedAt(_ledger.level)
        .difference(before)
        .where((n) => n != 1);
    final unlock2 = widget.playIsland2Unlock && opened.contains(2);
    if (_ledger.level > levelBefore) {
      _showLevelUp(_ledger.level, thenUnlock2: unlock2);
    } else if (unlock2) {
      final nav = Navigator.maybeOf(context, rootNavigator: true);
      if (nav != null) _showIsland2Unlock(nav);
    }
    if (opened.isNotEmpty) {
      final names = mathIslands
          .where((i) => opened.contains(i.number))
          .map((i) => '${mathUnitLabel(i.number)} ${i.name}')
          .join('、');
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        mathToast('新单元已开放：$names', key: const Key('island-opened-toast')),
      );
    }
  }

  /// 横幅上的「当前单元」：第一个已开放且还有未学课的单元（MA-132）；
  /// 全部学完或没有课表数据时落在已开放的最后一个单元（至少第 1 单元）。
  UnitSpec _currentUnit() {
    final firstNo = mathUnitManifest.first.unitNo;
    var last = mathUnitManifest.first;
    for (final u in mathUnitManifest) {
      if (u.unitNo != firstNo &&
          !_unlocks.isUnlocked(u.unitNo, _ledger.level)) {
        continue;
      }
      last = u;
      final lessons = lessonsOfUnit(u.unitNo);
      if (lessons.any((l) => !_learned.contains(learnLessonId(l)))) return u;
    }
    return last;
  }

  void _openContinue() {
    final u = _currentUnit();
    u.unitNo == mathUnitManifest.first.unitNo ? _openUnit(u) : _openIsland(u);
  }

  /// 本册课数（含综合与实践拓展课，共 40 课）与已完成课数（学完且练到 1★）。
  int get _totalLessons =>
      [for (final u in mathUnitManifest) ...lessonsOfUnit(u.unitNo)].length;

  int get _learnedLessons =>
      [for (final u in mathUnitManifest) ...lessonsOfUnit(u.unitNo)]
          .where(_lessonDone)
          .length;

  /// 数学横幅上的深色字（在浅薄荷底与白色底衬上 ≥ 4.5:1，实测约 11:1）。
  static const Color _bannerInk = Color(0xFF0F3D2E);

  /// 场景横幅：数学横幅图 + 视视拿笔；没有图时退回数学主题色渐变 + 乐乐。
  Widget _banner() {
    final cur = _currentUnit();
    // 横幅只讲本单元：「已完成 N / M 课」按本单元算；全册进度只留右侧圆环。
    final total = lessonsOfUnit(cur.unitNo).length;
    final done = _doneIn(cur.unitNo);
    // 窄屏标题压在图上：取图左侧的纯色墙面（黑板在右、被卡片遮住的部分不露在字后面）；
    // 宽屏标题在右侧文字区，图靠右露出黑板、书架。
    final wide = MediaQuery.sizeOf(context).width >= 700;
    // 背景用本单元的场景图（与目录小图一致）；没有登记才退回数学通用横幅。
    final align = wide ? Alignment.centerRight : Alignment.centerLeft;
    final bg =
        SceneAssets.unit('math', cur.unitNo, alignment: align) ??
        SceneAssets.banner('math', alignment: align);
    final ink = bg == null ? Colors.white : _bannerInk;
    return SceneBanner(
      key: const Key('math-banner'),
      minHeight: 220,
      colors: LxColors.gradientOf('math'),
      title: cur.displayTitle,
      subtitle: total > 0 ? '已完成 $done / $total 课' : null,
      // 横幅图底色偏浅（薄荷绿），标题用深色字并加浅色底衬（对比度 ≥ 4.5）。
      background: bg,
      textBackdrop: bg == null ? null : const Color(0xCCFFFFFF),
      titleColor: ink,
      subtitleColor: ink,
      character:
          SceneAssets.character('shishi_pencil') ??
          const Mascot(MascotPose.cheer, size: 200),
      characterSize: 176,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (total > 0) ...[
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
                      widthFactor: (done / total).clamp(0.0, 1.0),
                      child: Container(height: 10, color: ink),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
            ],
            Align(
              alignment: Alignment.centerLeft,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 360),
                child: LxButton.secondary(
                  key: const Key('math-continue'),
                  label: done > 0 || _learned.isNotEmpty ? '继续学习' : '开始学习',
                  onPressed: _openContinue,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 右侧进度卡：全册进度环 + 等级经验 + 当前单元各课（对勾＝已完成）。
  Widget _progressCard() {
    final total = _totalLessons;
    final done = _learnedLessons;
    final cur = _currentUnit();
    final lessons = lessonsOfUnit(cur.unitNo);
    final color = LxColors.subjectColor('math');
    return LxCard(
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
                trackColor: LxColors.subjectTint('math'),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '等级 ${_ledger.level}｜经验 ${_ledger.xp}',
                      key: const Key('math-level'),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: LxColors.text,
                      ),
                    ),
                    const SizedBox(height: 8),
                    XpBar(
                      progress: xpProgress(
                        _ledger.xp,
                        _ledger.config.xpPerLevel,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (lessons.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              '${mathUnitLabel(cur.unitNo)} · ${lessons.length} 课',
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
                        l.name,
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

  String? _unitDoneText(int unitNo) {
    final total = lessonsOfUnit(unitNo).length;
    return total == 0 ? null : '已完成 ${_doneIn(unitNo)} / $total 课';
  }

  Widget _unitCatalog() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const Padding(
        padding: EdgeInsets.only(bottom: 6),
        child: Text(
          '单元目录',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: LxColors.text,
          ),
        ),
      ),
      MathEntryCard(
        key: const Key('math-unit01'),
        leading: Icons.menu_book,
        thumb: _unitThumb(mathUnitManifest.first),
        thumbFallback: MathCatalogRegistry.current.subjectArt,
        sceneUnit: 1,
        title: unitSpecFor(1)!.displayTitle,
        subtitle: _unitDoneText(1),
        onTap: () => _openUnit(unitSpecFor(1)!),
      ),
      for (final u in mathUnitManifest.where(
        (u) => u.unitNo != mathUnitManifest.first.unitNo,
      ))
        MathEntryCard(
          key: Key('math-island-${u.unitNo}'),
          leading: _unlocks.isUnlocked(u.unitNo, _ledger.level)
              ? Icons.menu_book
              : Icons.lock,
          thumb: _unitThumb(u),
          thumbFallback: MathCatalogRegistry.current.subjectArt,
          sceneUnit: u.unitNo,
          locked: !_unlocks.isUnlocked(u.unitNo, _ledger.level),
          // 已开放的单元写标题 +「已完成 N / M 课」（不写知识点数、不给孩子看题量）；未开放的写升级条件。
          title: _unlocks.isUnlocked(u.unitNo, _ledger.level)
              ? u.displayTitle
              : '${mathUnitLabel(u.unitNo)} ${u.title}',
          subtitle: _unlocks.isUnlocked(u.unitNo, _ledger.level)
              ? _unitDoneText(u.unitNo)
              : '升到 ${_unlocks.levelFor(u.unitNo)} 级开放',
          onTap: () => _openIsland(u),
        ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final onExit = widget.onExit;
    return Scaffold(
      appBar: AppBar(
        title: const Text('乐乐学·数学'),
        leading: IconButton(
          key: const Key('math-exit'),
          tooltip: UxLabels.back,
          icon: const Icon(Icons.arrow_back),
          onPressed: onExit,
        ),
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          // 版心分档：1000–1599 为 1200，≥1600 为 1580 且文字 ×1.15（LxTheme）。
          constraints: BoxConstraints(
            maxWidth: LxTheme.contentWidthFor(
              MediaQuery.sizeOf(context).width,
              narrow: double.infinity,
            ).clamp(0, 1580).toDouble(),
          ),
          child: LxTheme.ultraScaled(
            context,
            ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _banner(),
                const SizedBox(height: 16),
                if (mathMidFinalEnabled && widget.storage != null && _volumeDone)
                  _volumeDoneCard(),
                // 宽屏：左单元目录、右进度；窄屏：目录在上，进度卡排在目录后面。
                TwoColumnLayout(
                  sideOnTopWhenNarrow: false,
                  gap: 20,
                  main: _unitCatalog(),
                  side: _progressCard(),
                ),
                if (mathMidFinalEnabled && widget.storage != null) ...[
                  const SizedBox(height: 12),
                  MathEntryCard(
                    key: const Key('math-midterm-exam'),
                    leading: Icons.edit_note,
                    title: '期中考试',
                    subtitle: '前半册学完后来考一考',
                    onTap: () => _openMidFinal(ExamKind.midterm),
                  ),
                  MathEntryCard(
                    key: const Key('math-final-exam'),
                    leading: Icons.emoji_events,
                    title: '期末考试',
                    subtitle: '整册学完后来考一考',
                    onTap: () => _openMidFinal(ExamKind.final_),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
