import 'package:lelexue_physics/core/physics_assets.dart'
    show PhysicsAssetBundle;
import 'package:material_ui/material_ui.dart';
import 'package:shared/audio/audio_failure.dart';
import 'package:shared/core/user_id.dart';
import 'package:shared/feedback/feedback.dart';
import 'package:shared/identity/local_data_eraser.dart';
import 'package:shared/progress/persistent_progress_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared/widgets/ui_kit.dart';
import 'package:shared/widgets/lx_ui.dart';
import 'package:shared/widgets/mascot.dart';
import 'package:shared/widgets/scene_layout.dart';
import 'package:shared/widgets/scene_assets.dart';

import 'package:shared/daily_task/daily_task.dart';
import 'package:shared/core/subject_code.dart';
import 'package:shared/growth/growth_summary.dart';
import 'package:shared/growth/learned_overview.dart';

import 'auth.dart';
import 'demo_progress.dart';
import 'feedback_audio.dart';
import 'feedback_admin_page.dart' show FeedbackAdminEntryPage;
import 'feedback_wiring.dart';
import 'growth_learned.dart';
import 'daily_task_card.dart';
import 'edition_nav.dart';
import 'edition_pages.dart';
import 'edition_store.dart';
import 'growth_page.dart';
import 'growth_wiring.dart';
import 'identity.dart';
import 'login_widgets.dart';
import 'session_store.dart';
import 'registry.dart';

/// 身份服务地址，构建时用 `--dart-define=IDENTITY_BASE_URL=...` 覆盖。
const _identityBaseUrl = String.fromEnvironment(
  'IDENTITY_BASE_URL',
  defaultValue: '/api/identity',
);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // hub 里物理资源只在包路径下：直接包路径优先，不再先探测一次不存在的 assets/editions.json（404）。
  PhysicsAssetBundle.preferPackaged();
  // S-47-a：注入持久化进度存储，学科入口经 ProgressStorageHolder.current 读取，重启不清空。
  await installPersistentProgressStorage();
  // 仅演示构建（--dart-define=HUB_DEMO_PROGRESS=true）：给数学页写入演示进度；正式构建不传即无影响。
  if (hubDemoProgress) {
    final demoUser = currentDevUserId()?.value;
    if (demoUser != null) await seedDemoMathProgress(demoUser);
  }
  // S-61-a：读五科名称表、已上线总数，并组成待复习数来源；某科读不到只让该科缺席。
  final growth = await loadGrowthWiring();
  // S-73-b：安装对错反馈音效的进程级默认实例，各科 AnswerFeedback 自动使用。
  FeedbackSound.instance = FeedbackSound(
    settings: await FeedbackSettings.load(),
    backend: AudioplayersFeedbackBackend(),
  );
  final prefs = await SharedPreferences.getInstance();
  final auth = AuthController(
    HttpAuthClient(baseUrl: _identityBaseUrl),
    store: platformSessionStore(prefs),
    // S-74-b：账号数据被删除后，下次启动清除本机该用户的数据并提示。
    eraseLocalData: (userId) => LocalDataEraser(prefs).eraseUser(userId),
  );
  // 决定 0084：刷新或重开后用已保存令牌恢复登录。
  await auth.restore();
  // 五科的「报告问题」「评价」此前用的是假客户端（显示已收到但没发出）：换成真实的身份服务客户端。
  installFeedbackClients(buildFeedbackClient(auth, _identityBaseUrl));
  WidgetsBinding.instance.addObserver(_TabSync(auth));
  runApp(
    HubApp(
      growthCatalog: growth.catalog,
      growthReviewDue: growth.reviewDue,
      auth: auth,
      editionMemory: SyncedEditionMemory(
        PrefsEditionMemory(prefs),
        ProgressStorageHolder.current,
      ),
    ),
  );
}

