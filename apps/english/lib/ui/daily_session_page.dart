import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../feedback_entry.dart';

import '../data/story_repository.dart';
import '../domain/av_safety.dart';
import '../domain/daily_complete.dart';
import '../domain/daily_gather.dart';
import '../domain/review_card.dart';
import '../domain/daily_session.dart';
import '../domain/story_player.dart';
import 'story_player_page.dart';

/// 每日段落编排页（WBS 5.2，EN-T-023）：集结 → 故事 → 新学练习 → 复习 → 完成。
///
/// 只负责「现在在哪一段、下一步去哪」，不产生分数、不改进度（R-1）。
/// 新学与复习的具体练习由调用方通过 [onOpenLearn]、[onOpenReview] 打开（通常回到单元地图）。
class DailySessionPage extends StatefulWidget {
  const DailySessionPage({
    super.key,
    required this.unitCode,
    required this.plan,
    required this.gather,
    this.playerName = '',
    this.storySegments,
    this.storyPath = StoryRepository.u1Path,
    this.onOpenLearn,
    this.onOpenReview,
    this.reviewCard,
    this.pointNames = const {},
    this.loadComplete,
    this.onPhaseDone,
    this.restTick = const Duration(minutes: 1),
    this.restTickCredit,
  });

  final String unitCode;
  final SessionPlan plan;
  final DailyGather gather;
  final String playerName;

  /// 故事数据路径（未传 [storySegments] 时读取）。
  final String storyPath;

  /// 测试可直接传入故事；为空则故事页读取 Unit 1 故事数据。
  final List<StorySegment>? storySegments;
  final AsyncCallback? onOpenLearn;
  final AsyncCallback? onOpenReview;

  /// 复习卡（WBS 11.2）：当天最需要复习的至多 3 个知识点；为空则不显示卡片。
  final ReviewCard? reviewCard;

  /// 知识点编号 → 名称，用于复习卡展示；缺失时显示编号。
  final Map<String, String> pointNames;

  /// 读取完成页内容（今日已完成与明日预告，EN-T-024）；为空或读取失败时只显示默认完成语。
  final Future<DailyCompleteSummary?> Function()? loadComplete;

  /// 新学或复习一段点「这一段完成了」时通知调用方（每日计划完成埋点，WBS 20.2）；失败不影响学习。
  final void Function(SessionPhase phase)? onPhaseDone;

  /// 休息提示的计时粒度（0043 第 5 条：连续学习约 20 分钟提示休息）。
  final Duration restTick;

  /// 每次计时累计的学习时长；默认等于 [restTick]，测试可放大以快进。
  final Duration? restTickCredit;

  @override
  State<DailySessionPage> createState() => _DailySessionPageState();
}

class _DailySessionPageState extends State<DailySessionPage> {
  late final DailySession _session = DailySession(widget.plan);
  final RestReminder _rest = RestReminder();
  Timer? _restTimer;
  DailyCompleteSummary? _summary;
  bool _summaryRequested = false;

  @override
  void initState() {
    super.initState();
    _restTimer = Timer.periodic(widget.restTick, (_) {
      if (!mounted) return;
      setState(
        () => _rest.addStudyTime(widget.restTickCredit ?? widget.restTick),
      );
    });
  }

