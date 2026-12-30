import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/subject_code.dart';
import 'package:shared/feedback/feedback_sound.dart';
import 'package:shared/growth/growth_summary.dart';
import 'package:shared/growth/learned_overview.dart';
import 'package:shared/growth/lesson_index.dart';
import 'package:shared/widgets/feedback_settings_panel.dart';
import 'package:shared/widgets/learned_overview_card.dart';
import 'package:shared/widgets/lx_ui.dart';
import 'package:shared/widgets/mascot.dart';

import 'auth.dart';
import 'registry.dart';

/// 数据平台服务地址，构建时用 `--dart-define=DATA_PLATFORM_BASE_URL=...` 覆盖。
const dataPlatformBaseUrl = String.fromEnvironment('DATA_PLATFORM_BASE_URL',
    defaultValue: '/api/data-platform');

/// 家长视图开关。法务复核前保持关闭（growth-page.md §8、硬性规则 3）。
const parentViewEnabled =
    bool.fromEnvironment('GROWTH_PARENT_VIEW', defaultValue: false);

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
        '$baseUrl/parents/${Uri.encodeComponent(parentUserId)}/students');
    final token = tokenProvider();
    var res = await _client
        .get(uri, headers: {'X-Lelexue-Session-Token': ?token});
    if (res.statusCode == 401 && renewToken != null) {
      final fresh = await renewToken!(token);
      if (fresh != null) {
        res = await _client
            .get(uri, headers: {'X-Lelexue-Session-Token': fresh});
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
    var res = await _client.get(uri,
        headers: {if (token != null) 'Authorization': 'Bearer $token'});
    if (res.statusCode == 401 && renewToken != null) {
      final fresh = await renewToken!(token);
      if (fresh != null) {
        res = await _client
            .get(uri, headers: {'Authorization': 'Bearer $fresh'});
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

  bool get _isParent => widget.auth.session?.kind == AuthKind.parent;

  /// 某科读取失败或超时只让该科缺席，不影响成长页其他部分。
  Future<List<SubjectLearned>> _loadLearned({String? studentId}) async {
    final out = <SubjectLearned>[];
    await Future.wait([
      for (final p in widget.learnedProviders)
        () async {
          try {
            out.add(await p.load(studentId: studentId).timeout(const Duration(seconds: 5)));
          } catch (_) {}
        }(),
    ]);
    const order = SubjectCode.values;
    out.sort((a, b) => order.indexOf(a.subject).compareTo(order.indexOf(b.subject)));
    return out;
  }

  Future<GrowthSummary> _load() async {
    final userId = widget.auth.userId;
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
      final denied = e is GrowthAccessException &&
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
    return GrowthSummary.build(
      records: records,
      names: widget.catalog.names,
      totalOnline: widget.catalog.totalOnline,
      reviewDue: due,
      now: widget.now ?? DateTime.now().toUtc(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isParent = widget.auth.session?.kind == AuthKind.parent;
    return Scaffold(
      appBar: AppBar(title: const Text('我的成长'), actions: [
        // S-73-b：答题音效的静音与音量设置入口（默认实例未安装时不显示）。
        if (FeedbackSound.instance != null)
          IconButton(
            key: const Key('feedback-settings-open'),
            tooltip: '答题音效设置',
            icon: const Icon(Icons.volume_up_outlined),
            onPressed: () => showModalBottomSheet<void>(
              context: context,
              builder: (_) => SafeArea(
                child: FeedbackSettingsPanel(
                    settings: FeedbackSound.instance!.settings),
              ),
            ),
          ),
      ]),
      body: !widget.auth.isLoggedIn
          ? const Center(child: Text('请先登录'))
          : isParent && !widget.parentEnabled
              ? const Center(child: Text('家长查看暂未开放'))
              : FutureBuilder<GrowthSummary>(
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
                                summary: summary, learned: l.data ?? const []),
                          ),
                        ),
                      ],
                    );
                  },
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

/// 孩子视图：肯定话 + 五科收集册；不列未学会的，不排名，无连续天数。
class ChildGrowthView extends StatelessWidget {
  const ChildGrowthView({
    super.key,
    required this.summary,
    this.learned = const [],
    this.serverDown = false,
    this.onRetry,
  });

  final GrowthSummary summary;

  /// 服务端记录没取到：顶部加一行提示和「重试」，其余照常显示本机进度。
  final bool serverDown;
  final VoidCallback? onRetry;

  /// 已学会总数：每科取「服务端记录」和「本机进度」中较大的一个（数学、物理、化学没有掌握度上报，只有本机进度）。
  int get shownTotal {
    final server = {for (final g in summary.subjects) g.subject: g.learnedCount};
    final local = {for (final l in learned) l.subject: l.learnedCount};
    var total = 0;
    for (final k in {...server.keys, ...local.keys}) {
      final a = server[k] ?? 0, b = local[k] ?? 0;
      total += a > b ? a : b;
    }
    return total;
  }

  /// 五科「学会了／待加强」；为空不显示。
  final List<SubjectLearned> learned;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // 顶部浅橙渐变横幅 + 吉祥物（§5.6）。
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
                colors: [Color(0xFFFFF1E0), Color(0xFFFFE2C2)]),
            borderRadius: BorderRadius.circular(LxTheme.cardRadius),
          ),
          child: Row(
            children: [
              const Mascot(MascotPose.cheer, size: 72),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(shownTotal > 0 || learned.isEmpty
                        ? '你已经学会了 $shownTotal 个知识点'
                        : '还没有记录，玩几课就会出现在这里',
                        style: theme.textTheme.titleLarge
                            ?.copyWith(color: LxColors.text)),
                    if (summary.weekNewTotal > 0)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text('这周新学会 ${summary.weekNewTotal} 个',
                            style: theme.textTheme.titleMedium
                                ?.copyWith(color: LxColors.textSecondary)),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (serverDown)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(children: [
              const Expanded(
                child: Text('服务器上的记录暂时看不到，下面是这台设备上的进度。',
                    key: Key('growthServerDown'),
                    style: TextStyle(color: LxColors.textSecondary)),
              ),
              if (onRetry != null)
                TextButton(
                    key: const Key('growthRetry'),
                    onPressed: onRetry,
                    child: const Text('重试')),
            ]),
          ),
        if (learned.isNotEmpty) ...[
          LearnedOverviewCard(
            subjects: learned,
            onOpen: (_, item) => Navigator.of(context).pushNamed(item.lessonRoute),
          ),
          const SizedBox(height: 4),
        ],
        for (final s in summary.subjects) _ChildSubjectBlock(growth: s),
      ],
    );
  }
}