/// 标签页重新可见或获得焦点时，从存储同步别的标签页换发的令牌（S-81-k）。
class _TabSync with WidgetsBindingObserver {
  _TabSync(this.auth);
  final AuthController auth;
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) auth.syncFromStore();
  }
}

class HubApp extends StatelessWidget {
  HubApp({
    super.key,
    required this.auth,
    EditionMemory? editionMemory,
    this.catalogLoader = loadEditionCatalogFromAssets,
    this.volumeLabelLoader = loadVolumeLabelFromAssets,
    this.growthSource,
    this.growthStudents,
    this.growthLearnedProviders,
    this.growthCatalog = const GrowthCatalog(),
    this.growthReviewDue,
  }) : editionMemory = editionMemory ?? InMemoryEditionMemory();

  final AuthController auth;

  /// 版本、年级、册的选择记忆（本地）；默认进程内。
  final EditionMemory editionMemory;

  /// 读各科 editions.json 的方式；测试可替换。
  final EditionCatalogLoader catalogLoader;

  /// 首页学科卡的版本册次读取方式；测试可替换。
  final Future<String?> Function(SubjectModule) volumeLabelLoader;

  /// 成长一页的数据源；null 时用数据平台 HTTP 源（S-51-b）。
  final MasterySummarySource? growthSource;
  final LinkedStudentsSource? growthStudents;

  /// 成长页「学会了」来源；测试可替换，默认用四科本机进度。
  final List<LearnedOverviewProvider>? growthLearnedProviders;
  final GrowthCatalog growthCatalog;
  final ReviewDueSource? growthReviewDue;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      scaffoldMessengerKey: AudioFailureReporter.messengerKey,
      title: '乐乐学',
      theme: UiTokens.theme(),
      initialRoute: '/',
      onGenerateRoute: (settings) {
        final name = settings.name ?? '/';
        if (name == '/') {
          return MaterialPageRoute(
            settings: settings,
            builder: (_) => HubHomePage(
              auth: auth,
              // S-81-l：学科卡进度与成长页同源（服务端掌握度汇总 + 各科已上线总数）。
              growthSource:
                  growthSource ??
                  (hubDemoProgress
                      ? DemoMasterySource(growthCatalog.names)
                      : HttpMasterySummarySource(
                          baseUrl: dataPlatformBaseUrl,
                          tokenProvider: () => auth.session?.sessionToken,
                        )),
              growthCatalog: growthCatalog,
              volumeLabelLoader: volumeLabelLoader,
            ),
          );
        }
        if (name == '/admin/feedback') {
          // 运营审核入口：没有任何界面链接到这里，运营直接输地址并输入令牌。
          return MaterialPageRoute(
            settings: settings,
            builder: (_) => const FeedbackAdminEntryPage(baseUrl: _identityBaseUrl),
          );
        }
        if (name == '/growth') {
          return MaterialPageRoute(
            settings: settings,
            builder: (_) => GrowthPage(
              auth: auth,
              // 数学、语文、物理、化学没有掌握度上报：用本机已有的进度显示「学会了几个、哪些再玩一次更牢」。
              learnedProviders: growthLearnedProviders ??
                  defaultLearnedProviders(auth.userId?.value),
              catalog: growthCatalog,
              reviewDue: growthReviewDue,
              students:
                  growthStudents ??
                  HttpLinkedStudentsSource(
                    baseUrl: _identityBaseUrl,
                    tokenProvider: () => auth.session?.sessionToken,
                    renewToken: auth.renewToken,
                  ),
              source:
                  growthSource ??
                  HttpMasterySummarySource(
                    baseUrl: dataPlatformBaseUrl,
                    tokenProvider: () => auth.session?.sessionToken,
                    renewToken: auth.renewToken,
                  ),
            ),
          );
        }
        final match = RegExp(r'^/subjects/([a-z]+)$').firstMatch(name);
        if (match != null) {
          final module = findSubject(match.group(1)!);
          if (module != null) {
            return MaterialPageRoute(
              settings: settings,
              builder: (_) => SubjectEntryPage(
                module: module,
                auth: auth,
                memory: editionMemory,
                catalogLoader: catalogLoader,
                // 「今日小任务」直达：arguments 带 edition、volume，不走逐层选择。
                taskEdition: _arg(settings, 'edition'),
                taskVolume: _arg(settings, 'volume'),
              ),
            );
          }
        }
        return MaterialPageRoute(
          settings: settings,
          builder: (ctx) => Scaffold(
            body: LxEmptyState(
              message: '页面不存在',
              illustration: const Mascot(MascotPose.lost, size: 160),
              actionLabel: '回首页',
              onAction: () =>
                  Navigator.of(ctx).pushNamedAndRemoveUntil('/', (r) => false),
            ),
          ),
        );
      },
    );
  }
}

