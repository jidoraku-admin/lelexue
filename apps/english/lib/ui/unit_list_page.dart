import 'dart:async';

import '../data/english_assets.dart';

import 'package:material_ui/material_ui.dart';
import 'package:shared/progress/resume_target.dart';
import 'package:shared/feedback/learning_location.dart';
import 'package:shared/widgets/widgets.dart';

import '../data/analytics_recorder.dart';
import '../data/first_launch_store.dart';
import '../data/progress_pull_scope.dart';
import '../data/progress_store.dart';
import '../data/acceptance_bank.dart';
import '../data/question_type_bank.dart';
import '../data/unit_index.dart';
import '../data/unit_repository.dart';
import '../domain/unit_summary.dart';
import '../domain/analytics.dart';
import '../domain/choose_question.dart';
import '../domain/guardian_consent.dart' show ConsentOutcome;
import '../domain/identity_service_config.dart';
import '../domain/parent_login.dart';
import '../domain/legal_document.dart';
import '../domain/student_accounts.dart';
import '../domain/student_identity.dart';
import 'diagnostic_page.dart';
import 'english_session.dart';
import 'first_experience_flow.dart';
import 'guardian_consent_page.dart';
import 'legal_page.dart';
import 'parent_login_page.dart';
import 'parent_overview_page.dart';
import 'student_admin_page.dart';
import 'unit_thumb.dart';
import 'student_login_page.dart';
import 'lesson_list_page.dart';
import 'pep_appendix_page.dart';
import '../domain/unlock_all.dart';
import '../exam/english_book_exam_entry.dart';

/// 学生登录对外开放日（决定 0028）；此前入口只显示未开放说明，不发请求。
final DateTime studentLoginOpenDate = DateTime(2027, 1, 2);

/// 打开学生登录页（WBS 17.2，EN-T-087）；服务地址未配置时只提示。
void openStudentLogin(
  BuildContext context, {
  StudentLoginController? Function(bool enabled)? controllerFactory,
  DateTime? now,
}) {
  final enabled = !(now ?? DateTime.now()).isBefore(studentLoginOpenDate);
  final c = controllerFactory != null
      ? controllerFactory(enabled)
      : createStudentLoginController(enabled: enabled);
  if (c == null) {
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('学生登录暂未开放')));
    return;
  }
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (routeContext) => StudentLoginPage(
        controller: c,
        enabled: enabled,
        onSuccess: (_) => Navigator.of(routeContext).pop(),
      ),
    ),
  );
}

/// 家长登录后进入学生账号管理页（WBS 17.2，EN-T-087）；未配置服务地址时只提示。
void openStudentAdmin(
  BuildContext context, {
  ParentLoginController? Function()? controllerFactory,
  StudentAdminService? Function(StudentIdentity parent)? serviceFactory,
  String Function()? newStudentId,
}) {
  final c = (controllerFactory ?? createParentLoginController)();
  if (c == null) {
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('学生账号管理暂未开放')));
    return;
  }
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (routeContext) => ParentLoginPage(
        controller: c,
        onSuccess: (ok) {
          final nav = Navigator.of(routeContext);
          final svc = ok.kind == 'PARENT'
              ? (serviceFactory != null
                    ? serviceFactory(c)
                    : createStudentAdminService(parent: c))
              : null;
          if (svc == null) {
            nav.pop();
            return;
          }
          nav.pushReplacement(
            MaterialPageRoute<void>(
              builder: (_) => StudentAdminPage(
                service: svc,
                lifecycle: createAccountLifecycleService(parent: c),
                newStudentId:
                    newStudentId ??
                    () => 'stu-${DateTime.now().microsecondsSinceEpoch}',
              ),
            ),
          );
        },
      ),
    ),
  );
}

/// 打开家长登录页；服务地址未配置时只提示，不发请求（WBS 17.1，#889）。
void openParentLogin(
  BuildContext context, {
  ParentLoginController? Function()? controllerFactory,
}) {
  final c = (controllerFactory ?? createParentLoginController)();
  if (c == null) {
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('家长登录暂未开放')));
    return;
  }
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (routeContext) => ParentLoginPage(
        controller: c,
        onSuccess: (ok) {
          final nav = Navigator.of(routeContext);
          nav.pop();
          if (ok.kind == 'PARENT') {
            openGuardianConsent(context, parentId: ok.userId);
          }
        },
      ),
    ),
  );
}

