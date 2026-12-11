import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/av_safety.dart';
import '../domain/daily_complete.dart';
import '../domain/daily_gather.dart';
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
    this.onOpenLearn,
    this.onOpenReview,
    this.completeSummary,
    this.restTick = const Duration(minutes: 1),
    this.restTickCredit,
  });

  final String unitCode;
  final SessionPlan plan;
  final DailyGather gather;
  final String playerName;

  /// 测试可直接传入故事；为空则故事页读取 Unit 1 故事数据。
  final List<StorySegment>? storySegments;
  final AsyncCallback? onOpenLearn;
  final AsyncCallback? onOpenReview;

  /// 完成页内容（WBS 5.3，EN-T-024）：今日已完成与明日预告；为空则只显示简短完成语。
  final DailyCompleteSummary? completeSummary;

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
      appBar: AppBar(title: Text('今日学习 · ${widget.unitCode}')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_rest.shouldShow)
            Card(
              key: const ValueKey('session-rest-banner'),
              child: ListTile(
                leading: const Icon(Icons.self_improvement),
                title: const Text('已经学了一会儿啦，歇一歇，看看远处吧。'),
                trailing: TextButton(
                  key: const ValueKey('session-rest-dismiss'),
                  onPressed: () => setState(_rest.dismiss),
                  child: const Text('知道了'),
                ),
              ),
            ),
          Wrap(
            spacing: 8,
            children: [
              for (final p in _session.phases)
                Chip(
                  key: ValueKey<String>('session-chip-${p.name}'),
                  label: Text(_label(p)),
                  backgroundColor: p == current
                      ? Theme.of(context).colorScheme.primaryContainer
                      : null,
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
          Card(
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
          FilledButton(
            key: const ValueKey('session-watch-story'),
            onPressed: _watchStory,
            child: const Text('看故事'),
          ),
          TextButton(
            key: const ValueKey('session-skip-story'),
            onPressed: () => setState(_session.skipStory),
            child: const Text('跳过故事'),
          ),
        ];
      case SessionPhase.learn:
        return [
          const Text('新学练习：去据点学新词句，再做练习。'),
          const SizedBox(height: 12),
          if (widget.onOpenLearn != null)
            FilledButton(
              key: const ValueKey('session-open-learn'),
              onPressed: widget.onOpenLearn,
              child: const Text('去据点'),
            ),
          _next('这一段完成了'),
          if (_session.canReplayStory) _replay(),
        ];
      case SessionPhase.review:
        return [
          Text('复习：${widget.gather.reviewPointNames.join("、")}'),
          const SizedBox(height: 12),
          if (widget.onOpenReview != null)
            FilledButton(
              key: const ValueKey('session-open-review'),
              onPressed: widget.onOpenReview,
              child: const Text('去复习'),
            ),
          _next('这一段完成了'),
        ];
      case SessionPhase.complete:
        return [
          Text(
            widget.completeSummary?.headlineZh ?? '今天的学习完成啦！',
            key: const ValueKey('session-done'),
            style: const TextStyle(fontSize: 22),
          ),
          const SizedBox(height: 12),
          if (widget.completeSummary case final c?) ..._summary(c),
          if (_session.canReplayStory) _replay(),
          FilledButton(
            key: const ValueKey('session-exit'),
            onPressed: () => Navigator.of(context).maybePop(),
            child: const Text('返回'),
          ),
        ];
    }
  }

  /// 完成页：已完成数、本周天数与明日预告；不计分、不引导继续刷。
  List<Widget> _summary(DailyCompleteSummary c) => [
    Text(
      '今日已完成 ${c.doneCount}/${c.totalCount} 项',
      key: const ValueKey('session-done-count'),
    ),
    Text(
      '本周学了 ${c.weekDays} 天${c.weekBadge ? "，周徽章到手" : ""}',
      key: const ValueKey('session-week'),
    ),
    Card(
      child: ListTile(
        leading: const Icon(Icons.wb_twilight),
        title: const Text('明日预告'),
        subtitle: Text(c.tomorrowZh, key: const ValueKey('session-tomorrow')),
      ),
    ),
    const SizedBox(height: 12),
  ];

  Widget _replay() => TextButton(
    key: const ValueKey('session-replay-story'),
    onPressed: _openStory,
    child: const Text('重看故事'),
  );

  Widget _next(String text) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: FilledButton.tonal(
      key: const ValueKey('session-next'),
      onPressed: () => setState(_session.advance),
      child: Text(text),
    ),
  );
}
