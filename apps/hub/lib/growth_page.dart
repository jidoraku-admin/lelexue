import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/subject_code.dart';
import 'package:shared/feedback/feedback_sound.dart';
import 'package:shared/growth/growth_summary.dart';
import 'package:shared/growth/learned_overview.dart';
import 'package:shared/growth/lesson_index.dart';
import 'package:shared/progress/resume_target.dart';
import 'package:shared/widgets/feedback_settings_panel.dart';
import 'package:shared/widgets/learned_overview_card.dart';
import 'package:shared/widgets/lx_frame.dart';
import 'package:shared/widgets/lx_ui.dart';
import 'package:shared/widgets/mascot.dart';
import 'package:shared/widgets/scene_layout.dart';
import 'package:shared/widgets/ui_kit.dart';

import 'auth.dart';
import 'identity.dart' show currentDevUserId;
import 'registry.dart';

/// 数据平台服务地址，构建时用 `--dart-define=DATA_PLATFORM_BASE_URL=...` 覆盖。
const dataPlatformBaseUrl = String.fromEnvironment(
  'DATA_PLATFORM_BASE_URL',
  defaultValue: '/api/data-platform',
);

/// 家长视图开关。法务复核前保持关闭（growth-page.md §8、硬性规则 3）。
const parentViewEnabled = bool.fromEnvironment(
  'GROWTH_PARENT_VIEW',
  defaultValue: false,
);

/// 知识点名称与已上线总数，来自各科内容包清单。
/// 查不到名称的知识点不显示（growth-page.md §2）；各科名称表由学科行补齐后注入。
class GrowthCatalog {
  const GrowthCatalog({
    this.names = const {},
    this.totalOnline = const {},
    this.localStarted = const {},
    this.unitTitles = const {},
    this.volumeLabels = const {},
    this.lessons = const LessonIndex({}),
    this.learnedLessons = const {},
  });

  /// 各科课表（课的总数、课名、挂的知识点）；首页「已学 N / M 课」「继续学」用。
  final LessonIndex lessons;

  /// 学科本机已学完的课（键 `单元-课`，见 [LessonRef.key]）；首页与服务端掌握记录推出的已学课取并集。
  final Map<SubjectCode, Future<Set<String>> Function(String userId)>
  learnedLessons;

  /// 没有 editions.json 的科（英语）自己给出的版本册次，如「人教版三年级上」。
  final Map<SubjectCode, String> volumeLabels;

  /// 各科单元序号 → 课本目录单元名（首页学科卡的「当前单元」用）。
  final Map<SubjectCode, Map<int, String>> unitTitles;

  final Map<SubjectCode, Map<String, String>> names;
  final Map<SubjectCode, int> totalOnline;

  /// 学科本机已开始学的知识点数（S-81-m）：服务端掌握记录要达标才有，
  /// 首页卡取「服务端已学数」与本数的较大值，避免课程页已有进度、首页却「还没开始」。
  final Map<SubjectCode, Future<int> Function(String userId)> localStarted;
}

/// 各科今日待复习数的来源（S-51-b 待复习接入点）。
/// 调度记录存在各科自己的进度存储里（spaced-review.md §3），hub 不直接读；
/// 各科接入后实现本接口注入即可。未注入或读取失败时，页面不显示待复习提示。
abstract class ReviewDueSource {
  Future<Map<SubjectCode, int>> dueCounts(String userId);
}

/// 家长名下的一名学生（只含 id 与昵称，不带姓名、生日、学校）。
class LinkedStudent {
  const LinkedStudent({required this.userId, required this.nickname});
  final String userId;
  final String nickname;
}

/// 家长名下已关联学生的来源（identity.md Link）。
/// 身份服务提供列表接口后实现本接口注入；未注入时家长视图提示暂时看不到。
abstract class LinkedStudentsSource {
  Future<List<LinkedStudent>> list(String parentUserId);
}

/// 经身份服务读取名下学生（S-51-b）：GET baseUrl/parents/家长ID/students。
/// 服务端只返回 userId 与 loginName；loginName 作昵称显示，不取其他个人信息。
class HttpLinkedStudentsSource implements LinkedStudentsSource {
  HttpLinkedStudentsSource({
    required this.baseUrl,
    required this.tokenProvider,
    this.renewToken,
    http.Client? client,
  }) : _client = client ?? http.Client();