/// 家长登录成功后打开监护人同意页（WBS 17.9，#911）。
/// 需要：已知学生 id（hub 传入）、服务地址已配置、隐私政策为法务已审版本；
/// 任一不满足就不打开，也不自拟条款。同意版本取隐私政策版本号。
Future<void> openGuardianConsent(
  BuildContext context, {
  required String parentId,
  Future<LegalDocument> Function()? loadPolicy,
  Future<ConsentOutcome> Function(String, bool)? Function(
    String parentId,
    String studentId,
    String version,
  )?
  submitFactory,
}) async {
  final studentId = EnglishSession.identityOf(context).userId;
  if (studentId == null) return;
  final navigator = Navigator.of(context);
  LegalDocument doc;
  try {
    doc = await (loadPolicy ?? () => LegalPage.load(legalPrivacyAsset))();
  } catch (_) {
    return;
  }
  if (!doc.publishable) return;
  final submit = submitFactory != null
      ? submitFactory(parentId, studentId, doc.version)
      : createConsentSubmit(
          parentId: parentId,
          studentId: studentId,
          version: doc.version,
        );
  if (submit == null) return;
  navigator.push(
    MaterialPageRoute<void>(
      builder: (routeContext) => GuardianConsentPage(
        studentId: studentId,
        onSubmit: submit,
        onDone: (_) => Navigator.of(routeContext).pop(),
      ),
    ),
  );
}

/// 首页：列出所有单元。单元来自索引，新增单元不需要改这里。
class UnitListPage extends StatefulWidget {
  const UnitListPage({
    super.key,
    this.launchStore = const FirstLaunchStore(),
    this.loadFirstQuestions,
  });

  /// 首次启动标记；测试可注入。
  final FirstLaunchStore launchStore;

  /// 首个据点题目来源；默认读第一单元选择题库。测试可注入。
  final Future<List<ChooseQuestion>> Function()? loadFirstQuestions;

  @override
  State<UnitListPage> createState() => _UnitListPageState();
}

class _UnitListPageState extends State<UnitListPage> {
  // 只加载一次：放在 State 里，避免每次重建都重新读取索引。
  late final Future<List<UnitIndexEntry>> _units = const UnitIndex().load();
  late final Future<String> _edition = const UnitIndex().editionTitle();

  // 每个单元首关的锁定状态，按索引位置缓存。
  final Map<int, Future<bool>> _locks = {};

  // 「继续学习」目标单元缓存；进度变化时与锁定缓存一起清掉。
  Future<int?>? _continueIndex;

  // 各单元进度汇总缓存（横幅、进度卡、单元卡共用，只读一次）。
  final Map<String, Future<UnitSummary?>> _sums = {};

  Future<UnitSummary?> _sum(UnitIndexEntry e) =>
      _sums.putIfAbsent(e.code, () => _UnitTile._summary(e));

  void _clearProgress() {
    _locks.clear();
    _continueIndex = null;
    _sums.clear();
  }

  /// 第一个未锁定且未完成的单元下标；全部完成则回到第一个单元。
  Future<int?> _findContinue(List<UnitIndexEntry> units) async {
    for (var i = 0; i < units.length; i++) {
      // 只读进度，不共用单元卡的锁定缓存：上一单元未通过验收即视为锁定。
      if (i > 0 && !englishUnlockAll) {
        final prev = await ProgressStore(unitCode: units[i - 1].code).load();
        if (!prev.acceptancePassed) continue;
      }
      final s = await _sum(units[i]);
      if (s == null || !s.complete) return i;
    }
    return units.isEmpty ? null : 0;
  }

  void _openUnit(UnitIndexEntry entry, bool locked) {
    LearningLocation.enterUnit('english', entry.code);
    Navigator.of(context)
        .push(
          MaterialPageRoute<void>(
            builder: (_) => LessonListPage(
              assetPath: entry.assetPath,
              firstLevelLocked: locked,
            ),
          ),
        )
        .then((_) {
          if (mounted) {
            setState(_clearProgress);
          }
        });
  }

  @override
  void initState() {
    super.initState();
    // 单元列表还没进具体单元：清掉上一次的单元和课。
    LearningLocation.enterSubject('english');
    // 埋点：每次进入应用记录一次登录。
    unawaited(AnalyticsRecorder.instance.track(AnalyticsEventType.login));
    // 测试环境全部解锁时不强制新手流程，直接进单元目录；开场可从右上角「开场」按钮进入。
    if (!englishUnlockAll) unawaited(_maybeFirstExperience());
    unawaited(_loadDiagnosticPending());
    _applyResume();
  }