String? _arg(RouteSettings settings, String key) {
  final a = settings.arguments;
  if (a is Map && a[key] is String) return a[key] as String;
  return null;
}

/// 入口页：顶栏账号区 + 今日任务卡 + 五张学科卡片（契约第 1 节、daily-task.md）。
class HubHomePage extends StatefulWidget {
  const HubHomePage({
    super.key,
    required this.auth,
    this.taskController,
    this.growthSource,
    this.growthCatalog = const GrowthCatalog(),
    this.volumeLabelLoader = loadVolumeLabelFromAssets,
  });

  final AuthController auth;

  /// 读各科版本册次（学科卡显示）；测试可替换。
  final Future<String?> Function(SubjectModule) volumeLabelLoader;

  /// 学科卡进度来源；null 时所有卡显示「还没开始」。
  final MasterySummarySource? growthSource;
  final GrowthCatalog growthCatalog;

  /// 测试可注入；默认用注册表与本机进度存储。
  final DailyTaskController? taskController;

  @override
  State<HubHomePage> createState() => _HubHomePageState();
}

class _HubHomePageState extends State<HubHomePage> {
  late final DailyTaskController _tasks =
      widget.taskController ??
      DailyTaskController(
        modules: subjectRegistry,
        storage: ProgressStorageHolder.current,
      );

  /// 各科已学课数（已有名称的知识点）；读不到时为空，卡片显示「还没开始」。
  Map<SubjectCode, int> _learned = const {};

  /// 成长卡数据：只来自成长汇总（星星=各已学知识点最高星数之和，
  /// 已掌握=达到 3 星的知识点数）；读不到为 null，成长卡显示空状态。
  int? _stars;
  int? _mastered;

  /// 各科星星数与已掌握（3 星）知识点数；同样只来自成长汇总。
  Map<SubjectCode, int> _starsBy = const {};
  Map<SubjectCode, int> _masteredBy = const {};
  String? _progressUser;

  /// 各科「最后学到的一课」所在单元序号；没有记录或取不到为空（卡片退回第一单元）。
  Map<SubjectCode, int> _lastUnit = const {};

