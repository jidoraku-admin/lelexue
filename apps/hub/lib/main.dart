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

import 'package:shared/daily_task/daily_task.dart';
import 'package:shared/core/subject_code.dart';
import 'package:shared/growth/growth_summary.dart';
import 'package:shared/growth/learned_overview.dart';

import 'auth.dart';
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
const _identityBaseUrl =
    String.fromEnvironment('IDENTITY_BASE_URL', defaultValue: '/api/identity');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // hub 里物理资源只在包路径下：直接包路径优先，不再先探测一次不存在的 assets/editions.json（404）。
  PhysicsAssetBundle.preferPackaged();
  // S-47-a：注入持久化进度存储，学科入口经 ProgressStorageHolder.current 读取，重启不清空。
  await installPersistentProgressStorage();
  // S-61-a：读五科名称表、已上线总数，并组成待复习数来源；某科读不到只让该科缺席。
  final growth = await loadGrowthWiring();
  // S-73-b：安装对错反馈音效的进程级默认实例，各科 AnswerFeedback 自动使用。
  FeedbackSound.instance = FeedbackSound(
      settings: await FeedbackSettings.load(),
      backend: AudioplayersFeedbackBackend());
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
  runApp(HubApp(
    growthCatalog: growth.catalog,
    growthReviewDue: growth.reviewDue,
    auth: auth,
    editionMemory: SyncedEditionMemory(
      PrefsEditionMemory(prefs),
      ProgressStorageHolder.current,
    ),
  ));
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
              growthSource: growthSource ??
                  HttpMasterySummarySource(
                    baseUrl: dataPlatformBaseUrl,
                    tokenProvider: () => auth.session?.sessionToken,
                  ),
              growthCatalog: growthCatalog,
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
              students: growthStudents ??
                  HttpLinkedStudentsSource(
                    baseUrl: _identityBaseUrl,
                    tokenProvider: () => auth.session?.sessionToken,
                    renewToken: auth.renewToken,
                  ),
              source: growthSource ??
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
              builder: (_) =>
                  SubjectEntryPage(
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
              onAction: () => Navigator.of(ctx)
                  .pushNamedAndRemoveUntil('/', (r) => false),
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
  });

  final AuthController auth;

  /// 学科卡进度来源；null 时所有卡显示「还没开始」。
  final MasterySummarySource? growthSource;
  final GrowthCatalog growthCatalog;

  /// 测试可注入；默认用注册表与本机进度存储。
  final DailyTaskController? taskController;

  @override
  State<HubHomePage> createState() => _HubHomePageState();
}

class _HubHomePageState extends State<HubHomePage> {
  late final DailyTaskController _tasks = widget.taskController ??
      DailyTaskController(
        modules: subjectRegistry,
        storage: ProgressStorageHolder.current,
      );

  /// 各科已学课数（已有名称的知识点）；读不到时为空，卡片显示「还没开始」。
  Map<SubjectCode, int> _learned = const {};
  String? _progressUser;

  @override
  void initState() {
    super.initState();
    widget.auth.addListener(_refreshTasks);
    _refreshTasks();
  }

  Future<void> _refreshProgress() async {
    final src = widget.growthSource;
    final userId = widget.auth.userId?.value;
    _progressUser = userId;
    if (src == null || userId == null) {
      if (_learned.isNotEmpty) setState(() => _learned = const {});
      return;
    }
    var learned = <SubjectCode, int>{};
    try {
      final records = await src.fetch(userId);
      if (!mounted || _progressUser != userId) return;
      final summary = GrowthSummary.build(
        records: records,
        names: widget.growthCatalog.names,
        totalOnline: widget.growthCatalog.totalOnline,
        now: DateTime.now().toUtc(),
      );
      learned = {
        for (final s in summary.subjects) s.subject: s.learnedCount,
      };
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
    if (learned.isNotEmpty || _learned.isNotEmpty) {
      setState(() => _learned = learned);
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
    Navigator.of(context).push(MaterialPageRoute<void>(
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
    ));
  }

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 11) return '早上好，今天也来学一点吧';
    if (h < 18) return '下午好，来学一点吧';
    return '晚上好，学一点就休息吧';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: LxColors.background,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final columns = UiTokens.gridColumns(constraints.maxWidth);
            return UiContentFrame(
              child: ListenableBuilder(
                listenable: _tasks,
                builder: (context, _) => ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  children: [
                    _topBar(context),
                    const SizedBox(height: 12),
                    _greetingBanner(context),
                    const SizedBox(height: 20),
                    const Padding(
                      padding: EdgeInsets.only(bottom: 10),
                      child: Text('我的科目',
                          style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: LxColors.text)),
                    ),
                    _subjectGrid(context, columns),
                  ],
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

  /// §5.1-2 问候横幅：浅橙渐变大卡，吉祥物 + 问候，内嵌今日小任务。
  Widget _greetingBanner(BuildContext context) {
    final loggedOut = _tasks.view == DailyTaskView.loggedOut;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFE9D6), Color(0xFFFFF4E8)],
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Mascot(loggedOut ? MascotPose.hello : MascotPose.cheer,
                  size: 72),
              const SizedBox(width: 12),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(_greeting(),
                      key: const Key('hub-greeting'),
                      style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: LxColors.text)),
                ),
              ),
            ],
          ),
          if (_tasks.view != DailyTaskView.loading &&
              _tasks.view != DailyTaskView.hidden)
            const SizedBox(height: 12),
          DailyTaskCard(
            controller: _tasks,
            onLogin: () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) =>
                  SubjectLoginPage(
                  auth: widget.auth, subjectName: '乐乐学', closeOnSuccess: true),
            )),
            onStart: _startTask,
          ),
        ],
      ),
    );
  }

  /// §5.1-4 学科卡：窄屏 2 列（第五张整行宽），宽屏 3 列。
  Widget _subjectGrid(BuildContext context, int columns) {
    final cards = [
      for (final m in subjectRegistry)
        _subjectCard(
          context,
          m,
          illustrationSize: columns >= 3 ? 96 : 64,
          showDot: _tasks.view == DailyTaskView.hasTask &&
              _tasks.offer?.subject == m.code,
          learned: _learned[m.code] ?? 0,
          // 没学过时不传总数，卡片显示「还没开始」。
          total: (_learned[m.code] ?? 0) > 0
              ? (widget.growthCatalog.totalOnline[m.code] ?? 0)
              : 0,
        ),
    ];
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: columns,
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: columns >= 3 ? 2.0 : 1.3,
      children: cards,
    );
  }
}

Widget _subjectCard(BuildContext context, SubjectModule module,
    {bool showDot = false,
    double illustrationSize = 64,
    int learned = 0,
    int total = 0}) {
  final code = module.code.wireName;
  return SubjectGradientCard(
    subject: code,
    name: module.displayName,
    subtitle: showDot ? '今日小任务' : null,
    learned: learned,
    total: total,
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
  late Future<EditionCatalog?> _catalog =
      widget.module.hasEntry ? widget.catalogLoader(widget.module) : Future.value(null);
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
        await widget.memory
            .restore(userId.value, widget.module.code.wireName);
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

  Widget _withCatalog(BuildContext context, UserId userId, EditionCatalog? catalog) {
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
              memory: widget.memory, userId: uid, subject: subject, choice: c);
          setState(() {
            _picked = c;
            _choosing = false;
          });
        },
      );
    }
    final choice = _picked ??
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