  final String baseUrl;
  final String? Function() tokenProvider;

  /// 401 后取别的标签页换发的新令牌（S-81-k）；每个请求最多重发一次。
  final Future<String?> Function(String? failed)? renewToken;
  final http.Client _client;

  @override
  Future<List<LinkedStudent>> list(String parentUserId) async {
    final uri = Uri.parse(
      '$baseUrl/parents/${Uri.encodeComponent(parentUserId)}/students',
    );
    final token = tokenProvider();
    var res = await _client.get(
      uri,
      headers: {'X-Lelexue-Session-Token': ?token},
    );
    if (res.statusCode == 401 && renewToken != null) {
      final fresh = await renewToken!(token);
      if (fresh != null) {
        res = await _client.get(
          uri,
          headers: {'X-Lelexue-Session-Token': fresh},
        );
      }
    }
    if (res.statusCode != 200) throw GrowthAccessException(res.statusCode);
    final body = jsonDecode(utf8.decode(res.bodyBytes));
    if (body is! List) throw const GrowthAccessException(502);
    return [
      for (final e in body)
        if (e is Map && e['userId'] is String)
          LinkedStudent(
            userId: e['userId'] as String,
            nickname: (e['loginName'] as String?) ?? '',
          ),
    ];
  }
}

/// 经 HTTP 读取汇总；带会话令牌，403 由服务端按令牌判定。
class HttpMasterySummarySource implements MasterySummarySource {
  HttpMasterySummarySource({
    required this.baseUrl,
    required this.tokenProvider,
    this.renewToken,
    http.Client? client,
  }) : _client = client ?? http.Client();

  final String baseUrl;
  final String? Function() tokenProvider;

  /// 401 后取别的标签页换发的新令牌（S-81-k）；每个请求最多重发一次。
  final Future<String?> Function(String? failed)? renewToken;
  final http.Client _client;

  @override
  Future<Map<SubjectCode, List<MasteryRecord>>> fetch(String userId) async {
    final uri = Uri.parse('$baseUrl/mastery/summary')
        .replace(queryParameters: {'userId': userId});
    final token = tokenProvider();
    var res = await _client.get(
      uri,
      headers: {if (token != null) 'Authorization': 'Bearer $token'},
    );
    if (res.statusCode == 401 && renewToken != null) {
      final fresh = await renewToken!(token);
      if (fresh != null) {
        res = await _client.get(
          uri,
          headers: {'Authorization': 'Bearer $fresh'},
        );
      }
    }
    if (res.statusCode != 200) throw GrowthAccessException(res.statusCode);
    return parseMasterySummary(jsonDecode(utf8.decode(res.bodyBytes)));
  }
}

/// 成长一页：孩子看「学会了什么」，家长看五科进度（S-51-b）。
/// 只读；无排名、无付费入口、无作答明细，页面只用昵称以外不显示任何个人信息。
class GrowthPage extends StatefulWidget {
  const GrowthPage({
    super.key,
    required this.auth,
    required this.source,
    this.catalog = const GrowthCatalog(),
    this.reviewDue,
    this.students,
    this.learnedProviders = const [],
    this.parentEnabled = parentViewEnabled,
    this.now,
  });

  final AuthController auth;
  final MasterySummarySource source;
  final GrowthCatalog catalog;
  final ReviewDueSource? reviewDue;
  final LinkedStudentsSource? students;

  /// 各科「学会了／待加强」数据来源（S-75-a）。读的是当前登录孩子本机的进度，
  /// 家长视图按所选学生编号读取，只读不跳转。为空则整块不显示。
  final List<LearnedOverviewProvider> learnedProviders;
  final bool parentEnabled;

  /// 测试注入当前时间（UTC）。
  final DateTime? now;

  @override
  State<GrowthPage> createState() => _GrowthPageState();
}

class _GrowthPageState extends State<GrowthPage> {
  late Future<GrowthSummary> _future = _load();
  List<LinkedStudent> _linked = const [];
  LinkedStudent? _selected;
  late Future<List<SubjectLearned>> _learned = _loadLearned();

  /// 服务端的学习记录这次没取到（孩子视图仍显示本机进度，并提示可重试）。
  bool _serverDown = false;

  /// 每科「已完成 N / M 课」与最近学的几课（孩子视图用；读不到就为空）。
  Map<SubjectCode, GrowthLessonStat> _lessonStats = const {};
  List<GrowthRecentLesson> _recent = const [];