  /// 各科版本册次，如「人教版 三年级上册」；editions.json 读不到的科缺席（卡片省略）。
  Map<SubjectCode, String> _volumeLabels = const {};
  final GlobalKey _gridKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    widget.auth.addListener(_refreshTasks);
    _refreshTasks();
    _loadVolumeLabels();
  }

  Future<void> _loadVolumeLabels() async {
    final out = <SubjectCode, String>{};
    await Future.wait([
      for (final m in subjectRegistry)
        () async {
          try {
            final label = await widget.volumeLabelLoader(m);
            if (label != null && label.isNotEmpty) out[m.code] = label;
          } catch (_) {}
        }(),
    ]);
    if (mounted && out.isNotEmpty) setState(() => _volumeLabels = out);
  }

  static final RegExp _unitOfKp = RegExp(r'\.u(\d+)\.');

  /// 进度里最后学到的一课所在单元：取 achievedAt 最晚的知识点编号里的 uNN。
  static int? _unitOfLatest(List<LearnedPoint> learned) {
    LearnedPoint? last;
    for (final p in learned) {
      if (_unitOfKp.hasMatch(p.knowledgePointId) &&
          (last == null || p.achievedAt.isAfter(last.achievedAt))) {
        last = p;
      }
    }
    if (last == null) return null;
    return int.parse(_unitOfKp.firstMatch(last.knowledgePointId)!.group(1)!);
  }

  Future<void> _refreshProgress() async {
    final src = widget.growthSource;
    // 开发模式（HUB_DEV_USER_ID）没有登录会话，用开发用户读进度，与今日任务一致。
    final userId = (widget.auth.userId ?? currentDevUserId())?.value;
    _progressUser = userId;
    if (src == null || userId == null) {
      if (_learned.isNotEmpty || _stars != null) {
        setState(() {
          _learned = const {};
          _stars = null;
          _mastered = null;
          _starsBy = const {};
          _masteredBy = const {};
          _lastUnit = const {};
        });
      }
      return;
    }
    var learned = <SubjectCode, int>{};
    int? stars;
    int? mastered;
    var starsBy = <SubjectCode, int>{};
    var masteredBy = <SubjectCode, int>{};
    var lastUnit = <SubjectCode, int>{};
    try {
      final records = await src.fetch(userId);
      if (!mounted || _progressUser != userId) return;
      final summary = GrowthSummary.build(
        records: records,
        names: widget.growthCatalog.names,
        totalOnline: widget.growthCatalog.totalOnline,
        now: DateTime.now().toUtc(),
      );
      learned = {for (final s in summary.subjects) s.subject: s.learnedCount};
      final points = [for (final s in summary.subjects) ...s.learned];
      stars = points.fold<int>(0, (a, p) => a + p.level.clamp(1, 3));
      mastered = points.where((p) => p.level >= 3).length;
      for (final sub in summary.subjects) {
        starsBy[sub.subject] =
            sub.learned.fold<int>(0, (a, p) => a + p.level.clamp(1, 3));
        masteredBy[sub.subject] = sub.learned.where((p) => p.level >= 3).length;
        final u = _unitOfLatest(sub.learned);
        if (u != null) lastUnit[sub.subject] = u;
      }
    } catch (_) {
      // 进度只是展示，读取失败不阻塞首页；服务端读不到时仍可用本机进度补上。
    }
    // 学科本机已开始学的知识点数（S-81-m）：取两者较大值，读不到就只用服务端数。
    for (final e in widget.growthCatalog.localStarted.entries) {
      try {
        final local = await e.value(userId);
        if (!mounted || _progressUser != userId) return;
        if (local > (learned[e.key] ?? 0)) learned[e.key] = local;
      } catch (_) {}
    }
    if (!mounted || _progressUser != userId) return;
    if (learned.isNotEmpty || _learned.isNotEmpty || stars != null) {
      setState(() {
        _learned = learned;
        _stars = stars;
        _mastered = mastered;
        _starsBy = starsBy;
        _masteredBy = masteredBy;
        _lastUnit = lastUnit;
      });
    }
  }

  @override
  void dispose() {
    widget.auth.removeListener(_refreshTasks);
    if (widget.taskController == null) _tasks.dispose();
    super.dispose();
  }

  void _refreshTasks() {
    _refreshProgress();
    _tasks.refresh(widget.auth.userId ?? currentDevUserId(), widget.auth.stage);
  }

  void _startTask(DailyTaskOffer offer) {
    final module = findSubject(offer.subject.wireName);
    final userId = widget.auth.userId ?? currentDevUserId();
    if (module == null || userId == null) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (ctx) =>
            module.build(
              userId: userId,
              stage: widget.auth.stage,
              onExit: () => Navigator.of(ctx).popUntil((r) => r.isFirst),
              initialTaskKey: offer.taskKey,
              onTaskGroupDone: _tasks.onGroupDone,
            ) ??
            ComingSoonView(
              title: module.displayName,
              onHome: () => Navigator.of(ctx).popUntil((r) => r.isFirst),
            ),
      ),
    );
  }

  /// 问候分两段：标题（手机一行放得下）+ 副标题。
  (String, String) _greeting() {
    final h = DateTime.now().hour;
    if (h < 11) return ('早上好', '今天也来学一点吧');
    if (h < 18) return ('下午好', '来学一点吧');
    return ('晚上好', '学一点就休息吧');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: LxColors.background,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final wide = width >= UiTokens.desktopBreakpoint;
            return UiContentFrame(
              child: ListenableBuilder(
                listenable: _tasks,
                // 首页是固定的几块内容（五张卡），不需要懒加载，整页一次排好。
                builder: (context, _) => SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    8,
                    16,
                    width >= UiTokens.desktopBreakpoint ? 40 : 24,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _topBar(context),
                      const SizedBox(height: 12),
                      TwoColumnLayout(
                        sideOnTopWhenNarrow: false,
                        main: _greetingBanner(context, wide),
                        side: _growthCard(context, wide),
                      ),
                      const SizedBox(height: 24),
                      const Padding(
                        padding: EdgeInsets.only(bottom: 12),
                        child: Text(
                          '我的科目',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: LxColors.text,
                          ),
                        ),
                      ),
                      KeyedSubtree(
                        key: _gridKey,
                        child: _subjectGrid(context, width),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  /// §5.1-1 顶栏：左标志（吉祥物头像 + 字标），右「成长」「我」图标钮。
  Widget _topBar(BuildContext context) => Row(
    children: [
      const Expanded(
        child: Align(
          alignment: Alignment.centerLeft,
          child: LelexueLogo(height: 40),
        ),
      ),
      LxIconButton(
        icon: Icons.emoji_events_outlined,
        tooltip: '我的成长',
        onPressed: () => Navigator.of(context).pushNamed('/growth'),
      ),
      HubAccountActions(auth: widget.auth),
    ],
  );

  /// §5.1-2 问候横幅：共用 [SceneBanner]（首页横幅图 + 乐乐挥手；无图退回暖橙渐变 + 乐乐），内嵌今日小任务。
  Widget _greetingBanner(BuildContext context, bool wide) {
    final loggedOut = _tasks.view == DailyTaskView.loggedOut;
    final (title, sub) = _greeting();
    return SceneBanner(
      titleKey: const Key('hub-greeting'),
      minHeight: wide ? 320 : 0,
      title: title,
      subtitle: sub,
      // 首页背景图（太阳在左上、校舍在右）：窄屏高而窄，裁图靠右保住校舍；宽屏居中偏上保住太阳。
      background: SceneAssets.banner(
        'home',
        alignment: wide ? const Alignment(0, -0.35) : const Alignment(0.85, 0),
      ),
      textBackdrop: const Color(0xC7FFFFFF),
      character:
          SceneAssets.character('lele_wave') ??
          Mascot(
            loggedOut ? MascotPose.hello : MascotPose.cheer,
            size: 200,
          ),
      characterSize: 200,
      child: _tasks.view == DailyTaskView.hidden
          ? _pickSubjectCard()
          : DailyTaskCard(
              controller: _tasks,
              onLogin: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => SubjectLoginPage(
                    auth: widget.auth,
                    subjectName: '乐乐学',
                    closeOnSuccess: true,
                  ),
                ),
              ),
              onStart: _startTask,
            ),
    );
  }

  /// 今天没有可派的小任务时：横幅里仍放一个主按钮，带孩子到下面的科目卡。
  Widget _pickSubjectCard() => LxCard(
    padding: const EdgeInsets.all(16),
    child: LayoutBuilder(
      builder: (context, c) {
        final button = LxButton.primary(
          key: const Key('home-pick-subject'),
          label: '选一科开始',
          onPressed: () {
            final ctx = _gridKey.currentContext;
            if (ctx != null) {
              Scrollable.ensureVisible(
                ctx,
                duration: UiTokens.transition(context),
                alignment: 0.05,
              );
            }
          },
        );
        const text = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '挑一科，学一点',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: LxColors.text,
              ),
            ),
            Text(
              '每天一点点，就会越来越棒',
              style: TextStyle(fontSize: 14, color: LxColors.textSecondary),
            ),
          ],
        );
        if (c.maxWidth >= 440) {
          return Row(
            children: [
              const Expanded(child: text),
              const SizedBox(width: 16),
              SizedBox(
                width: 160 * MediaQuery.textScalerOf(context).scale(1),
                child: button,
              ),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [text, const SizedBox(height: 12), button],
        );
      },
    ),
  );

  /// 右侧成长卡：星星、已学课数、已掌握知识点；没有数据时显示空状态。
  Widget _growthCard(BuildContext context, bool wide) {
    final lessons = _learned.values.fold<int>(0, (a, b) => a + b);
    return GrowthCard(
      key: const Key('hub-growth-card'),
      compact: !wide,
      minHeight: wide ? 320 : 0,
      stars: _stars,
      learnedLessons: _stars == null && lessons == 0 ? null : lessons,
      masteredPoints: _mastered,
      onTap: () => Navigator.of(context).pushNamed('/growth'),
    );
  }

  /// §5.1-4 学科卡：宽屏（≥1000）上 3 下 2 等高；其余 2 列，奇数的最后一张整行宽。
  Widget _subjectGrid(BuildContext context, double screenW) {
    return LayoutBuilder(
      builder: (context, c) => _subjectRows(context, c.maxWidth, screenW),
    );
  }

  Widget _subjectRows(BuildContext context, double width, double screenW) {
    final desktop = screenW >= UiTokens.desktopBreakpoint;
    final wide = screenW >= UiTokens.wideBreakpoint;
    const gap = 12.0;
    final perRow = wide ? 3 : 2;
    Widget card(SubjectModule m, double illu) {
      final isTask =
          _tasks.view == DailyTaskView.hasTask &&
          _tasks.offer?.subject == m.code;
      final n = _learned[m.code] ?? 0;
      // 当前单元：进度里最后学到的一课所在单元；没有记录或取不到 → 第一单元。
      final titles = widget.growthCatalog.unitTitles[m.code] ?? const {};
      final firstNo = titles.keys.isEmpty
          ? null
          : (titles.keys.toList()..sort()).first;
      final unitNo = (n > 0 ? _lastUnit[m.code] : null) ?? firstNo;
      return _subjectCard(
        context,
        m,
        illustrationSize: illu,
        showDot: isTask,
        volumeLabel: _volumeLabels[m.code] ?? widget.growthCatalog.volumeLabels[m.code],
        unitNo: unitNo,
        unitName: unitNo == null ? null : titles[unitNo],
        learned: n,
        stars: _starsBy[m.code] ?? 0,
        mastered: _masteredBy[m.code] ?? 0,
        // 没学过时不传总数，卡片显示「还没开始」。
        total: n > 0 ? (widget.growthCatalog.totalOnline[m.code] ?? 0) : 0,
      );
    }

    final mods = subjectRegistry;
    // 单卡尺寸：手机宽高比 1.3；宽屏固定高度。
    final cellW = (width - gap * (perRow - 1)) / perRow;
    final ultra = screenW >= LxTheme.ultraBreakpoint;
    // 卡面有册次、单元名、进度条、星星：比旧版高一些；超宽屏随字号 ×1.15 一起放大。
    final cardH = desktop
        ? (cellW * 0.5).clamp(178.0, ultra ? 240.0 : 208.0)
        : (wide ? 190.0 : cellW / 0.8);
    final illu = ultra ? 112.0 : (desktop ? 96.0 : (wide ? 96.0 : 56.0));
    final rows = <Widget>[];
    for (var i = 0; i < mods.length; i += perRow) {
      final chunk = mods.sublist(i, (i + perRow).clamp(0, mods.length));
      // 最后一行不足 perRow 张：宽屏均分整行；手机单张整行宽。
      rows.add(
        SizedBox(
          height: cardH,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var j = 0; j < chunk.length; j++) ...[
                if (j > 0) const SizedBox(width: gap),
                Expanded(child: card(chunk[j], illu)),
              ],
            ],
          ),
        ),
      );
      if (i + perRow < mods.length) rows.add(const SizedBox(height: gap));
    }
    return Column(children: rows);
  }
}

