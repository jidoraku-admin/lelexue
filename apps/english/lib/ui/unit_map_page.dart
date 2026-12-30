import '../data/english_assets.dart';
import '../data/english_edition.dart';

import 'dart:async';

import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import 'lx_loading_view.dart';
import '../data/collection_store.dart';
import '../domain/acceptance_gate.dart';
import '../domain/collection_content.dart';
import '../data/acceptance_bank.dart';
import '../data/daily_plan_store.dart';
import '../data/daily_plan_tracker.dart';
import '../domain/daily_plan.dart';
import '../domain/daily_complete.dart';
import '../domain/daily_gather.dart';
import '../domain/knowledge_status.dart';
import '../domain/progress.dart';
import '../domain/review_card.dart';
import '../domain/spaced_review.dart';
import '../domain/xp.dart';
import '../domain/unit.dart';
import '../domain/unit_summary.dart';
import '../data/story_repository.dart';
import '../data/unit_repository.dart';
import '../data/progress_store.dart';
import 'acceptance_page.dart';
import '../domain/daily_session.dart';
import 'daily_session_page.dart';
import '../domain/session_entry.dart';
import 'collection_page.dart';
import 'level_page.dart';
import '../domain/learn_content.dart';
import 'learn_cards_page.dart';
import 'concept_list_page.dart';
import 'game_hub_page.dart';
import 'review_hub_page.dart';
import 'question_type_page.dart';
import 'story_intro_page.dart';
import 'story_player_page.dart';
import '../domain/unlock_all.dart';

/// 单元地图：按路径展示关卡，已通过、可挑战、未解锁三种状态。
class UnitMapPage extends StatefulWidget {
  const UnitMapPage({
    super.key,
    required this.assetPath,
    this.firstLevelLocked = false,
  });

  /// 单元数据文件路径，例如 assets/data/unit1.json。
  final String assetPath;

  /// 首关是否因上一单元未通过验收而锁定（#25 2026-12-01 中事决定 A）。
  final bool firstLevelLocked;

  @override
  State<UnitMapPage> createState() => _UnitMapPageState();
}

class _UnitMapPageState extends State<UnitMapPage> {
  late Future<_Loaded> _future = _load();
  late ProgressStore store;

  Future<_Loaded> _load() async {
    final unit = await const UnitRepository().load(widget.assetPath);
    store = ProgressStore(unitCode: unit.code);
    await loadLearnContent(unit.code);
    final progress = await store.load();
    final decos = await const CollectionStore().chestDecorations();
    return _Loaded(unit, progress, decos);
  }

  void _reload() {
    final next = _load();
    setState(() {
      _future = next;
    });
  }

