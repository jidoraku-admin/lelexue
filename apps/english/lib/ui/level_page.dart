import 'dart:async';

import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/combo_crit.dart';
import '../domain/collection_content.dart';
import '../domain/level_run.dart';
import '../domain/skill_card.dart';
import '../domain/progress.dart';
import '../data/analytics_recorder.dart';
import '../data/mastery_publisher.dart';
import '../data/progress_store.dart';
import '../domain/analytics.dart';
import '../domain/unit.dart';
import '../domain/grammar_note.dart';
import '../domain/knowledge_points.dart';
import '../domain/learn_content.dart';
import '../domain/learned_summary.dart';
import '../domain/immediate_feedback.dart';
import 'error_explanation_card.dart';
import '../data/speech_player.dart';
import 'english_session.dart';
import 'question_type_page.dart';
import 'word_icon.dart';

/// 关卡页：逐题作答，答错即时讲解，结束后结算并保存进度。
/// 返回 true 表示进度已变化，地图需要刷新。
class LevelPage extends StatefulWidget {
  const LevelPage({
    super.key,
    required this.level,
    required this.progress,
    required this.store,
    this.characters = const [],
    this.knowledgePoints = const [],
    this.unitAssetPath,
    this.onBackToLearn,
    this.onGoLearn,
    this.autoAdvanceDelay = const Duration(milliseconds: 800),
  });

  final Level level;
  final Progress progress;
  final ProgressStore store;

  /// 单元角色。句型关与运用关里，题目由角色轮流说出。
  final List<Character> characters;

  /// 单元知识点，答错时用来找对应的语法小讲解。
  final List<KnowledgePoint> knowledgePoints;

  /// 单元题库路径。给出时，过关结算页提供「题型加练」入口（WBS 25.3）。
  final String? unitAssetPath;

  /// 答错讲解卡「回到学习」：按本关阶段跳回学习关对应屏；不给则不显示按钮。
  final void Function(Stage stage)? onBackToLearn;

  /// 练习页顶部「先去学」入口（设计 §3）：不给则不显示。
  final VoidCallback? onGoLearn;

  /// 答对后自动进下一题的停留时间（设计 §5 A3）；null 表示不自动，只能点「下一题」。
  final Duration? autoAdvanceDelay;

  @override
  State<LevelPage> createState() => _LevelPageState();
}

class _LevelPageState extends State<LevelPage> {
  late LevelRun run = LevelRun(widget.level);
  bool saved = false;
  final SpeechPlayer _speech = SpeechPlayer();

  /// 连击与暴击（WBS 15.2）：只影响提示文字，不加 XP、不影响判分。
  /// 运用关（Stage.use）的新语境题按 3★ 迁移题计暴击。
  final ComboCritTracker _combo = ComboCritTracker();
  ComboFeedback? _comboFeedback;

  /// 错误选项的红色提示停留 1.5 秒后淡去；讲解文字保留，直到选中正确选项。
  static const _wrongFlashDuration = Duration(milliseconds: 1500);
  bool _wrongFlash = false;
  Timer? _wrongTimer;
  Timer? _advanceTimer;

  /// 已拥有的技能卡（知识点 id），进入关卡时按进度推导。
  late final Set<String> _ownedCards = ownedSkillCards(widget.progress);

  /// 本关是否允许用卡：Boss 战不可用，复习关按复习场景，其余按练习场景。
  SkillCardContext get _cardContext => widget.level.isBoss
      ? SkillCardContext.boss
      : widget.level.id == Progress.reviewId
      ? SkillCardContext.review
      : SkillCardContext.practice;

  bool get _canUseHint =>
      !run.lastCorrect && !run.hintUsedOnCurrent && run.current.hint != null;

  bool get _canUseCard {
    final kp = run.current.knowledgePointId;
    return kp != null &&
        !run.lastCorrect &&
        !run.cardUsedOnCurrent &&
        canUseSkillCard(
          context: _cardContext,
          knowledgePointId: kp,
          owned: _ownedCards,
        );
  }

