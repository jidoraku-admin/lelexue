import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/subject_code.dart';
import 'package:shared/core/stage.dart';
import 'package:shared/core/user_id.dart';
import 'package:shared/game_kit/game_kit.dart';
import 'package:shared/progress/persistent_progress_storage.dart';
import 'package:shared/progress/progress_store.dart';

import 'data/concept_animations.dart';
import 'data/mastery_sender.dart';
import 'data/story_loader.dart';
import 'data/unit_loader.dart';
import 'domain/chinese_growth.dart';
import 'domain/chinese_progress.dart';
import 'domain/chinese_unit1_adapter.dart';
import 'domain/http_minor_state_transport.dart';
import 'domain/knowledge_map.dart';
import 'domain/mastery.dart';
import 'domain/mastery_publisher.dart';
import 'domain/minor_mode.dart';
import 'domain/radical_pick_adapter.dart';
import 'domain/review_book.dart';
import 'domain/textbook_toc.dart';
import 'domain/sentence_fill_adapter.dart';
import 'domain/word_chain_session.dart';
import 'ui/concept_animation_page.dart';
import 'ui/growth_panel.dart';
import 'ui/match_page.dart';
import 'ui/minor_mode_scope.dart';
import 'ui/radical_grid_page.dart';
import 'ui/radical_pick_page.dart';
import 'ui/reading_page.dart';
import 'ui/sentence_fill_page.dart';
import 'ui/story_page.dart';
import 'ui/word_chain_page.dart';

/// 读取逐题知识点映射（CH-60-c）；读不到时退回空映射（作答走兜底编号）。
Future<ChineseKnowledgeMap> loadChineseKnowledgeMap() async {
  for (final k in [
    'packages/lelexue_chinese/assets/data/chinese-knowledge-points.json',
    'assets/data/chinese-knowledge-points.json',
  ]) {
    try {
      return ChineseKnowledgeMap.fromJson(
        jsonDecode(await rootBundle.loadString(k)) as Map<String, dynamic>,
      );
    } catch (_) {}
  }
  return const ChineseKnowledgeMap.empty();
}

/// 读取掌握度规则（CH-IN-1）：先带包前缀（hub 依赖引用），再不带。
Future<ChineseMastery> loadChineseMastery() async {
  Future<Map<String, dynamic>> read(String n) async {
    Object? last;
    for (final k in [
      'packages/lelexue_chinese/mastery-rules/$n',
      'mastery-rules/$n',
    ]) {
      try {
        return jsonDecode(await rootBundle.loadString(k))
            as Map<String, dynamic>;
      } catch (e) {
        last = e;
      }
    }
    throw last!;
  }

  return ChineseMastery.fromJson(
    await read('chinese.json'),
    await read('chinese-xp.json'),
  );
}

/// 默认起始单元（0025：第一单元做精；第 2–8 单元数据已导入，按单元顺序开放）。
const currentChineseUnit = 1;

/// 已导入数据的单元数（CH-22、CH-33～CH-38）。
const chineseUnitCount = 8;

/// 测试环境全部解锁（S-45-z 真人反馈 2026-12-14：测试阶段先不上锁）。
/// 构建时传 `--dart-define=LELEXUE_UNLOCK_ALL=true` 打开；正式版不传，仍按单元顺序开放。
const chineseUnlockAll = bool.fromEnvironment('LELEXUE_UNLOCK_ALL');

/// 单元的学习步骤（chinese.md 第 1 节：字义与词义 → 句中运用 → 举一反三 → 分析主要意思）。
/// 单元内全部步骤通关，即完成本单元验收，开放下一单元（chinese.md 第 1 节「验收」）。
const List<String> chineseSteps = [
  'match',
  'radical',
  'wordchain',
  'sentence',
  'falling',
  'transfer',
  'reading',
];

/// 单元对应的剧情章：第 1 单元为第 1–3 章，第 N 单元（N≥2）为第 N+2 章（CH-50）。
List<int> storyChaptersOf(int unit) => unit == 1 ? const [1, 2, 3] : [unit + 2];