Widget _subjectCard(
  BuildContext context,
  SubjectModule module, {
  bool showDot = false,
  double illustrationSize = 64,
  String? unitName,
  int? unitNo,
  String? volumeLabel,
  int learned = 0,
  int total = 0,
  int stars = 0,
  int mastered = 0,
}) {
  final code = module.code.wireName;
  // 单元小图：该科有这一单元的插画才画，没有就不画（不放占位图）。
  final thumb = unitNo == null ? null : SceneAssets.unit(code, unitNo);
  return SubjectGradientCard(
    subject: code,
    name: module.displayName,
    subtitle: volumeLabel,
    tag: showDot ? '今日小任务' : null,
    unitName: unitName,
    unitThumb: thumb == null
        ? null
        : ClipRRect(borderRadius: BorderRadius.circular(8), child: thumb),
    background: SceneAssets.banner(code),
    startLabel: '从这里开始',
    learned: learned,
    total: total,
    stars: stars,
    mastered: mastered,
    illustration: kSubjectIllustrationCodes.contains(code)
        ? SubjectIllustration(code, size: illustrationSize)
        : null,
    illustrationSize: illustrationSize,
    onTap: () => Navigator.of(context).pushNamed('/subjects/$code'),
  );
}

/// 学科入口页。未接入的学科显示占位；返回按钮回到入口页（契约第 1 节）。
/// 未登录时直接显示登录页，登录成功后原地进入该学科（不再停在「请先登录」）。
///
/// S-52-c：学科有 editions.json 时，按记忆直达该册（无记忆用默认册，不显示选择页），
/// 目录里有多个册时页头显示当前册与「改选」；只有一个册的科目与原来完全一样。
class SubjectEntryPage extends StatefulWidget {
  SubjectEntryPage({
    super.key,
    required this.module,
    required this.auth,
    EditionMemory? memory,
    this.catalogLoader = loadEditionCatalogFromAssets,
    this.taskEdition,
    this.taskVolume,
  }) : memory = memory ?? InMemoryEditionMemory();