  /// 中途退出不丢进度（设计 §5：随时可停）：已作答的首次结果与错题先存下，
  /// 不记星级、不发掌握事件，星级与判定仍只在整关做完时结算。
  void _savePartial() {
    if (run.finished || saved || run.firstAnswers.isEmpty) return;
    saved = true;
    final progress = widget.progress;
    progress.recordAttempts(widget.level.id, run.firstAnswers, DateTime.now());
    progress.addMissed(run.missed.map((q) => q.id));
    unawaited(widget.store.save(progress));
  }

  @override
  void dispose() {
    _savePartial();
    _wrongTimer?.cancel();
    _advanceTimer?.cancel();
    _speech.dispose();
    super.dispose();
  }

  void _choose(int i) {
    if (run.lastCorrect || run.finished) return;
    final firstTry = run.firstAnswers.length;
    final ok = run.answer(i);
    if (run.firstAnswers.length > firstTry) {
      // 只记每题首次作答，连击在首次答错时中断。
      _comboFeedback = _combo.record(
        correct: ok,
        isTransfer: run.level.stage == Stage.use,
      );
    }
    _wrongTimer?.cancel();
    _wrongFlash = !ok;
    if (!ok) {
      _wrongTimer = Timer(_wrongFlashDuration, () {
        if (mounted) setState(() => _wrongFlash = false);
      });
    }
    setState(() {});
    final delay = widget.autoAdvanceDelay;
    if (ok && delay != null) {
      _advanceTimer?.cancel();
      _advanceTimer = Timer(delay, () {
        if (mounted && run.lastCorrect && !run.finished) _next();
      });
    }
    if (ok && isEnglish(run.current.options[i])) {
      _speech.speak(run.current.options[i]);
    }
  }

  void _next() {
    _advanceTimer?.cancel();
    setState(() => run.next());
    if (run.finished) _settle();
  }

  Future<void> _settle() async {
    if (saved) return;
    saved = true;
    final progress = widget.progress;
    final level = widget.level;
    progress.record(level.id, run.stars);
    final now = DateTime.now();
    progress.recordAttempts(level.id, run.firstAnswers, now);
    progress.applyMastery(now);
    if (level.id == Progress.reviewId) {
      // 间隔复习：复习关的首次作答更新对应知识点的排程（features §4）。
      progress.applyReviewRun(run.firstAnswers, now);
      // 记录本次复习组合，下次抽题时避开（WBS 10.3）。
      progress.lastReviewIds
        ..clear()
        ..addAll(level.questions.map((q) => q.id));
    }
    if (level.id == Progress.remediationId && run.passed) {
      progress.remediation.clear();
      progress.remediationCleared = true;
      progress.stars.remove(Progress.remediationId);
    }
    if (level.id == Progress.reviewId) {
      // 复习关中答对的题目从错题本移除，答错的继续保留。
      progress.clearMissed(
        level.questions
            .map((q) => q.id)
            .where((id) => !run.missed.any((m) => m.id == id)),
      );
      progress.addMissed(run.missed.map((q) => q.id));
    } else {
      progress.addMissed(run.missed.map((q) => q.id));
    }
    if (level.isBoss) progress.recordBossRun(passed: run.passed);
    if (level.isBoss && !run.passed) {
      progress.remediation
        ..clear()
        ..addAll(run.missed.map((q) => q.id));
    }
    await widget.store.save(progress);
    await _publishMastery(progress);
    _track(level, run);
  }

  /// 10.4 判定后发布掌握事件：有发送函数与身份才发；成功的条目出队后再存一次。失败不影响结算。
  Future<void> _publishMastery(Progress progress) async {
    if (!mounted) return;
    final sender = EnglishSession.masterySenderOf(context);
    if (sender == null || progress.pendingAchievements.isEmpty) return;
    final identity = EnglishSession.identityOf(context);
    final sent = await MasteryPublisher(
      identity: identity,
      sender: sender,
    ).flush(progress);
    if (sent > 0) await widget.store.save(progress);
  }