/// hub 调用的语文入口（契约 #141 第 2 节）。
///
/// 只接收 [userId] 与 [subject]，返回时调用 [onExit]，由 hub 回到入口页。
/// [userId] 由入口保存，供学习进度与计分按 UserId 存取（CH-17-b）。
/// [loader]、[wordChainLoader] 只用于第 1 单元，供测试注入；其他单元按单元号读取。
/// 可选 [stage] 为学生资料中的学段（0029 第 3 条）；null 表示用学科自身起步学段。当前不改变内容（S-19-c）。
Widget buildSubjectEntry({
  required UserId userId,
  required SubjectCode subject,
  required VoidCallback onExit,
  Stage? stage,
  Future<ChineseUnitData> Function()? loader,
  AnswerReporter? onAnswer,
  Future<StoryChapter> Function(int chapter)? storyLoader,
  Future<List<WordChainRound>> Function()? wordChainLoader,
  Future<ChineseMastery> Function()? masteryLoader,
  ProgressStorage? storage,
  ChineseMasterySender? masterySender,
  Future<ChineseKnowledgeMap> Function()? knowledgeMapLoader,
  MinorStateTransport? minorStateTransport,
  DateTime Function()? clock,
}) {
  return ChineseEntry(
    userId: userId,
    onExit: onExit,
    loader: loader ?? () => loadUnitData(currentChineseUnit),
    onAnswer: onAnswer ?? (_) {},
    storyLoader: storyLoader ?? loadStoryChapter,
    wordChainLoader:
        wordChainLoader ?? () => loadWordChainRounds(currentChineseUnit),
    masteryLoader: masteryLoader ?? loadChineseMastery,
    // CH-60-e：默认取 hub 注入的持久化存储（S-47-a），重启不清空；未注入时回退进程内存储。
    storage: storage ?? ProgressStorageHolder.current,
    masterySender: masterySender ?? createMasterySender(),
    knowledgeMapLoader: knowledgeMapLoader ?? loadChineseKnowledgeMap,
    minorStateTransport: minorStateTransport ?? createMinorStateTransport(),
    clock: clock ?? DateTime.now,
  );
}

class ChineseEntry extends StatefulWidget {
  const ChineseEntry({
    super.key,
    required this.userId,
    required this.onExit,
    required this.loader,
    required this.onAnswer,
    required this.storyLoader,
    required this.wordChainLoader,
    this.masteryLoader = loadChineseMastery,
    this.unitLoader = loadUnitData,
    this.unitWordChainLoader = loadWordChainRounds,
    this.storage,
    this.masterySender,
    this.knowledgeMapLoader = loadChineseKnowledgeMap,
    this.minorStateTransport,
    this.clock = DateTime.now,
    this.unlockAll = chineseUnlockAll,
  });

  final UserId userId;

  /// 全部单元直接开放（测试环境；默认取 [chineseUnlockAll]）。
  final bool unlockAll;
  final VoidCallback onExit;

  /// 第 1 单元数据读取（测试可注入）。
  final Future<ChineseUnitData> Function() loader;
  final AnswerReporter onAnswer;
  final Future<StoryChapter> Function(int chapter) storyLoader;

  /// 第 1 单元词语接龙读取（测试可注入）。
  final Future<List<WordChainRound>> Function() wordChainLoader;
  final Future<ChineseMastery> Function() masteryLoader;

  /// 第 2–8 单元数据读取。
  final Future<ChineseUnitData> Function(int unit) unitLoader;
  final Future<List<WordChainRound>> Function(int unit) unitWordChainLoader;

  /// 单元进度与成长记录存储；为空则不持久化（仍在本次会话内生效）。
  final ProgressStorage? storage;

  /// 掌握事件发送函数（数据平台 D-18b）；为空则只入队、不发送。
  final ChineseMasterySender? masterySender;
  final Future<ChineseKnowledgeMap> Function() knowledgeMapLoader;

  /// 身份服务 minor-state 读取；为 null（地址未配置）时按未成年人处理（CH-60-d）。
  final MinorStateTransport? minorStateTransport;

  /// 当前时间（复习调度按日历日；测试可注入）。
  final DateTime Function() clock;

  @override
  State<ChineseEntry> createState() => _ChineseEntryState();
}