  Future<void> _open(Unit unit, Progress progress, Level level) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => LevelPage(
          level: level,
          progress: progress,
          store: store,
          characters: unit.characters,
          knowledgePoints: unit.knowledgePoints,
          unitAssetPath: widget.assetPath,
        ),
      ),
    );
    if (changed == true) _reload();
  }

  void _openGather(BuildContext context, Unit unit, Progress progress) {
    final now = DateTime.now();
    unawaited(_ensureTodayPlan(unit.code, progress, now));
    final statuses = knowledgeStatus(
      points: unit.knowledgePoints,
      attempts: progress.attempts,
      mastered: progress.mastered.toSet(),
    );
    // 间隔复习排程随单元进度保存（见 Progress.reviews）；到期的知识点进入今日复习。
    final review = planDailyReview(schedules: progress.reviews, today: now);
    final gather = buildDailyGather(
      statuses: statuses,
      reviewPointIds: review.knowledgePointIds,
      dayIndex:
          DateTime.utc(now.year, now.month, now.day).millisecondsSinceEpoch ~/
          Duration.millisecondsPerDay,
    );
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => DailySessionPage(
          unitCode: unit.code,
          gather: gather,
          // 故事数据路径由单元数据路径推出（PEP 第 2–6 单元为 story_open_uN.json）。
          storyPath:
              StoryRepository.storyPathFor(widget.assetPath) ??
              StoryRepository.u1Path,
          plan: SessionPlan(
            hasStory: StoryRepository.storyPathFor(widget.assetPath) != null,
            hasLearn: gather.learnPoints.isNotEmpty,
            hasReview: gather.reviewPointNames.isNotEmpty,
          ),
          // 新学与复习直接打开对应关卡，结束后回到编排页；没有可开的关时退回地图。
          onOpenLearn: () => _openFromSession(context, unit, progress, false),
          onOpenReview: () => _openFromSession(context, unit, progress, true),
          reviewCard: buildReviewCard(schedules: progress.reviews, today: now),
          pointNames: {for (final p in unit.knowledgePoints) p.id: p.name},
          loadComplete: _loadComplete,
          onPhaseDone: (phase) => _markPhaseDone(unit.code, phase),
        ),
      ),
    );
  }

  /// PEP 单元的故事分镜路径；非 PEP 路径或没有故事数据的单元返回 null。
  static String? _pepStoryPath(String assetPath) => assetPath.contains('/pep/')
      ? StoryRepository.storyPathFor(assetPath)
      : null;

  static String _taskId(String unitCode, SessionPhase phase) =>
      '$unitCode-${phase.name}';

  /// 进入今日学习时生成当天计划（新学、复习各一项），已有当天记录则不动；失败不影响学习。
  Future<void> _ensureTodayPlan(
    String unitCode,
    Progress progress,
    DateTime now,
  ) async {
    try {
      const store = DailyPlanStore();
      final ledger = await store.load();
      if (ledger.dayRecord(now) != null) return;
      final hasReview = planDailyReview(
        schedules: progress.reviews,
        today: now,
      ).knowledgePointIds.isNotEmpty;
      final day = planDay(
        today: now,
        ledger: ledger,
        newTasks: [
          DailyTask(
            id: _taskId(unitCode, SessionPhase.learn),
            kind: DailyTaskKind.learn,
          ),
          if (hasReview)
            DailyTask(
              id: _taskId(unitCode, SessionPhase.review),
              kind: DailyTaskKind.review,
            ),
        ],
      );
      await store.save(ledger.withDay(day));
    } catch (_) {}
  }

  void _markPhaseDone(String unitCode, SessionPhase phase) {
    unawaited(
      DailyPlanTracker().markTaskDone(
        taskId: _taskId(unitCode, phase),
        unitCode: unitCode,
      ),
    );
  }

  Future<DailyCompleteSummary?> _loadComplete() async {
    final ledger = await const DailyPlanStore().load();
    final today = ledger.dayRecord(DateTime.now());
    if (today == null) return null;
    return buildDailyComplete(today: today, ledger: ledger);
  }

  Future<void> _openFromSession(
    BuildContext context,
    Unit unit,
    Progress progress,
    bool review,
  ) async {
    final path = progress.path(unit);
    final pick = review ? reviewLevel : nextLearnLevel;
    final level = pick(
      path,
      progress,
      firstLevelLocked: widget.firstLevelLocked,
    );
    if (level == null) {
      Navigator.of(context).pop();
      return;
    }
    await _open(unit, progress, level);
  }

  void _showKnowledge(BuildContext context, Unit unit, Progress progress) {
    final statuses = knowledgeStatus(
      points: unit.knowledgePoints,
      attempts: progress.attempts,
      mastered: progress.mastered.toSet(),
    );
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${unit.code} 知识点学情（应用题）'),
        content: SizedBox(
          width: 360,
          child: ListView(
            shrinkWrap: true,
            children: [
              for (final s in statuses)
                ListTile(
                  key: ValueKey<String>('kp-${s.point.name}'),
                  title: Text(s.point.name),
                  subtitle: Text(s.point.pattern),
                  trailing: Text(
                    s.total == 0
                        ? s.label
                        : '${s.label} ${s.correct}/${s.total}',
                  ),
                ),
            ],
          ),
        ),
        actions: [
          LxButton.secondary(
            label: '关闭',
            expand: false,
            onPressed: () => Navigator.of(ctx).pop(),
          ),
        ],
      ),
    );
  }

  /// 首关受上一单元验收门槛约束；其余关卡沿用星级解锁规则。
  bool _unlockedAt(List<Level> path, int i, Progress progress) {
    // 全开构建也不绕过 Boss 前的补救门槛（EN-T-498）。
    if (englishUnlockAll) {
      final level = path[i];
      return !(level.isBoss && progress.remediation.isNotEmpty);
    }
    if (i == 0 && widget.firstLevelLocked) return false;
    return progress.isUnlocked(path, i);
  }

  Future<void> _resetProgress() async {
    await store.reset();
    _reload();
  }

  /// 单元验收入口（features §3「解锁条件」）：单元内知识点全部 2★ 才可挑战。
  /// 知识点口径与学情面板一致，取本单元数据文件中的知识点清单。
  Widget _acceptanceEntry(Unit unit, Progress progress) {
    final mastered = progress.mastered.toSet();
    final points = unit.knowledgePoints;
    final unlocked =
        englishUnlockAll ||
        acceptanceUnlocked(unitPoints: points, mastered: mastered);
    final remaining = pointsBelowTwoStars(
      unitPoints: points,
      mastered: mastered,
    ).length;
    return LxButton.secondary(
      key: const ValueKey<String>('acceptance-entry'),
      label: unlocked ? '单元验收' : '单元验收（还差 $remaining 个知识点达到 2★）',
      onPressed: unlocked ? () => _openAcceptance(unit, progress) : null,
    );
  }

  Future<void> _openAcceptance(Unit unit, Progress progress) async {
    final bank = await const AcceptanceBankRepository().load(widget.assetPath);
    if (!mounted) return;
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => AcceptancePage(
          unit: unit,
          progress: progress,
          store: store,
          bank: bank,
          unitAsset: widget.assetPath,
        ),
      ),
    );
    if (changed == true) _reload();
  }

  /// 顶部菜单：把原先 7 个无文字图标收成一个带文字的菜单，每项都有文字说明。
  Widget _unitMenu(BuildContext context, _Loaded? loaded) {
    final learnContent = loaded == null
        ? null
        : learnContentForUnit(loaded.unit.code);
    PopupMenuItem<String> item(
      String value,
      IconData icon,
      String text, {
      bool enabled = true,
    }) => PopupMenuItem<String>(
      key: ValueKey<String>('unit-menu-$value'),
      value: value,
      enabled: enabled,
      child: Row(children: [Icon(icon), const SizedBox(width: 12), Text(text)]),
    );
    return PopupMenuButton<String>(
      key: const ValueKey<String>('unit-menu'),
      tooltip: '菜单',
      onSelected: (v) => _onMenu(context, v, loaded),
      itemBuilder: (_) => [
        item('gather', Icons.campaign, '今日集结', enabled: loaded != null),
        if (learnContent != null) item('learn-cards', Icons.menu_book, '讲解卡'),
        item(
          'collection',
          Icons.collections_bookmark,
          '我的收集',
          enabled: loaded != null,
        ),
        item('review-hub', Icons.history, '复习', enabled: loaded != null),
        item('knowledge', Icons.insights, '知识点学情', enabled: loaded != null),
        item('reset', Icons.restart_alt, '重置进度（仅试玩）'),
      ],
      child: const Padding(
        padding: EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [Icon(Icons.menu), SizedBox(width: 4), Text('菜单')],
        ),
      ),
    );
  }

  Future<void> _onMenu(
    BuildContext context,
    String value,
    _Loaded? loaded,
  ) async {
    if (value == 'reset') {
      await _resetProgress();
      return;
    }
    if (loaded == null) return;
    final unit = loaded.unit;
    final progress = loaded.progress;
    switch (value) {
      case 'gather':
        _openGather(context, unit, progress);
      case 'learn-cards':
        final content = learnContentForUnit(unit.code);
        if (content == null) return;
        await Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => LearnCardsPage(content: content)),
        );
      case 'collection':
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => CollectionPage(unit: unit, progress: progress),
          ),
        );
      case 'review-hub':
        final bank = await const AcceptanceBankRepository().load(
          widget.assetPath,
        );
        if (!context.mounted) return;
        final changed = await Navigator.of(context).push<bool>(
          MaterialPageRoute(
            builder: (_) => ReviewHubPage(
              unit: unit,
              progress: progress,
              store: store,
              bank: bank,
              unitAsset: widget.assetPath,
            ),
          ),
        );
        if (changed == true) _reload();
      case 'knowledge':
        _showKnowledge(context, unit, progress);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: FutureBuilder<_Loaded>(
          future: _future,
          builder: (_, s) => Text(
            s.hasData ? '${s.data!.unit.code} ${s.data!.unit.title}' : '',
          ),
        ),
        actions: [
          FutureBuilder<_Loaded>(
            future: _future,
            builder: (_, s) {
              if (!s.hasData) return const SizedBox.shrink();
              final xp = s.data!.progress.xp;
              return Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Row(
                    key: const ValueKey<String>('xp-badge'),
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      LevelBadge(level: levelForXp(xp)),
                      const SizedBox(width: 8),
                      SizedBox(
                        width: 120,
                        child: XpBar(
                          current: xp - (levelForXp(xp) - 1) * xpPerLevel,
                          total: xpPerLevel,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          FutureBuilder<_Loaded>(
            future: _future,
            builder: (context, s) => _unitMenu(context, s.data),
          ),
        ],
      ),
      body: FutureBuilder<_Loaded>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('加载失败：${snapshot.error}'));
          }
          if (!snapshot.hasData) {
            return const LxLoadingView();
          }
          final loaded = snapshot.data!;
          final unit = loaded.unit;
          final progress = loaded.progress;
          final path = progress.path(unit);
          return Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 840),
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _SummaryCard(summary: UnitSummary.of(unit, progress)),
                  const SizedBox(height: 12),
                  // EN-T-490 ⑥：没有场景文字和角色时不画空白场景卡。
                  if (unit.scenario.isNotEmpty || unit.characters.isNotEmpty)
                    LxCard(
                      key: const ValueKey<String>('unit-scenario-card'),
                      padding: EdgeInsets.zero,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SvgPicture.asset(
                            bundle: englishBundle,
                            'assets/art/gate_bg.svg',
                            height: 140,
                            fit: BoxFit.cover,
                          ),
                          Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    for (final c in unit.characters)
                                      Tooltip(
                                        message: '${c.name}：${c.line}',
                                        child: SvgPicture.asset(
                                          bundle: englishBundle,
                                          c.asset,
                                          width: 56,
                                          height: 56,
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  unit.scenario,
                                  style: TextStyle(
                                    fontFamily: LxTheme.fontFamily,
                                    fontSize: 16,
                                    height: 1.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  _decorationStrip(
                    ownedDecorationIds(
                      unit: unit,
                      progress: progress,
                      chestDecorations: loaded.chestDecorations,
                    ),
                  ),
                  const SizedBox(height: 8),
                  LayoutBuilder(
                    builder: (context, c) {
                      // 手机宽度两列，宽屏四列；按钮不再被挤成逐字竖排。
                      final cols = c.maxWidth < 600 ? 2 : 4;
                      final w = (c.maxWidth - 8.0 * (cols - 1)) / cols - 0.5;
                      Widget entry({required Widget child}) =>
                          SizedBox(width: w, height: 56, child: child);
                      return Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          // 动画开场（EN-T-515）：有角色台词数据的单元播原开场故事；
                          // PEP 单元播本单元故事分镜（story_open_uN.json）；两者都没有就不显示入口，
                          // 不再进空白页。
                          if (unit.characters.isNotEmpty ||
                              _pepStoryPath(widget.assetPath) != null)
                            entry(
                              child: LxButton.secondary(
                                key: const ValueKey('unit-story-intro'),
                                label: '动画开场',
                                onPressed: () => Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => unit.characters.isNotEmpty
                                        ? StoryIntroPage(
                                            assetPath: widget.assetPath,
                                          )
                                        : StoryPlayerPage(
                                            title: '动画开场',
                                            storyPath: _pepStoryPath(
                                              widget.assetPath,
                                            )!,
                                            voiceOf:
                                                StoryRepository.pepOpenVoice,
                                          ),
                                  ),
                                ),
                              ),
                            ),
                          entry(
                            child: LxButton.secondary(
                              label: '小游戏',
                              onPressed: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) =>
                                      GameHubPage(assetPath: widget.assetPath),
                                ),
                              ),
                            ),
                          ),
                          // 知识点动画讲解：只有当前册 index.json 声明了 concepts 的单元才有（EN-T-209）。
                          if (englishConceptUnitAssets.contains(
                            widget.assetPath,
                          )) ...[
                            entry(
                              child: LxButton.secondary(
                                key: const ValueKey<String>('concept-entry'),
                                label: '新学讲解',
                                onPressed: () => Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => const ConceptListPage(),
                                  ),
                                ),
                              ),
                            ),
                          ],

                          entry(
                            child: LxButton.secondary(
                              key: const Key('open-question-types'),
                              label: '题型挑战',
                              onPressed: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => QuestionTypePage(
                                    assetPath: widget.assetPath,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 8),
                  if (widget.firstLevelLocked)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 8),
                      child: Text('完成上一单元的单元验收（90% 通过）后解锁本单元。'),
                    ),
                  for (var i = 0; i < path.length; i++)
                    _LevelTile(
                      level: path[i],
                      stars: progress.stars[path[i].id] ?? 0,
                      unlocked: _unlockedAt(path, i, progress),
                      onTap: _unlockedAt(path, i, progress)
                          ? () => _open(unit, progress, path[i])
                          : null,
                    ),
                  // 单元验收位于全部关卡之后。
                  if (unit.knowledgePoints.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    _acceptanceEntry(unit, progress),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// 首页的装饰展示（14.4）：已拥有的装饰摆在场景下方，没有则不显示。
Widget _decorationStrip(List<String> ids) {
  if (ids.isEmpty) return const SizedBox.shrink();
  return Padding(
    key: const ValueKey<String>('home-decorations'),
    padding: const EdgeInsets.only(top: 8),
    child: Wrap(
      spacing: 8,
      children: [
        for (final id in ids)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: LxColors.tileEdge, width: 2),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.home_work,
                  size: 18,
                  color: LxColors.textSecondary,
                ),
                const SizedBox(width: 6),
                Text(
                  decorationNames[id] ?? id,
                  style: TextStyle(
                    fontFamily: LxTheme.fontFamily,
                    fontSize: 14,
                    color: LxColors.text,
                  ),
                ),
              ],
            ),
          ),
      ],
    ),
  );
}