  /// 埋点：练习提交每次都记；复习关与补救关另记对应事件。失败不影响结算。
  void _track(Level level, LevelRun run) {
    final unitCode = widget.store.unitCode;
    final correct = run.firstAnswers.where((a) => a.correct).length;
    final questions = run.firstAnswers.length;
    final recorder = AnalyticsRecorder.instance;
    unawaited(
      recorder.track(
        AnalyticsEventType.practiceSubmit,
        unitCode: unitCode,
        props: {
          'levelId': level.id,
          'questions': questions,
          'correct': correct,
        },
      ),
    );
    if (level.id == Progress.reviewId) {
      unawaited(
        recorder.track(
          AnalyticsEventType.reviewComplete,
          unitCode: unitCode,
          props: {
            'levelId': level.id,
            'questions': questions,
            'correct': correct,
          },
        ),
      );
    }
    if (level.id == Progress.remediationId) {
      unawaited(
        recorder.track(
          AnalyticsEventType.remediationComplete,
          unitCode: unitCode,
          props: {'source': 'level', 'passed': run.passed},
        ),
      );
    }
  }

  void _restart() {
    setState(() {
      run = LevelRun(widget.level);
      saved = false;
      _combo.reset();
      _comboFeedback = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final level = widget.level;
    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(level.title),
          actions: [
            if (widget.onGoLearn != null && !run.finished)
              TextButton(
                key: const ValueKey<String>('go-learn'),
                onPressed: widget.onGoLearn,
                child: const Text('先去学'),
              ),
          ],
        ),
        body: run.finished ? _result(context) : _question(context),
      ),
    );
  }

  Widget _question(BuildContext context) {
    final q = run.current;
    final total = run.totalCount;
    final theme = Theme.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LinearProgressIndicator(value: run.index / total),
          const SizedBox(height: 8),
          Text(
            run.inRetry
                ? '再来一次 ${run.index - run.baseCount + 1} / ${total - run.baseCount}'
                : '第 ${run.index + 1} / $total 题',
            key: const ValueKey('question-counter'),
            textAlign: TextAlign.right,
          ),
          const SizedBox(height: 16),
          if (_isDialogue && _speaker != null)
            _Dialogue(
              speaker: _speaker!,
              text: q.prompt,
              onPlay: isEnglish(q.prompt)
                  ? () => _speech.speak(q.prompt)
                  : null,
            )
          else
            Card(
              color: theme.colorScheme.primaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    if (_showPicture(q))
                      // 看图选词：静态图标作为题面，不做动画。
                      Semantics(
                        label: '看图选词',
                        child: wordPicture(
                          q.picture!,
                          size: 96,
                          color: theme.colorScheme.onPrimaryContainer,
                        ),
                      )
                    else
                      Text(
                        q.prompt,
                        style: theme.textTheme.headlineSmall,
                        textAlign: TextAlign.center,
                      ),
                    if (!_showPicture(q) && isEnglish(q.prompt))
                      IconButton(
                        tooltip: '播放',
                        icon: const Icon(Icons.volume_up),
                        onPressed: () => _speech.speak(q.prompt),
                      ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 16),
          for (var i = 0; i < q.options.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: AnimatedScale(
                scale: run.lastCorrect && run.lastChoice == i ? 1.04 : 1.0,
                duration: const Duration(milliseconds: 200),
                child: FilledButton.tonal(
                  key: ValueKey('option-$i'),
                  onPressed: run.lastCorrect ? null : () => _choose(i),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    backgroundColor: _optionColor(theme, i),
                  ),
                  child: Text(
                    q.options[i],
                    style: const TextStyle(fontSize: 18),
                  ),
                ),
              ),
            ),
          const SizedBox(height: 12),
          if (run.feedback != null)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: run.lastCorrect
                    ? Colors.green.shade50
                    : Colors.orange.shade50,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 即时反馈（WBS 15.1，game-design §9.1）：答错先指向知识点，再给题目讲解。
                  if (!run.lastCorrect && _pointOf(q) != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        buildImmediateFeedback(
                          correct: false,
                          explanation: '',
                          knowledgePoint: _pointOf(q),
                        ).headline,
                        key: const ValueKey('feedback-knowledge-point'),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  Text(run.feedback!, style: const TextStyle(fontSize: 16)),
                ],
              ),
            ),
          if (run.lastCorrect && _comboFeedback != null) _comboBanner(),
          if (run.extraExplain && !run.lastCorrect)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(
                '这个知识点连续错了两题，先把讲解再看一遍，后面的题会简单一些。',
                key: ValueKey('difficulty-explain'),
                style: TextStyle(fontSize: 14, color: Colors.deepOrange),
              ),
            ),
          if (run.feedback != null && !run.lastCorrect) _wrongCards(q),
          if (_canUseHint)
            OutlinedButton.icon(
              key: const ValueKey('use-hint'),
              onPressed: () => setState(run.useHint),
              icon: const Icon(Icons.lightbulb_outline),
              label: const Text('看提示（本题最多 1★）'),
            ),
          if (run.assistedHint && !run.hintUsedOnCurrent)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(
                '没关系，慢慢来，这一题给你一个小提示。',
                key: ValueKey('assist-encourage'),
                style: TextStyle(fontSize: 14, color: Colors.teal),
              ),
            ),
          if (run.hintUsedOnCurrent || run.assistedHint)
            Container(
              key: const ValueKey('hint-text'),
              margin: const EdgeInsets.only(top: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.amber.shade50,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text('提示：${q.hint}'),
            ),
          if (_canUseCard)
            OutlinedButton.icon(
              key: const ValueKey('use-skill-card'),
              onPressed: () => setState(run.useSkillCard),
              icon: const Icon(Icons.style),
              label: const Text('使用技能卡（本题不计星）'),
            ),
          if (run.cardUsedOnCurrent)
            Container(
              key: const ValueKey('skill-card-hint'),
              margin: const EdgeInsets.only(top: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text('技能卡提示：${q.explanation}'),
            ),
          const SizedBox(height: 16),
          if (run.lastCorrect)
            FilledButton(
              key: const ValueKey('next'),
              onPressed: _next,
              child: Text(run.index + 1 == total ? '完成' : '下一题'),
            ),
        ],
      ),
    );
  }

  Widget _comboBanner() {
    final f = _comboFeedback!;
    final parts = <String>[
      if (f.showCombo) '${f.streak} 连击！',
      if (f.isCrit) '暴击！',
    ];
    if (parts.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Text(
        parts.join(' '),
        key: const ValueKey('combo-banner'),
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
      ),
    );
  }

  KnowledgePoint? _pointOf(Question q) => widget.knowledgePoints
      .where((k) => k.id == q.knowledgePointId)
      .firstOrNull;

  /// 答错时的讲解卡（WBS 7.3～7.5）：预写错因卡 + 本题知识点对应的语法小讲解。
  Widget _wrongCards(Question q) {
    if (widget.knowledgePoints.isEmpty) return const SizedBox.shrink();
    final content = learnContentFromData(
      knowledgePoints: widget.knowledgePoints,
    );
    final ee = content.errorBank.lookup(errorKindForStage(widget.level.stage));
    final pattern = widget.knowledgePoints
        .where((k) => k.id == q.knowledgePointId)
        .map((k) => k.pattern)
        .firstOrNull;
    final notes = pattern == null
        ? const <GrammarNote>[]
        : grammarNotesForPattern(pattern, content.grammar);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (ee != null)
          ErrorExplanationCard(
            explanation: ee,
            onBackToLearn: widget.onBackToLearn == null
                ? null
                : () => widget.onBackToLearn!(widget.level.stage),
          ),
        for (final n in notes)
          Card(
            key: ValueKey('grammar-note-${n.id}'),
            child: ListTile(
              title: Text(n.point),
              subtitle: Text(n.explanation),
            ),
          ),
      ],
    );
  }

  /// 看图选词只在有专门图标的词上使用；没有图标的词保留文字题面。
  bool _showPicture(Question q) =>
      q.picture != null && hasDedicatedIcon(q.picture!);

  bool get _isDialogue =>
      widget.level.stage == Stage.sentence || widget.level.stage == Stage.use;

  Character? get _speaker {
    if (widget.characters.isEmpty) return null;
    return widget.characters[run.index % widget.characters.length];
  }

  Color? _optionColor(ThemeData theme, int i) {
    if (run.lastChoice != i) return null;
    if (!run.lastCorrect && !_wrongFlash) return null;
    return run.lastCorrect ? Colors.green.shade200 : Colors.orange.shade200;
  }

  Widget _result(BuildContext context) {
    final theme = Theme.of(context);
    final passed = run.passed;
    final isBoss = widget.level.isBoss;
    final learned = learnedPointNames(run.firstAnswers, widget.knowledgePoints);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var s = 1; s <= 3; s++)
                  _StarPop(
                    delay: Duration(milliseconds: 250 * (s - 1)),
                    lit: s <= run.stars,
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              passed ? '过关！' : '差一点，再挑战一次',
              style: theme.textTheme.headlineMedium,
            ),
            const SizedBox(height: 8),
            Text(
              '首次作答正确率 ${run.percent}%（通过线 ${(widget.level.passRate * 100).round()}%）',
            ),
            if (_combo.showKnowledgeUsed) ...[
              const SizedBox(height: 8),
              const Text('你用上了新的知识', key: ValueKey('knowledge-used')),
            ],
            if (learned.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                '本次学会了：${learned.join('、')}',
                key: const ValueKey('learned-summary'),
                textAlign: TextAlign.center,
              ),
            ],
            if (passed && isBoss) ...[
              const SizedBox(height: 12),
              const Text('单元 Boss 通过！回到地图查看单元总结。', textAlign: TextAlign.center),
            ],
            if (!passed && isBoss) ...[
              const SizedBox(height: 12),
              Text(
                '需要补救 ${run.missed.length} 个薄弱题，补救通过后再挑战 Boss。',
                textAlign: TextAlign.center,
              ),
            ],
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('返回地图'),
            ),
            const SizedBox(height: 8),
            if (passed && widget.unitAssetPath != null) ...[
              OutlinedButton(
                key: const Key('level-question-types'),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) =>
                        QuestionTypePage(assetPath: widget.unitAssetPath!),
                  ),
                ),
                child: const Text('题型加练'),
              ),
              const SizedBox(height: 8),
            ],
            if (!passed && !(isBoss && run.missed.isNotEmpty))
              OutlinedButton(onPressed: _restart, child: const Text('立即再挑战')),
          ],
        ),
      ),
    );
  }
}