  final SubjectModule module;
  final AuthController auth;
  final EditionMemory memory;
  final EditionCatalogLoader catalogLoader;
  final String? taskEdition;
  final String? taskVolume;

  @override
  State<SubjectEntryPage> createState() => _SubjectEntryPageState();
}

class _SubjectEntryPageState extends State<SubjectEntryPage> {
  late Future<EditionCatalog?> _catalog = widget.module.hasEntry
      ? widget.catalogLoader(widget.module)
      : Future.value(null);
  VolumeChoice? _picked;
  bool _choosing = false;
  Future<EditionCatalog?>? _restored;
  String? _restoredFor;

  /// 目录读好后，再按登录用户取回已同步的选择（本地没有时才取）。
  Future<EditionCatalog?> _catalogWithMemory(UserId userId) {
    if (_restored != null && _restoredFor == userId.value) return _restored!;
    _restoredFor = userId.value;
    return _restored = _catalog.then((c) async {
      if (c != null) {
        await widget.memory.restore(userId.value, widget.module.code.wireName);
      }
      return c;
    });
  }

  /// 断网页（视觉 v2 §5.6）：「找不到」吉祥物 + 一句话 + 一个主按钮「再试一次」。
  Widget _offline() => Scaffold(
    body: LxEmptyState(
      message: '网络开小差了，检查一下网络再试试',
      illustration: const Mascot(MascotPose.lost, size: 160),
      actionLabel: '再试一次',
      onAction: () => setState(() {
        _restored = null;
        _catalog = widget.catalogLoader(widget.module);
      }),
    ),
  );