class _Loaded {
  const _Loaded(this.unit, this.progress, this.chestDecorations);
  final Unit unit;
  final Progress progress;
  final Set<String> chestDecorations;
}

/// 「闯」：单元 Boss、复习关、补救关；认词关等是「练」。课页的「闯」灯只认本课小测，名称上分开。
bool _isChallenge(Level l) =>
    l.isBoss || l.stage == Stage.review || l.stage == Stage.remediation;

class _LevelTile extends StatelessWidget {
  const _LevelTile({
    required this.level,
    required this.stars,
    required this.unlocked,
    required this.onTap,
  });

  final Level level;
  final int stars;
  final bool unlocked;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return LxCard(
      padding: EdgeInsets.zero,
      child: Material(
        type: MaterialType.transparency,
        child: ListTile(
          enabled: unlocked,
          onTap: onTap,
          minTileHeight: 64,
          titleTextStyle: theme.textTheme.titleMedium?.copyWith(
            fontSize: 16,
            color: unlocked ? null : LxColors.textSecondary,
          ),
          subtitleTextStyle: theme.textTheme.bodyMedium?.copyWith(fontSize: 13),
          leading: CircleAvatar(
            backgroundColor: unlocked
                ? theme.colorScheme.primary
                : LxColors.starOff,
            child: Icon(
              unlocked ? Icons.play_arrow : Icons.lock,
              color: unlocked
                  ? theme.colorScheme.onPrimary
                  : LxColors.textSecondary,
            ),
          ),
          title: Text(level.title),
          subtitle: Text(
            '${_isChallenge(level) ? '单元闯关 · ' : ''}${level.questions.length} 题 · 通过线 ${(level.passRate * 100).round()}%',
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var s = 1; s <= 3; s++)
                Icon(
                  Icons.star,
                  size: 18,
                  color: s <= stars ? LxColors.sun : LxColors.starOff,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 单元总结卡片：星星、学会的词、错题本，通关后显示祝贺。
class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.summary});

  final UnitSummary summary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return LxCard(
      color: summary.complete ? LxColors.correctBg : Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            summary.complete ? '单元通关！' : '单元进度',
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Text('星星 ${summary.starsEarned}/${summary.starsTotal}'),
          Text('学会的单词 ${summary.wordsLearned}/${summary.wordsTotal}'),
          Text('错题本 ${summary.missedLeft} 个待复习'),
        ],
      ),
    );
  }
}