  bool _diagnosticPending = false;

  Future<void> _loadDiagnosticPending() async {
    final done = await widget.launchStore.isDiagnosticDone();
    if (mounted && !done) setState(() => _diagnosticPending = true);
  }

  /// 可选的「先测一测」小卡（WBS 4.2/18.2）：点开做入门小测，可随时停下；做完或点「不用了」后不再出现。
  Widget _diagnosticCard() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: LxCard(
        key: const ValueKey('diagnostic-card'),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('先测一测，看从哪儿开始（不打分，不做也能从第一课开始）'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  LxButton.secondary(
                    key: const ValueKey('diagnostic-start'),
                    label: '先测一测',
                    expand: false,
                    onPressed: _startDiagnostic,
                  ),
                  TextButton(
                    key: const ValueKey('diagnostic-dismiss'),
                    onPressed: () async {
                      setState(() => _diagnosticPending = false);
                      await widget.launchStore.markDiagnosticDone();
                    },
                    child: const Text('不用了'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _startDiagnostic() async {
    try {
      final questions = await (widget.loadFirstQuestions ?? _loadFirstBank)();
      if (!mounted || questions.isEmpty) return;
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (_) => DiagnosticPage(questions: questions),
        ),
      );
      await widget.launchStore.markDiagnosticDone();
      if (mounted) setState(() => _diagnosticPending = false);
    } catch (_) {}
  }

  /// 首页「继续学」直达：直接打开目标单元的课列表（单元序号按目录顺序，与首页一致）；
  /// 取不到这一单元就留在单元列表。
  void _applyResume() {
    final t = ResumeRequest.take('english');
    if (t == null) return;
    _units.then((units) async {
      final i = t.unitNo - 1;
      if (!mounted || i < 0 || i >= units.length) return;
      final locked = await _firstLevelLocked(units, i);
      if (!mounted) return;
      _openUnit(units[i], locked);
    });
  }

  /// 首次启动：开场动画 → 首个据点（WBS 4.1→4.3）。完成后写标记，之后不再出现。
  /// 任何一步失败都直接留在单元列表，不阻塞学习。
  Future<void> _maybeFirstExperience({bool force = false}) async {
    try {
      if (!force && await widget.launchStore.isDone()) return;
      final questions = await (widget.loadFirstQuestions ?? _loadFirstBank)();
      if (!mounted || questions.isEmpty) return;
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (routeContext) => FirstExperienceFlow(
            questions: questions,
            onDone: () {
              unawaited(widget.launchStore.markDone());
              Navigator.of(routeContext).pop();
            },
          ),
        ),
      );
      // 入门小测不再自动弹出：第一次就考试会吓到孩子。改成单元列表顶部一张可选的小卡，
      // 不做也能从第一课开始（见 _diagnosticCard）。
    } catch (_) {
      // 题库或存储异常：跳过首次体验。
    }
  }

  Future<List<ChooseQuestion>> _loadFirstBank() async {
    final units = await _units;
    if (units.isEmpty) return const [];
    final src = await englishBundle.loadString(
      AcceptanceBankRepository.bankPathFor(units.first.assetPath),
    );
    return parseChooseBank(src);
  }

  /// 第一个单元不锁定；之后每个单元的首关，需要上一单元通过验收（#25 2026-12-01 中事决定 A）。
  Future<bool> _firstLevelLocked(List<UnitIndexEntry> units, int index) {
    if (englishUnlockAll || index == 0) return Future.value(false);
    return _locks.putIfAbsent(index, () async {
      final prev = await ProgressStore(unitCode: units[index - 1].code).load();
      return !prev.acceptancePassed;
    });
  }

  // 服务端进度取回合并后（EN-T-257）清掉锁定缓存，让单元列表重新读取本地进度。
  int _pullGeneration = 0;