  bool get _isParent => widget.auth.session?.kind == AuthKind.parent;

  /// 某科读取失败或超时只让该科缺席，不影响成长页其他部分。
  Future<List<SubjectLearned>> _loadLearned({String? studentId}) async {
    final out = <SubjectLearned>[];
    await Future.wait([
      for (final p in widget.learnedProviders)
        () async {
          try {
            out.add(
              await p
                  .load(studentId: studentId)
                  .timeout(const Duration(seconds: 5)),
            );
          } catch (_) {}
        }(),
    ]);
    const order = SubjectCode.values;
    out.sort(
      (a, b) => order.indexOf(a.subject).compareTo(order.indexOf(b.subject)),
    );
    return out;
  }

  Future<GrowthSummary> _load() async {
    // 开发模式（HUB_DEV_USER_ID）没有登录会话：用开发用户，与首页读进度一致。
    final userId = widget.auth.userId ?? currentDevUserId();
    if (userId == null) throw const GrowthAccessException(401);
    var targetId = userId.value;
    if (_isParent) {
      // 家长只能看名下已关联学生（growth-page.md §4）；没有来源或名单为空不回落到家长自己。
      final src = widget.students;
      if (src == null) throw const GrowthAccessException(403);
      _linked = await src.list(userId.value);
      if (_linked.isEmpty) throw const GrowthAccessException(403);
      _selected ??= _linked.first;
      targetId = _selected!.userId;
      _learned = _loadLearned(studentId: targetId);
    }
    var records = const <SubjectCode, List<MasteryRecord>>{};
    _serverDown = false;
    try {
      records = await widget.source.fetch(targetId);
    } catch (e) {
      // 家长视图没有本机进度可看、登录失效或无权限，照旧报错；
      // 其余失败（网络、404、5xx）时孩子视图退回本机进度，并提示服务器记录暂时看不到。
      final denied =
          e is GrowthAccessException &&
          (e.statusCode == 401 || e.statusCode == 403);
      if (_isParent || denied) rethrow;
      _serverDown = true;
    }
    var due = const <SubjectCode, int>{};
    try {
      due = await widget.reviewDue?.dueCounts(targetId) ?? due;
    } catch (_) {
      // 待复习只是提示，读不到不影响成长页。
    }
    final summary = GrowthSummary.build(
      records: records,
      names: widget.catalog.names,
      totalOnline: widget.catalog.totalOnline,
      reviewDue: due,
      now: widget.now ?? DateTime.now().toUtc(),
    );
    if (!_isParent) {
      try {
        _lessonStats = await computeLessonStats(
          summary,
          widget.catalog,
          targetId,
        );
      } catch (_) {
        _lessonStats = const {};
      }
      _recent = recentLessons(summary, widget.catalog.lessons);
    }
    return summary;
  }