  @override
  void dispose() {
    _restTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadSummary() async {
    final loader = widget.loadComplete;
    if (loader == null) return;
    try {
      final s = await loader();
      if (mounted && s != null) setState(() => _summary = s);
    } catch (_) {
      // 读取失败不影响完成页，保持默认文案。
    }
  }

  List<Widget> _summaryBody(DailyCompleteSummary s) => [
    Text(
      s.headlineZh,
      key: const ValueKey('session-complete-headline'),
      style: TextStyle(fontFamily: LxTheme.fontFamily, fontSize: 18),
    ),
    const SizedBox(height: 8),
    Text(
      '今日完成 ${s.doneCount}/${s.totalCount} 项',
      key: const ValueKey('session-complete-count'),
    ),
    if (s.weekDays > 0)
      Text(
        '本周已学 ${s.weekDays} 天${s.weekBadge ? "，拿到本周徽章" : ""}',
        key: const ValueKey('session-complete-week'),
      ),
    const SizedBox(height: 8),
    Text(
      '明日预告：${s.tomorrowZh}',
      key: const ValueKey('session-complete-tomorrow'),
    ),
    const SizedBox(height: 12),
  ];

  static String _label(SessionPhase p) => switch (p) {
    SessionPhase.gather => '集结',
    SessionPhase.story => '故事',
    SessionPhase.learn => '新学练习',
    SessionPhase.review => '复习',
    SessionPhase.complete => '完成',
  };

  Future<void> _openStory() => Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (_) => StoryPlayerPage(
        playerName: widget.playerName,
        segments: widget.storySegments,
        storyPath: widget.storyPath,
      ),
    ),
  );

  Future<void> _watchStory() async {
    await _openStory();
    if (!mounted) return;
    setState(() {
      _session.finishStory();
      if (_session.current == SessionPhase.story) _session.advance();
    });
  }

  @override
  Widget build(BuildContext context) {
    final current = _session.current;
    return Scaffold(
      appBar: AppBar(
        title: Text('今日学习 · ${widget.unitCode}'),
        actions: [
          englishReportButton(gameId: 'daily_session', unit: widget.unitCode),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_rest.shouldShow)
            LxCard(
              key: const ValueKey('session-rest-banner'),
              padding: EdgeInsets.zero,
              child: ListTile(
                leading: const Icon(Icons.self_improvement),
                title: const Text('已经学了一会儿啦，歇一歇，看看远处吧。'),
                trailing: SizedBox(
                  width: 112,
                  child: LxButton.secondary(
                    key: const ValueKey('session-rest-dismiss'),
                    label: '知道了',
                    onPressed: () => setState(_rest.dismiss),
                  ),
                ),
              ),
            ),
          Wrap(
            spacing: 8,
            children: [
              for (final p in _session.phases)
                _PhasePill(
                  key: ValueKey<String>('session-chip-${p.name}'),
                  text: _label(p),
                  active: p == current,
                ),
            ],
          ),
          const SizedBox(height: 16),
          ..._body(current),
        ],
      ),
    );
  }

  List<Widget> _body(SessionPhase phase) {
    switch (phase) {
      case SessionPhase.gather:
        return [
          LxCard(
            padding: EdgeInsets.zero,
            child: ListTile(
              leading: const Icon(Icons.campaign),
              title: Text(
                widget.gather.headline,
                key: const ValueKey('session-headline'),
              ),
              subtitle: Text(widget.gather.quip),
            ),
          ),
          _next('出发'),
        ];
      case SessionPhase.story:
        return [
          const Text('先看一段故事，不计分，可以随时跳过。'),
          const SizedBox(height: 12),
          LxButton.primary(
            key: const ValueKey('session-watch-story'),
            label: '看故事',
            onPressed: _watchStory,
          ),
          const SizedBox(height: 8),
          LxButton.secondary(
            key: const ValueKey('session-skip-story'),
            label: '跳过故事',
            onPressed: () => setState(_session.skipStory),
          ),
        ];
      case SessionPhase.learn:
        return [
          const Text('新学练习：去据点学新词句，再做练习。'),
          const SizedBox(height: 12),
          if (widget.onOpenLearn != null)
            LxButton.primary(
              key: const ValueKey('session-open-learn'),
              label: '去据点',
              onPressed: widget.onOpenLearn,
            ),
          _next('这一段完成了', SessionPhase.learn),
          if (_session.canReplayStory) _replay(),
        ];
      case SessionPhase.review:
        return [
          Text('复习：${widget.gather.reviewPointNames.join("、")}'),
          const SizedBox(height: 12),
          if (widget.reviewCard case final card? when !card.isEmpty)
            _reviewCardView(card),
          if (widget.onOpenReview != null)
            LxButton.primary(
              key: const ValueKey('session-open-review'),
              label: '去复习',
              onPressed: widget.onOpenReview,
            ),
          _next('这一段完成了', SessionPhase.review),
        ];
      case SessionPhase.complete:
        if (!_summaryRequested) {
          _summaryRequested = true;
          Future<void>.microtask(_loadSummary);
        }
        final sum = _summary;
        final stars = sum != null && sum.totalCount > 0
            ? settlementStars(sum.doneCount, sum.totalCount)
            : 3;
        return [
          Center(
            child: Mascot(
              settlementPose(stars),
              size: 120,
              key: const ValueKey('session-lele'),
            ),
          ),
          const SizedBox(height: 8),
          Center(
            child: LxStars(
              key: const ValueKey('session-stars'),
              count: stars,
              size: 40,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            '今天的学习完成啦！',
            key: ValueKey('session-done'),
            style: TextStyle(fontFamily: LxTheme.fontFamily, fontSize: 22),
          ),
          const SizedBox(height: 12),
          if (_summary != null) ..._summaryBody(_summary!),
          if (_session.canReplayStory) _replay(),
          LxButton.primary(
            key: const ValueKey('session-exit'),
            label: '返回',
            onPressed: () => Navigator.of(context).maybePop(),
          ),
        ];
    }
  }

  Widget _replay() => LxButton.secondary(
    key: const ValueKey('session-replay-story'),
    label: '重看故事',
    onPressed: _openStory,
  );

  Widget _reviewCardView(ReviewCard card) {
    final names = [
      for (final id in card.knowledgePointIds) widget.pointNames[id] ?? id,
    ];
    return LxCard(
      key: const ValueKey('session-review-card'),
      padding: EdgeInsets.zero,
      child: ListTile(
        leading: const Icon(Icons.history),
        title: Text('最需要复习：${names.join("、")}'),
        subtitle: Text(
          card.remaining > 0
              ? '约 ${card.questionCount} 题；另有 ${card.remaining} 个明天继续'
              : '约 ${card.questionCount} 题',
        ),
      ),
    );
  }

  Widget _next(String text, [SessionPhase? done]) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: LxButton.secondary(
      key: const ValueKey('session-next'),
      onPressed: () {
        if (done != null) {
          try {
            widget.onPhaseDone?.call(done);
          } catch (_) {
            // 埋点失败不影响学习流程。
          }
        }
        setState(_session.advance);
      },
      label: text,
    ),
  );
}

/// 阶段药丸（v2 令牌：当前阶段学科色填充白字，其余白底描边）。
class _PhasePill extends StatelessWidget {
  const _PhasePill({super.key, required this.text, required this.active});

  final String text;
  final bool active;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    decoration: BoxDecoration(
      color: active ? LxColors.subjectColor('english') : Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(
        color: active ? LxColors.subjectColor('english') : LxColors.tileEdge,
        width: 2,
      ),
    ),
    child: Text(
      text,
      style: TextStyle(
        fontFamily: LxTheme.fontFamily,
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: active ? Colors.white : LxColors.text,
      ),
    ),
  );
}