class _ChineseEntryState extends State<ChineseEntry> {
  int _unit = currentChineseUnit;
  late Future<ChineseUnitData> _data = _loadUnit(_unit);
  late final Future<ChineseMastery> _mastery = widget.masteryLoader();
  ChineseMastery? _m;
  ChineseKnowledgeMap _kp = const ChineseKnowledgeMap.empty();
  late final ChineseMasteryPublisher _publisher = ChineseMasteryPublisher(
    userId: widget.userId,
    sender: widget.masterySender ?? (_) async => throw StateError('no sender'),
  );

  /// 各单元已通关的步骤。
  final Map<int, Set<String>> _done = {};
  ChineseGrowth _growth = ChineseGrowth();
  ChineseProgressRepository? _progressRepo;
  ChineseGrowthRepository? _growthRepo;
  final ChineseReviewBook _book = ChineseReviewBook();
  ChineseReviewBookRepository? _bookRepo;

  Future<ChineseUnitData> _loadUnit(int unit) =>
      unit == currentChineseUnit ? widget.loader() : widget.unitLoader(unit);

  Future<List<WordChainRound>> _loadWordChain(int unit) =>
      unit == currentChineseUnit
      ? widget.wordChainLoader()
      : widget.unitWordChainLoader(unit);

  @override
  void initState() {
    super.initState();
    _mastery.then((m) {
      if (mounted) setState(() => _m = m);
    }, onError: (_) {});
    widget.knowledgeMapLoader().then((k) {
      if (mounted) setState(() => _kp = k);
    }, onError: (_) {});
    final storage = widget.storage;
    if (storage == null) return;
    final pr = ChineseProgressRepository(storage, userId: widget.userId);
    final gr = ChineseGrowthRepository(storage, userId: widget.userId);
    _progressRepo = pr;
    _growthRepo = gr;
    final br = ChineseReviewBookRepository(storage, userId: widget.userId);
    _bookRepo = br;
    () async {
      final disk = await br.load();
      if (mounted) setState(() => _book.absorb(disk));
      final done = <int, Set<String>>{};
      for (var u = 1; u <= chineseUnitCount; u++) {
        done[u] = (await pr.load(u)).completedSteps;
      }
      final g = await gr.load();
      if (!mounted) return;
      setState(() {
        for (final e in done.entries) {
          (_done[e.key] ??= {}).addAll(e.value);
        }
        if (_growth.totalXp == 0 && _growth.states.isEmpty) _growth = g;
      });
    }();
  }

  bool _unitComplete(int unit) =>
      chineseSteps.every((s) => _done[unit]?.contains(s) ?? false);

  bool _unlocked(int unit) =>
      widget.unlockAll || unit == 1 || _unitComplete(unit - 1);

  void _selectUnit(int unit) {
    if (unit == _unit || !_unlocked(unit)) return;
    setState(() {
      _unit = unit;
      _data = _loadUnit(unit);
    });
  }

  /// 作答：先交给外部回调，再按「单元·步骤」计入成长（经验只来自掌握，0022 第 3 条）。
  AnswerReporter _reporter(int unit, String step) => (a) {
    widget.onAnswer(a);
    final m = _m;
    if (m == null) return;
    final kp = _kp.kpFor(unit, step, a.itemId);
    final now = widget.clock();
    var u = _growth.record(m, kp, step, a.correct);
    // 间隔复习（CH-60-d）：已登记且今日到期的知识点，攒满一批结算；通过则判 3★。
    final batch = _book.recordAnswer(kp, a.correct, now);
    if (batch != null) {
      final r = _growth.recordReview(
        m,
        kp,
        passed: _book.passed(batch.correct, batch.total),
        at: now,
      );
      u = MasteryUpdate(
        state: r.state,
        newStars: [...u.newStars, ...r.newStars],
        xpGained: u.xpGained + r.xpGained,
      );
    }
    // 首次达到 2★：登记复习（次日起到期）。
    if ((_growth.states[kp]?.stars ?? 0) >= 2 && _book.scheduleOf(kp) == null) {
      _book.registerMastered(kp, now);
    }
    _growthRepo?.save(_growth);
    _bookRepo?.save(_book);
    if (u.newStars.isNotEmpty) {
      _publisher.enqueueUpdate(kp, u);
      if (widget.masterySender != null) _publisher.flush();
    }
    if ((u.xpGained > 0 || batch != null) && mounted) setState(() {});
  };