  @override
  Widget build(BuildContext context) {
    final isParent = widget.auth.session?.kind == AuthKind.parent;
    return Scaffold(
      backgroundColor: LxColors.background,
      appBar: AppBar(
        backgroundColor: LxColors.background,
        scrolledUnderElevation: 0,
        centerTitle: false,
        leading: Navigator.of(context).canPop()
            ? LxIconButton(
                key: const Key('growth-back'),
                icon: Icons.arrow_back_rounded,
                tooltip: '返回',
                onPressed: () => Navigator.of(context).maybePop(),
              )
            : null,
        title: const Text('我的成长'),
        actions: [
          // S-73-b：答题音效的静音与音量设置入口（默认实例未安装时不显示）。
          if (FeedbackSound.instance != null)
            IconButton(
              key: const Key('feedback-settings-open'),
              tooltip: '答题音效设置',
              iconSize: 24,
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              icon: const Icon(Icons.volume_up_outlined),
              onPressed: () => showModalBottomSheet<void>(
                context: context,
                builder: (_) => SafeArea(
                  child: FeedbackSettingsPanel(
                    settings: FeedbackSound.instance!.settings,
                  ),
                ),
              ),
            ),
        ],
      ),
      body: !widget.auth.isLoggedIn && currentDevUserId() == null
          ? const Center(child: Text('请先登录'))
          : isParent && !widget.parentEnabled
          ? const Center(child: Text('家长查看暂未开放'))
          : LxContentFrame(
              child: FutureBuilder<GrowthSummary>(
                future: _future,
                builder: (context, snap) {
                  if (snap.connectionState != ConnectionState.done) {
                    // 静态骨架卡，超过 1 秒才显示（ui-visual-v2 §5.6）。
                    return ListView(
                      padding: const EdgeInsets.all(16),
                      children: const [
                        LxSkeleton(height: 72),
                        SizedBox(height: 12),
                        LxSkeleton(height: 120),
                        SizedBox(height: 12),
                        LxSkeleton(height: 120),
                      ],
                    );
                  }
                  if (snap.hasError) {
                    return LxEmptyState(
                      message: '暂时看不到，稍后再试',
                      illustration: const Mascot(MascotPose.lost, size: 160),
                      actionLabel: '再试一次',
                      onAction: () => setState(() => _future = _load()),
                    );
                  }
                  final summary = snap.data!;
                  if (!isParent) {
                    return FutureBuilder<List<SubjectLearned>>(
                      future: _learned,
                      builder: (_, l) => ChildGrowthView(
                        summary: summary,
                        learned: l.data ?? const [],
                        lessons: _lessonStats,
                        recent: _recent,
                        serverDown: _serverDown,
                        onRetry: () => setState(() {
                          _future = _load();
                          _learned = _loadLearned();
                        }),
                      ),
                    );
                  }
                  return Column(
                    children: [
                      if (_linked.length > 1)
                        Padding(
                          padding: const EdgeInsets.all(12),
                          child: Wrap(
                            spacing: 8,
                            children: [
                              for (final st in _linked)
                                ChoiceChip(
                                  label: Text(st.nickname),
                                  selected: st == _selected,
                                  onSelected: (_) => setState(() {
                                    _selected = st;
                                    _future = _load();
                                  }),
                                ),
                            ],
                          ),
                        ),
                      Expanded(
                        child: FutureBuilder<List<SubjectLearned>>(
                          future: _learned,
                          builder: (_, l) => ParentGrowthView(
                            summary: summary,
                            learned: l.data ?? const [],
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
    );
  }
}

String _subjectName(SubjectCode c) => subjectRegistry
    .firstWhere((m) => m.code == c, orElse: () => subjectRegistry.first)
    .displayName;

/// 每科一句预期（S-60-a）：只说「大约」，不催、不倒计时、不提断签。
/// 数据不足时只说已学会数；没有已学会时不显示。
String? expectationLine(SubjectGrowth g) {
  if (g.learnedCount <= 0) return null;
  final days = g.estimatedDays;
  if (days == null) return '已学会 ${g.learnedCount} 个';
  return '已学会 ${g.learnedCount} 个，照现在的节奏大约 $days 天学完本册';
}

String _stars(int level) => '★' * level.clamp(1, 3);

/// 一科「已完成 N / M 课」。
class GrowthLessonStat {
  const GrowthLessonStat(this.done, this.total);
  final int done;
  final int total;
}

/// 最近学的一课（成长卡「最近学的」用）。
class GrowthRecentLesson {
  const GrowthRecentLesson({
    required this.subject,
    required this.label,
    this.unitNo,
    this.lessonNo,
  });
  final SubjectCode subject;

  /// 如「数学 · 只有加减或只有乘除」。
  final String label;
  final int? unitNo;
  final int? lessonNo;
}

final _unitOfKpId = RegExp(r'u(\d+)');

/// 各科已完成课数：挂的知识点全学会的课，加学科本机报的已学课（与首页同口径）。
Future<Map<SubjectCode, GrowthLessonStat>> computeLessonStats(
  GrowthSummary summary,
  GrowthCatalog catalog,
  String userId,
) async {
  final out = <SubjectCode, GrowthLessonStat>{};
  for (final s in SubjectCode.values) {
    final all = catalog.lessons.of(s);
    if (all.isEmpty) continue;
    final kps = <String>{
      for (final g in summary.subjects)
        if (g.subject == s)
          for (final p in g.learned) p.knowledgePointId,
    };
    var local = <String>{};
    final reader = catalog.learnedLessons[s];
    if (reader != null) {
      try {
        local = await reader(userId);
      } catch (_) {}
    }
    final keys = catalog.lessons.learnedKeys(
      s,
      kps,
      extra: {
        for (final l in all)
          if (local.contains(l.key)) l.key,
      },
    );
    out[s] = GrowthLessonStat(keys.length, all.length);
  }
  return out;
}

/// 最近学会的几课：按学会时间倒序，同一课只出一次。
List<GrowthRecentLesson> recentLessons(
  GrowthSummary summary,
  LessonIndex index, {
  int limit = 3,
}) {
  final stamped = <(DateTime, GrowthRecentLesson)>[];
  for (final g in summary.subjects) {
    for (final p in g.learned) {
      final lesson = index.lessonOfKp(g.subject, p.knowledgePointId);
      final name = _subjectName(g.subject);
      if (lesson != null) {
        stamped.add((
          p.achievedAt,
          GrowthRecentLesson(
            subject: g.subject,
            label: '$name · ${lesson.name}',
            unitNo: lesson.unitNo,
            lessonNo: lesson.lessonNo,
          ),
        ));
      } else {
        final m = _unitOfKpId.firstMatch(p.knowledgePointId);
        stamped.add((
          p.achievedAt,
          GrowthRecentLesson(
            subject: g.subject,
            label: '$name · ${p.name}',
            unitNo: m == null ? null : int.tryParse(m.group(1)!),
          ),
        ));
      }
    }
  }
  stamped.sort((a, b) => b.$1.compareTo(a.$1));
  final out = <GrowthRecentLesson>[];
  for (final e in stamped) {
    if (out.length >= limit) break;
    final r = e.$2;
    if (out.any((x) => x.label == r.label)) continue;
    out.add(r);
  }
  return out;
}

/// 孩子视图：顶部横幅（学会了几个）＋ 成长卡（星星、已学课、掌握点、最近学的、今日复习）
/// ＋ 按科目分组的卡片；宽屏左科目卡右成长卡，手机单列。不列未学会的，不排名，无连续天数。
class ChildGrowthView extends StatelessWidget {
  const ChildGrowthView({
    super.key,
    required this.summary,
    this.learned = const [],
    this.lessons = const {},
    this.recent = const [],
    this.serverDown = false,
    this.onRetry,
  });

  final GrowthSummary summary;

  /// 服务端记录没取到：顶部加一行提示和「重试」，其余照常显示本机进度。
  final bool serverDown;
  final VoidCallback? onRetry;

  /// 各科「已完成 N / M 课」；空表示没有课表，只显示知识点数。
  final Map<SubjectCode, GrowthLessonStat> lessons;

  /// 最近学的几课（点开直接进入）。
  final List<GrowthRecentLesson> recent;

  /// 每科已学会数：取「服务端记录」和「本机进度」中较大的一个（数学、物理、化学没有掌握度上报，只有本机进度）。
  Map<SubjectCode, int> get _learnedBy {
    final server = {
      for (final g in summary.subjects) g.subject: g.learnedCount,
    };
    final local = {for (final l in learned) l.subject: l.learnedCount};
    return {
      for (final k in {...server.keys, ...local.keys})
        k: (server[k] ?? 0) > (local[k] ?? 0)
            ? (server[k] ?? 0)
            : (local[k] ?? 0),
    };
  }

  /// 已学会总数。
  int get shownTotal => _learnedBy.values.fold(0, (a, b) => a + b);

  /// 五科「学会了／待加强」；为空不显示。
  final List<SubjectLearned> learned;

  int get _lessonsDone => lessons.values.fold(0, (a, b) => a + b.done);
  int get _lessonsTotal => lessons.values.fold(0, (a, b) => a + b.total);
  int get _stars => [
    for (final g in summary.subjects)
      for (final p in g.learned) p.level.clamp(1, 3),
  ].fold(0, (a, b) => a + b);
  int get _mastered => [
    for (final g in summary.subjects)
      for (final p in g.learned)
        if (p.level >= 3) p,
  ].length;
  int get _due => summary.subjects.fold(0, (a, g) => a + (g.reviewDue ?? 0));

  static void _open(BuildContext context, GrowthRecentLesson r) {
    ResumeRequest.set(
      ResumeTarget(
        subject: r.subject.wireName,
        unitNo: r.unitNo ?? 1,
        lessonNo: r.lessonNo,
      ),
    );
    Navigator.of(context)
        .pushNamed<void>('/subjects/${r.subject.wireName}')
        .then((_) => ResumeRequest.clear());
  }

  @override
  Widget build(BuildContext context) {
    final total = shownTotal;
    final empty = total <= 0 && _lessonsDone <= 0 && _stars <= 0;
    final w = MediaQuery.sizeOf(context).width;
    final wide = w >= 1000;
    final pad = UiTokens.pagePadding * LxContentFrame.scaleOf(context);
    final banner = SceneBanner(
      key: const Key('growth-banner'),
      title: empty ? '还没有记录，玩几课就会出现在这里' : '你已经学会了 $total 个知识点',
      subtitle: empty
          ? '学完一课，这里就会亮起来'
          : [
              if (_lessonsTotal > 0) '已完成 $_lessonsDone / $_lessonsTotal 课',
              if (summary.weekNewTotal > 0) '这周新学会 ${summary.weekNewTotal} 个',
            ].join(' · '),
      colors: const [Color(0xFFFFF1E0), Color(0xFFFFD9AE)],
      character: const Mascot(MascotPose.cheer, size: 120),
      characterSize: 120,
      minHeight: wide ? 150 : 0,
    );
    final side = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GrowthCard(
          key: const Key('growth-card'),
          compact: !wide,
          stars: empty ? null : _stars,
          learnedLessons: empty
              ? null
              : (_lessonsDone > 0 ? _lessonsDone : total),
          masteredPoints: empty ? null : _mastered,
          title: '成长小结',
          masteredLabel: '掌握点',
          lessonsLabel: _lessonsTotal > 0 ? '已完成课' : '已学会',
          recent: [
            for (final r in recent)
              GrowthRecentItem(
                subject: r.subject.wireName,
                label: r.label,
                onTap: () => _open(context, r),
              ),
          ],
          reviewDue: _due,
        ),
        if (learned.isNotEmpty) ...[
          const SizedBox(height: 12),
          LearnedOverviewCard(
            subjects: learned,
            onOpen: (_, item) =>
                Navigator.of(context).pushNamed(item.lessonRoute),
          ),
        ],
      ],
    );
    final learnedBy = _learnedBy;
    final cards = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final s in summary.subjects)
          _ChildSubjectBlock(
            growth: s,
            lesson: lessons[s.subject],
            learnedCount: learnedBy[s.subject] ?? s.learnedCount,
          ),
      ],
    );
    return SingleChildScrollView(
      padding: EdgeInsets.all(pad),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          banner,
          const SizedBox(height: 12),
          if (serverDown)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      '服务器上的记录暂时看不到，下面是这台设备上的进度。',
                      key: Key('growthServerDown'),
                      style: TextStyle(color: LxColors.textSecondary),
                    ),
                  ),
                  if (onRetry != null)
                    TextButton(
                      key: const Key('growthRetry'),
                      style: TextButton.styleFrom(
                        minimumSize: const Size(64, 48),
                      ),
                      onPressed: onRetry,
                      child: const Text('重试'),
                    ),
                ],
              ),
            ),
          // 宽屏：左 7/12 科目卡，右 5/12 成长卡；手机：成长卡在上、科目卡在下。
          TwoColumnLayout(main: cards, side: side),
        ],
      ),
    );
  }
}