  Widget _placeholder() => ComingSoonView(
    title: widget.module.displayName,
    onHome: () => Navigator.of(context).popUntil((r) => r.isFirst),
  );

  @override
  Widget build(BuildContext context) {
    final module = widget.module;
    final auth = widget.auth;
    if (!module.hasEntry) return _placeholder();
    return ListenableBuilder(
      listenable: auth,
      builder: (context, _) {
        final userId = auth.userId ?? currentDevUserId();
        if (userId == null) {
          return SubjectLoginPage(auth: auth, subjectName: module.displayName);
        }
        return FutureBuilder<EditionCatalog?>(
          future: _catalogWithMemory(userId),
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) {
              // 静态骨架卡，超过 1 秒才显示（ui-visual-v2 §5.6）。
              return const Scaffold(
                body: Padding(
                  padding: EdgeInsets.all(16),
                  child: Column(
                    children: [
                      LxSkeleton(height: 72),
                      SizedBox(height: 12),
                      LxSkeleton(height: 120),
                    ],
                  ),
                ),
              );
            }
            if (snap.hasError) return _offline();
            return _withCatalog(context, userId, snap.data);
          },
        );
      },
    );
  }

  Widget _entry(UserId userId, [VolumeChoice? choice]) {
    final auth = widget.auth;
    final module = widget.module;
    // stage 取登录会话中的学生学段；无则 null（学科用起步学段，S-19-c）。
    final page = module.build(
      userId: userId,
      stage: auth.stage,
      // 每次请求时取当前令牌：刷新后取新值，登出后为 null；
      // HUB_DEV_USER_ID 开发模式没有会话，同样返回 null（S-49-b）。
      sessionToken: () => auth.session?.sessionToken,
      // 进度推送 401 后取新令牌重发一次（S-81-k、S-81-n）。
      renewToken: auth.renewToken,
      edition: choice?.edition,
      volume: choice?.volume,
      onExit: () => Navigator.of(context).popUntil((r) => r.isFirst),
    );
    return page ?? _placeholder();
  }

  Widget _withCatalog(
    BuildContext context,
    UserId userId,
    EditionCatalog? catalog,
  ) {
    // 学科未迁移（没有 editions.json）：沿用旧入口，不传版本与册。
    if (catalog == null) return _entry(userId);
    final subject = widget.module.code.wireName;
    final uid = userId.value;
    if (_choosing) {
      return EditionChoosePage(
        subjectName: widget.module.displayName,
        catalog: catalog,
        onCancel: () => setState(() => _choosing = false),
        onChosen: (c) {
          rememberChoice(
            memory: widget.memory,
            userId: uid,
            subject: subject,
            choice: c,
          );
          setState(() {
            _picked = c;
            _choosing = false;
          });
        },
      );
    }
    final choice =
        _picked ??
        taskChoice(
          catalog: catalog,
          memory: widget.memory,
          userId: uid,
          subject: subject,
          taskEdition: widget.taskEdition,
          taskVolume: widget.taskVolume,
        );
    if (choice == null) return _entry(userId);
    final entry = _entry(userId, choice);
    if (volumeCount(catalog) < 2) return entry;
    return Column(
      children: [
        EditionHeader(
          label: choiceLabel(catalog, choice),
          onChange: () => setState(() => _choosing = true),
        ),
        Expanded(child: entry),
      ],
    );
  }
}