class _ChildSubjectBlock extends StatefulWidget {
  const _ChildSubjectBlock({required this.growth});
  final SubjectGrowth growth;

  @override
  State<_ChildSubjectBlock> createState() => _ChildSubjectBlockState();
}

class _ChildSubjectBlockState extends State<_ChildSubjectBlock> {
  static const _collapsed = 6;
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final g = widget.growth;
    final theme = Theme.of(context);
    final shown = _expanded ? g.learned : g.learned.take(_collapsed).toList();
    final code = g.subject.wireName;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: LxCard(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 6,
                  height: 22,
                  decoration: BoxDecoration(
                    color: LxColors.subjectColor(code),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
                const SizedBox(width: 8),
                Text(_subjectName(g.subject),
                    style: theme.textTheme.titleLarge),
              ],
            ),
            if (expectationLine(g) != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(expectationLine(g)!,
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(color: LxColors.textSecondary)),
              ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final p in shown)
                  Chip(
                    avatar: const Icon(Icons.star, size: 16),
                    label: Text('${p.name} ${_stars(p.level)}'),
                  ),
              ],
            ),
            if (g.learned.length > _collapsed)
              TextButton(
                onPressed: () => setState(() => _expanded = !_expanded),
                child: Text(_expanded ? '收起' : '看全部 ${g.learned.length} 个'),
              ),
            Align(
              alignment: Alignment.centerRight,
              child: SizedBox(
                width: 140,
                child: LxButton.subject(
                  code,
                  label: '继续学',
                  onPressed: () =>
                      Navigator.of(context).pushNamed('/subjects/$code'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 家长视图：五科各一行（总进度、本周新学会、待复习）；点开看已学会列表。
/// 不展示作答明细、错题、耗时、排名；无导出与分享。
class ParentGrowthView extends StatelessWidget {
  const ParentGrowthView(
      {super.key, required this.summary, this.learned = const []});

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
              title: Text(_subjectName(s.subject),
                  style: theme.textTheme.titleLarge),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (s.progress != null)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: LinearProgressIndicator(value: s.progress),
                    ),
                  Text('已学会 ${s.learnedCount} 个 · 本周新学会 ${s.weekNew} 个'),
                  if (s.estimatedDays != null)
                    Text(expectationLine(s)!),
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