class _ChildSubjectBlock extends StatefulWidget {
  const _ChildSubjectBlock({
    required this.growth,
    required this.learnedCount,
    this.lesson,
  });
  final SubjectGrowth growth;
  final int learnedCount;
  final GrowthLessonStat? lesson;

  @override
  State<_ChildSubjectBlock> createState() => _ChildSubjectBlockState();
}

class _ChildSubjectBlockState extends State<_ChildSubjectBlock> {
  static const _collapsed = 6;
  bool _expanded = false;

  Widget _stat(IconData icon, String text, Color color) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 16, color: color),
      const SizedBox(width: 4),
      Text(
        text,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: LxColors.textSecondary,
        ),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final g = widget.growth;
    final theme = Theme.of(context);
    final shown = _expanded ? g.learned : g.learned.take(_collapsed).toList();
    final code = g.subject.wireName;
    final color = LxColors.subjectColor(code);
    final les = widget.lesson;
    final stars = g.learned.fold<int>(0, (a, p) => a + p.level.clamp(1, 3));
    final mastered = g.learned.where((p) => p.level >= 3).length;
    final due = g.reviewDue ?? 0;
    final started = widget.learnedCount > 0 || (les?.done ?? 0) > 0;
    Widget goButton() => SizedBox(
      width: 164,
      child: LxButton.subject(
        code,
        label: '继续学',
        onPressed: () => Navigator.of(context).pushNamed('/subjects/$code'),
      ),
    );
    return Padding(
      key: Key('growth-subject-$code'),
      padding: const EdgeInsets.only(bottom: 12),
      child: LxCard(
        padding: const EdgeInsets.all(16),
        child: LayoutBuilder(
          builder: (context, c) {
            final inline = c.maxWidth >= 520;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    if (les != null && les.total > 0)
                      Padding(
                        padding: const EdgeInsets.only(right: 12),
                        child: ProgressRing(
                          done: les.done,
                          total: les.total,
                          size: 64,
                          color: color,
                          trackColor: color.withValues(alpha: 0.14),
                        ),
                      )
                    else
                      Container(
                        width: 6,
                        height: 40,
                        margin: const EdgeInsets.only(right: 12),
                        decoration: BoxDecoration(
                          color: color,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _subjectName(g.subject),
                            style: theme.textTheme.titleLarge,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            les != null && les.total > 0
                                ? '已完成 ${les.done} / ${les.total} 课'
                                : (started
                                      ? '已学会 ${widget.learnedCount} 个知识点'
                                      : '还没开始'),
                            key: Key('growth-lessons-$code'),
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: LxColors.text,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (inline) goButton(),
                  ],
                ),
                if (started) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 16,
                    runSpacing: 6,
                    children: [
                      _stat(Icons.star_rounded, '星星 $stars', LxColors.sun),
                      _stat(Icons.verified_outlined, '掌握 $mastered 个', color),
                      if (due > 0)
                        _stat(Icons.replay_rounded, '今天复习 $due 个', color),
                    ],
                  ),
                ],
                if (expectationLine(g) != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      expectationLine(g)!,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: LxColors.textSecondary,
                      ),
                    ),
                  ),
                if (shown.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final p in shown)
                        Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: LxColors.subjectTint(code),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.star_rounded,
                              size: 16, color: LxColors.sun),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text('${p.name} ${_stars(p.level)}',
                                style: const TextStyle(
                                    fontSize: 14, color: LxColors.text)),
                          ),
                        ],
                      ),
                    ),
                    ],
                  ),
                ],
                if (g.learned.length > _collapsed)
                  TextButton(
                    style: TextButton.styleFrom(
                      minimumSize: const Size(64, 48),
                    ),
                    onPressed: () => setState(() => _expanded = !_expanded),
                    child: Text(_expanded ? '收起' : '看全部 ${g.learned.length} 个'),
                  ),
                if (!inline) ...[
                  const SizedBox(height: 8),
                  Align(alignment: Alignment.centerRight, child: goButton()),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

/// 家长视图：五科各一行（总进度、本周新学会、待复习）；点开看已学会列表。
/// 不展示作答明细、错题、耗时、排名；无导出与分享。
class ParentGrowthView extends StatelessWidget {
  const ParentGrowthView({
    super.key,
    required this.summary,
    this.learned = const [],
  });

  final GrowthSummary summary;

  /// 名下学生的「学会了／再玩一次更牢」，只读不跳转；为空不显示。
  final List<SubjectLearned> learned;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (learned.isNotEmpty) ...[
          LearnedOverviewCard(subjects: learned),
          const SizedBox(height: 4),
        ],
        for (final s in summary.subjects)
          Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: ExpansionTile(
              title: Text(
                _subjectName(s.subject),
                style: theme.textTheme.titleLarge,
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (s.progress != null)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: LinearProgressIndicator(value: s.progress),
                    ),
                  Text('已学会 ${s.learnedCount} 个 · 本周新学会 ${s.weekNew} 个'),
                  if (s.estimatedDays != null) Text(expectationLine(s)!),
                  if (s.reviewDue != null && s.reviewDue! > 0)
                    Text('有 ${s.reviewDue} 个要温习'),
                ],
              ),
              children: [
                for (final p in s.learned)
                  ListTile(
                    dense: true,
                    title: Text(p.name),
                    trailing: Text(_stars(p.level)),
                    subtitle: Text(_date(p.achievedAt)),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  static String _date(DateTime t) {
    final l = t.toLocal();
    return '${l.year}-${l.month.toString().padLeft(2, '0')}-${l.day.toString().padLeft(2, '0')}';
  }
}