  void _complete(int unit, String step) {
    final steps = _done[unit] ??= {};
    if (!steps.add(step)) return;
    _progressRepo?.completeStep(unit, step);
    if (!mounted) return;
    setState(() {});
    if (_unitComplete(unit) && unit < chineseUnitCount) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(
          key: const ValueKey('unit-unlocked-toast'),
          content: Text('第 $unit 单元全部通关，第 ${unit + 1} 单元已开放！'),
        ),
      );
    }
  }

  void _push(Widget page) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

  Widget _storyButton(BuildContext context, int chapter) {
    return ElevatedButton(
      key: ValueKey('story-ch$chapter'),
      onPressed: () => _push(
        FutureBuilder<StoryChapter>(
          future: widget.storyLoader(chapter),
          builder: (context, snap) {
            final c = snap.data;
            if (c != null) return StoryPage(chapter: c);
            return Scaffold(
              appBar: AppBar(),
              body: Center(
                child: snap.hasError
                    ? const Text('剧情加载失败，请稍后再试')
                    : const CircularProgressIndicator(),
              ),
            );
          },
        ),
      ),
      child: Text(chineseStoryLabel(chapter)),
    );
  }

  Widget _stepButton(String step, String label, VoidCallback onPressed) {
    final done = _done[_unit]?.contains(step) ?? false;
    final stars = _growth.starsOf(_kp, _unit, step);
    final anim = conceptAnimationFor(step);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Expanded(
            child: ElevatedButton.icon(
              key: ValueKey('step-$step'),
              onPressed: onPressed,
              icon: Icon(
                done ? Icons.check_circle : Icons.radio_button_unchecked,
                key: ValueKey('step-$step-${done ? 'done' : 'todo'}'),
              ),
              label: Text(stars > 0 ? '$label  ${'★' * stars}' : label),
            ),
          ),
          if (anim != null)
            TextButton(
              key: ValueKey('anim-$step'),
              // 首次进入不强制播放，学生主动点「看动画」（脚本：交互与接入约束）。
              onPressed: () => _push(ConceptAnimationPage(animation: anim)),
              child: const Text('看动画'),
            ),
        ],
      ),
    );
  }

  Widget _unitBar() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (var u = 1; u <= chineseUnitCount; u++)
          ChoiceChip(
            key: ValueKey('unit-$u'),
            label: Text(
              _unlocked(u)
                  ? (_unitComplete(u)
                        ? '${chineseUnitLabel(u)} ✓'
                        : chineseUnitLabel(u))
                  : '${chineseUnitLabel(u)} 🔒',
            ),
            selected: u == _unit,
            onSelected: _unlocked(u) ? (_) => _selectUnit(u) : null,
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final unit = _unit;
    return MinorModeScope(
      userId: widget.userId.value,
      transport: widget.minorStateTransport,
      child: PopScope(
        // 由本入口接管返回：先通知 hub，再由 hub 移除本路由。
        canPop: false,
        onPopInvokedWithResult: (didPop, result) {
          if (!didPop) widget.onExit();
        },
        child: Scaffold(
          appBar: AppBar(
            title: const Text('乐乐学·语文'),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back),
              tooltip: '返回',
              onPressed: widget.onExit,
            ),
          ),
          body: FutureBuilder<ChineseUnitData>(
            key: ValueKey('unit-body-$unit'),
            future: _data,
            builder: (context, snap) {
              if (snap.hasError) {
                return const Center(child: Text('题目加载失败，请稍后再试'));
              }
              final data = snap.data;
              if (data == null) {
                return const Center(child: CircularProgressIndicator());
              }
              final m = _m;
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _unitBar(),
                  const SizedBox(height: 12),
                  if (MinorModeScope.of(context).noticeText != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(
                        MinorModeScope.of(context).noticeText!,
                        key: const ValueKey('minor-notice'),
                      ),
                    ),
                  if (_book
                      .planToday(widget.clock())
                      .knowledgePointIds
                      .isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(
                        '今日有 ${_book.planToday(widget.clock()).knowledgePointIds.length} 个知识点该复习了：再玩一遍对应的步骤，答满 $reviewBatch 题就算一次复习',
                        key: const ValueKey('review-due'),
                      ),
                    ),
                  Text(
                    '三年级上册 · ${chineseUnitLabel(data.unit)}',
                    key: const ValueKey('unit-title'),
                  ),
                  // 单元下列课次与课题（课本目录，S-45-z 真人反馈）。
                  Wrap(
                    key: const ValueKey('unit-lessons'),
                    spacing: 16,
                    children: [
                      for (final l
                          in chineseTextbookLessons[data.unit] ??
                              const <TextbookLesson>[])
                        Text(l.label, key: ValueKey('lesson-${l.no}')),
                    ],
                  ),
                  Text(
                    '已通关 ${_done[unit]?.length ?? 0} / ${chineseSteps.length} 步；全部通关后开放下一单元',
                    key: const ValueKey('unit-progress'),
                  ),
                  const SizedBox(height: 12),
                  // 成长面板（CH-IN-1）：经验来自本入口的作答（按单元·步骤判定星级）。
                  if (m != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: GrowthPanel(
                        key: const ValueKey('growth-panel'),
                        mastery: m,
                        totalXp: _growth.totalXp,
                      ),
                    ),
                  for (final c in storyChaptersOf(unit)) ...[
                    _storyButton(context, c),
                    const SizedBox(height: 12),
                  ],
                  _stepButton(
                    'match',
                    '第一步 字义与词义：字音配对',
                    () => _push(
                      MatchPage(
                        config: buildMatchConfig(
                          data,
                          _reporter(unit, 'match'),
                        ),
                        onComplete: () => _complete(unit, 'match'),
                      ),
                    ),
                  ),
                  _stepButton(
                    'radical',
                    '第一步 字义与词义：偏旁选字',
                    () => _push(
                      RadicalPickPage(
                        config: buildRadicalPickConfig(
                          data,
                          _reporter(unit, 'radical'),
                        ),
                        onComplete: () => _complete(unit, 'radical'),
                      ),
                    ),
                  ),
                  _stepButton(
                    'wordchain',
                    '第一步 字义与词义：词语接龙',
                    () => _push(
                      FutureBuilder<List<WordChainRound>>(
                        future: _loadWordChain(unit),
                        builder: (context, snap) {
                          final rounds = snap.data;
                          if (rounds != null) {
                            return WordChainPage(
                              rounds: rounds,
                              onAnswer: _reporter(unit, 'wordchain'),
                              onComplete: () => _complete(unit, 'wordchain'),
                            );
                          }
                          return Scaffold(
                            appBar: AppBar(),
                            body: Center(
                              child: snap.hasError
                                  ? const Text('题目加载失败，请稍后再试')
                                  : const CircularProgressIndicator(),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  _stepButton(
                    'sentence',
                    '第二步 句中运用：选词填空',
                    () => _push(
                      SentenceFillPage(
                        config: buildSentenceFillConfig(
                          data,
                          _reporter(unit, 'sentence'),
                        ),
                        onComplete: () => _complete(unit, 'sentence'),
                      ),
                    ),
                  ),
                  _stepButton(
                    'falling',
                    '第三步 举一反三：找字（点出偏旁一致的字）',
                    () => _push(
                      RadicalGridPage(
                        config: buildFallingConfig(
                          data,
                          _reporter(unit, 'falling'),
                        ),
                        question: data.fallingQuestion,
                        onComplete: () => _complete(unit, 'falling'),
                      ),
                    ),
                  ),
                  _stepButton(
                    'transfer',
                    '第三步 举一反三：选词迁移',
                    () => _push(
                      SentenceFillPage(
                        title: '举一反三 · 选词',
                        config: buildTransferConfig(
                          data,
                          _reporter(unit, 'transfer'),
                        ),
                        onComplete: () => _complete(unit, 'transfer'),
                      ),
                    ),
                  ),
                  _stepButton(
                    'reading',
                    '第四步 分析内容主要意思：阅读选择',
                    () => _push(
                      ReadingPage(
                        data: data.reading,
                        onAnswer: _reporter(unit, 'reading'),
                        onComplete: () => _complete(unit, 'reading'),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