/// 对话气泡：角色说出题目。
class _Dialogue extends StatelessWidget {
  const _Dialogue({required this.speaker, required this.text, this.onPlay});

  final Character speaker;
  final String text;
  final VoidCallback? onPlay;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        SvgPicture.asset(speaker.asset, width: 72, height: 72),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(speaker.name, style: theme.textTheme.labelLarge),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(16),
                    topRight: Radius.circular(16),
                    bottomRight: Radius.circular(16),
                  ),
                  border: Border.all(color: theme.colorScheme.outline),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(text, style: theme.textTheme.titleMedium),
                    ),
                    if (onPlay != null)
                      IconButton(
                        tooltip: '播放',
                        icon: const Icon(Icons.volume_up),
                        onPressed: onPlay,
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// 结算星星：依次弹出，点亮的星星金色、带弹性放大。
class _StarPop extends StatefulWidget {
  const _StarPop({required this.delay, required this.lit});

  final Duration delay;
  final bool lit;

  @override
  State<_StarPop> createState() => _StarPopState();
}

class _StarPopState extends State<_StarPop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 500),
  );

  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(widget.delay, () {
      if (mounted) _c.forward();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: CurvedAnimation(parent: _c, curve: Curves.elasticOut),
      child: Icon(
        Icons.star,
        size: 48,
        color: widget.lit ? Colors.amber : Colors.grey.shade300,
      ),
    );
  }
}