  /// 页头右侧只留一个「我」（与 hub 顶栏同款）：家长登录、学生登录、账号管理、学习情况、隐私政策、用户协议都收在菜单里，
  /// 宽屏窄屏一致；原有 key 保留在菜单项上。
  List<Widget> _meActions(BuildContext context) => [
    PopupMenuButton<String>(
      key: const Key('me-menu'),
      tooltip: '我',
      icon: const Icon(Icons.person_outline, semanticLabel: '我'),
      onSelected: (v) {
        switch (v) {
          case 'first':
            _maybeFirstExperience(force: true);
          case 'parent':
            openParentLogin(context);
          case 'student':
            openStudentLogin(context);
          case 'admin':
            openStudentAdmin(context);
          case 'overview':
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const ParentOverviewPage(),
              ),
            );
          default:
            openLegal(context, v);
        }
      },
      itemBuilder: (_) => [
        if (englishUnlockAll)
          PopupMenuItem(
            key: const Key('openFirstExperience'),
            value: 'first',
            height: 48,
            child: Text('开场'),
          ),
        PopupMenuItem(
          key: const Key('openParentLogin'),
          value: 'parent',
          height: 48,
          child: Text('家长登录'),
        ),
        PopupMenuItem(
          key: const Key('openStudentLogin'),
          value: 'student',
          height: 48,
          child: Text('学生登录'),
        ),
        PopupMenuItem(
          key: const Key('openStudentAdmin'),
          value: 'admin',
          height: 48,
          child: Text('账号管理'),
        ),
        PopupMenuItem(
          key: const Key('openParentOverview'),
          value: 'overview',
          height: 48,
          child: Text('学习情况'),
        ),
        PopupMenuItem(
          key: Key('openLegalPrivacy'),
          value: legalPrivacyAsset,
          height: 48,
          child: Text('隐私政策'),
        ),
        PopupMenuItem(
          key: Key('openLegalAgreement'),
          value: legalAgreementAsset,
          height: 48,
          child: Text('用户协议'),
        ),
      ],
    ),
    if (EnglishSession.identityOf(context).userId != null)
      const Padding(
        padding: EdgeInsets.only(right: 12),
        child: Icon(Icons.verified_user, semanticLabel: '已登录'),
      ),
  ];

  @override
  Widget build(BuildContext context) {
    final generation = ProgressRefresh.generationOf(context);
    if (generation != _pullGeneration) {
      _pullGeneration = generation;
      _clearProgress();
    }
    return Scaffold(
      appBar: AppBar(
        title: FutureBuilder<String>(
          future: _edition,
          builder: (context, snap) {
            final edition = snap.data ?? '';
            // 窄屏标题放不下册别，只写「乐乐学 · 英语」（册别在横幅上方的目录里已有单元名）。
            final narrow = MediaQuery.sizeOf(context).width < 600;
            return Text(
              edition.isEmpty || narrow ? '乐乐学 · 英语' : '乐乐学 · 英语（$edition）',
            );
          },
        ),
        actions: _meActions(context),
      ),
      body: Column(
        children: [
          if (_diagnosticPending)
            Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 840),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  child: _diagnosticCard(),
                ),
              ),
            ),
          Expanded(
            child: FutureBuilder<List<UnitIndexEntry>>(
              future: _units,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const LxEmptyState(message: '单元暂时打不开，请稍后再试');
                }
                if (!snapshot.hasData) {
                  return const _DelayedSkeletons();
                }
                final units = snapshot.data!;
                return Align(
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
                          if (units.isNotEmpty) _banner(units),
                          const SizedBox(height: 16),
                          // 整册每一课都完成（学完且练到 1★）：显示「本册学完啦」卡（共用 VolumeDoneCard）。
                          if (units.isNotEmpty)
                            FutureBuilder<List<UnitSummary?>>(
                              future: _allSums(units),
                              builder: (context, ss) {
                                final (done, total) = _totals(
                                  ss.data ?? const [],
                                );
                                return EnglishVolumeDoneCard(
                                  units: units,
                                  done: total > 0 && done == total,
                                  onStudyLesson: (unit, _) =>
                                      _openUnit(unit, false),
                                );
                              },
                            ),
                          // 宽屏：左单元目录、右进度；窄屏：目录在上，进度卡排在目录后面。
                          TwoColumnLayout(
                            sideOnTopWhenNarrow: false,
                            gap: 20,
                            main: _catalog(units),
                            side: _progressCard(units),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  /// 总课数、已学课数（各单元课进度之和）；读不到的单元不计。
  (int, int) _totals(List<UnitSummary?> sums) {
    var done = 0;
    var total = 0;
    for (final s in sums) {
      if (s == null) continue;
      done += s.lessonsDone;
      total += s.lessonsTotal;
    }
    return (done, total);
  }

  /// 英语横幅上的深色字（在浅紫蓝底与白色底衬上 ≥ 4.5:1，实测约 12:1）。
  static const Color _bannerInk = Color(0xFF1B2160);

  Future<List<UnitSummary?>> _allSums(List<UnitIndexEntry> units) =>
      Future.wait([for (final u in units) _sum(u)]);

  Widget _banner(List<UnitIndexEntry> units) {
    return FutureBuilder<int?>(
      future: _continueIndex ??= _findContinue(units),
      builder: (context, snap) {
        final i = snap.data;
        if (i == null) return const SizedBox(height: 220);
        final e = units[i];
        return FutureBuilder<List<UnitSummary?>>(
          future: _allSums(units),
          builder: (context, ss) {
            final (done, total) = _totals(ss.data ?? const []);
            final wide = MediaQuery.sizeOf(context).width >= 700;
            final bg = SceneAssets.banner(
              'english',
              alignment: wide ? Alignment.centerRight : Alignment.centerLeft,
            );
            final ink = bg == null ? Colors.white : _bannerInk;
            return SceneBanner(
              key: const Key('english-banner'),
              minHeight: 220,
              colors: LxColors.gradientOf('english'),
              title: e.title,
              subtitle: total > 0 ? '${e.code} · 已完成 $done / $total 课' : e.code,
              background: bg,
              textBackdrop: bg == null ? null : const Color(0xCCFFFFFF),
              titleColor: ink,
              subtitleColor: ink,
              character:
                  SceneAssets.character('en_frog_happy') ??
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
                                  : const Color(0x331B2160),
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
                          key: const Key('english-continue'),
                          label: done > 0 ? '继续学习' : '开始学习',
                          onPressed: () => _openUnit(e, false),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _catalog(List<UnitIndexEntry> units) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const Padding(
        padding: EdgeInsets.only(bottom: 10),
        child: Text(
          '单元目录',
          style: TextStyle(
            fontFamily: LxTheme.fontFamily,
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: LxColors.text,
          ),
        ),
      ),
      for (var i = 0; i < units.length; i++)
        _UnitTile(
          entry: units[i],
          summary: _sum(units[i]),
          // 进度读取完成前，非首单元按锁定处理，避免误入。
          locked: _firstLevelLocked(units, i),
          // 从单元地图返回时重读锁定状态：刚通过验收，下一单元当场解锁。
          onReturn: () {
            if (mounted) setState(_clearProgress);
          },
        ),
      // 全书统一的复习与附录（Revision、歌曲、歌谣、表达法、字母表）放在册首页，
      // 不再挂在每个单元下（避免 U4 里出现 U1 的 Revision）。
      const SizedBox(height: 4),
      EnglishBookExamEntry(
        key: ValueKey<int>(_pullGeneration),
        units: units,
        // 补学：打开该单元的课程页（课程页里有各课入口）。
        onStudyLesson: (unit, _) => _openUnit(unit, false),
      ),
      Align(
        alignment: Alignment.centerLeft,
        child: LxButton.secondary(
          key: const ValueKey<String>('open-pep-appendix'),
          label: '全书复习与附录',
          expand: false,
          onPressed: () => Navigator.of(context).push<void>(
            MaterialPageRoute(builder: (_) => const PepAppendixPage()),
          ),
        ),
      ),
    ],
  );

  /// 右侧进度卡：进度环（已学 N / 总课）+ 当前单元各课（对勾＝已学）。
  Widget _progressCard(List<UnitIndexEntry> units) {
    final color = LxColors.subjectColor('english');
    return FutureBuilder<int?>(
      future: _continueIndex ??= _findContinue(units),
      builder: (context, cs) => FutureBuilder<List<UnitSummary?>>(
        future: _allSums(units),
        builder: (context, ss) {
          final sums = ss.data ?? const <UnitSummary?>[];
          final (done, total) = _totals(sums);
          final ci = cs.data;
          final cur = (ci != null && ci < sums.length) ? sums[ci] : null;
          final flags = cur?.lessonLearnedFlags ?? const <bool>[];
          return LxCard(
            key: const Key('english-progress-card'),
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
                      trackColor: LxColors.subjectTint('english'),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '已完成 $done / $total 课',
                            style: const TextStyle(
                              fontFamily: LxTheme.fontFamily,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: LxColors.text,
                            ),
                          ),
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(5),
                            child: LinearProgressIndicator(
                              value: total <= 0
                                  ? 0
                                  : (done / total).clamp(0.0, 1.0),
                              minHeight: 10,
                              color: color,
                              backgroundColor: LxColors.subjectTint('english'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (ci != null && flags.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text(
                    '${units[ci].code} · ${flags.length} 课',
                    style: const TextStyle(
                      fontFamily: LxTheme.fontFamily,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: LxColors.text,
                    ),
                  ),
                  const SizedBox(height: 6),
                  for (var n = 0; n < flags.length; n++)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        key: Key('english-lesson-check-${n + 1}'),
                        children: [
                          Icon(
                            flags[n]
                                ? Icons.check_circle_rounded
                                : Icons.radio_button_unchecked_rounded,
                            size: 20,
                            color: flags[n] ? color : LxColors.textSecondary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Lesson ${n + 1}',
                              style: const TextStyle(
                                fontFamily: LxTheme.fontFamily,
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
        },
      ),
    );
  }
}

/// 加载骨架：超过 1 秒才显示（视觉 v2 §5.6）。计时器随页面销毁取消，不留悬挂定时器。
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
      children: [
        for (var i = 0; i < 4; i++)
          const Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: LxSkeleton(height: 88, delay: Duration.zero),
          ),
      ],
    );
  }
}

/// 单元状态（视觉 v2 §5.3）：验收通过为已完成，有星或学会单词为进行中。
UnitStatus unitStatusOf(UnitSummary? s) {
  if (s == null) return UnitStatus.notStarted;
  if (s.complete) return UnitStatus.done;
  if (s.lessonsTotal > 0 && s.lessonsDone == s.lessonsTotal) {
    return UnitStatus.done;
  }
  if (s.starsEarned > 0 || s.wordsLearned > 0 || s.lessonsLearned > 0) {
    return UnitStatus.inProgress;
  }
  return UnitStatus.notStarted;
}

/// 把本单元星数折成 0～3 颗展示星。
int unitStarsOf(UnitSummary s) {
  final old = s.starsTotal == 0
      ? 0
      : (s.starsEarned * 3 / s.starsTotal).round();
  final byLesson = s.lessonsTotal == 0
      ? 0
      : (s.lessonStarsSum / s.lessonsTotal).round();
  return old > byLesson ? old : byLesson;
}

class _UnitTile extends StatelessWidget {
  const _UnitTile({
    required this.entry,
    required this.summary,
    required this.locked,
    required this.onReturn,
  });

  final UnitIndexEntry entry;
  final Future<UnitSummary?> summary;
  final Future<bool> locked;
  final VoidCallback onReturn;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: locked,
      builder: (context, snapshot) {
        final firstLevelLocked = snapshot.data ?? false;
        return FutureBuilder<UnitSummary?>(
          future: firstLevelLocked ? null : summary,
          builder: (context, snap) {
            final s = snap.data;
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: UnitTile(
                subject: 'english',
                fullWidth: true,
                title: '${entry.code} ${entry.title}',
                thumbnail: SceneAssets.unitThumb(
                  'english',
                  int.tryParse(entry.code.replaceAll(RegExp(r'\D'), '')),
                  fallback: UnitThumb(asset: entry.thumb, size: 64),
                ),
                status: firstLevelLocked ? UnitStatus.locked : unitStatusOf(s),
                stars: s == null ? null : unitStarsOf(s),
                detail: (s == null || s.lessonsTotal <= 0)
                    ? null
                    : '已完成 ${s.lessonsDone} / ${s.lessonsTotal} 课',
                onTap: () => Navigator.of(context)
                    .push(
                      MaterialPageRoute(
                        builder: (_) => LessonListPage(
                          assetPath: entry.assetPath,
                          firstLevelLocked: firstLevelLocked,
                        ),
                      ),
                    )
                    .then((_) => onReturn()),
              ),
            );
          },
        );
      },
    );
  }

  /// 本单元进度（EN-T-236）。读取失败时返回 null，不显示内部说明。
  static Future<UnitSummary?> _summary(UnitIndexEntry entry) async {
    try {
      final unit = await const UnitRepository().load(entry.assetPath);
      final progress = await ProgressStore(unitCode: unit.code).load();
      Map<String, String> banks = const {};
      try {
        banks = await const QuestionTypeBankRepository().load(entry.assetPath);
      } catch (_) {}
      return UnitSummary.of(unit, progress, banks: banks);
    } catch (_) {
      return null;
    }
  }
}
