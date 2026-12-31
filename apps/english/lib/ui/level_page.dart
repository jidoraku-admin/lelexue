import '../data/english_assets.dart';
import '../feedback_entry.dart';

import 'dart:async';

import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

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
import '../domain/question_error_explanation.dart';
import '../domain/learned_summary.dart';
import '../domain/immediate_feedback.dart';
import 'error_explanation_card.dart';
import '../data/speech_player.dart';
import 'english_session.dart';
import 'question_type_page.dart';
import 'spell_pad.dart';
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
      child: LessonScaffold(
        subject: 'english',
        title: level.title,
        // 「闯」定义：认词关等归练；单元 Boss、复习关、补救关归闯，页眉亮第三段。
        phase:
            (level.stage == Stage.boss ||
                level.stage == Stage.review ||
                level.stage == Stage.remediation)
            ? 2
            : 1,
        onClose: () => Navigator.of(context).maybePop(),
        report: englishReportButton(gameId: 'level'),
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.onGoLearn != null && !run.finished)
              Align(
                alignment: Alignment.centerRight,
                child: LxButton.secondary(
                  key: const ValueKey<String>('go-learn'),
                  label: '先去学',
                  expand: false,
                  onPressed: widget.onGoLearn,
                ),
              ),
            Expanded(
              child: run.finished ? _result(context) : _question(context),
            ),
          ],
        ),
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
            LxCard(
              large: true,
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
                        color: LxColors.text,
                      ),
                    ),
                  // 配图旁始终带文字题干：图慢、缺图时题干卡片也不空白（EN-T-324）。
                  if (_showPicture(q) && q.prompt.trim().isNotEmpty)
                    const SizedBox(height: 12),
                  if (q.prompt.trim().isNotEmpty || !_showPicture(q))
                    Text(
                      q.prompt,
                      key: const ValueKey('question-prompt'),
                      style: theme.textTheme.headlineSmall,
                      textAlign: TextAlign.center,
                    ),
                  if (!_showPicture(q) && isEnglish(q.prompt))
                    LxIconButton(
                      tooltip: '播放',
                      icon: Icons.volume_up,
                      onPressed: () => _speech.speak(q.prompt),
                    ),
                ],
              ),
            ),
          const SizedBox(height: 16),
          if (_spellMode(q))
            SpellPad(
              key: ValueKey('spell-${run.index}-${q.id}'),
              word: q.options[q.answer],
              enabled: !run.lastCorrect,
              // 点错一张牌记一次错（与选错同一条路径）；拼完记答对。
              onWrong: () => _choose(
                q.options.indexWhere((o) => o != q.options[q.answer]),
              ),
              onDone: () => _choose(q.answer),
            )
          else
            for (var i = 0; i < q.options.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: AnimatedScale(
                  scale: run.lastCorrect && run.lastChoice == i ? 1.04 : 1.0,
                  duration: const Duration(milliseconds: 200),
                  child: ChoiceTile(
                    key: ValueKey('option-$i'),
                    subject: 'english',
                    label: q.options[i],
                    state: _optionState(i),
                    onTap: run.lastCorrect ? null : () => _choose(i),
                  ),
                ),
              ),
          const SizedBox(height: 12),
          if (run.feedback != null)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: run.lastCorrect
                    ? LxColors.correctBg
                    : LxColors.explainBg,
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
                        style: TextStyle(
                          fontFamily: LxTheme.fontFamily,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  Text(
                    run.feedback!,
                    style: TextStyle(
                      fontFamily: LxTheme.fontFamily,
                      fontSize: 16,
                    ),
                  ),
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
                style: TextStyle(
                  fontFamily: LxTheme.fontFamily,
                  fontSize: 14,
                  color: LxColors.brandEdge,
                ),
              ),
            ),
          if (run.feedback != null && !run.lastCorrect) _wrongCards(q),
          if (_canUseHint)
            LxButton.secondary(
              key: const ValueKey('use-hint'),
              label: '看提示（本题最多 1★）',
              onPressed: () => setState(run.useHint),
            ),
          if (run.assistedHint && !run.hintUsedOnCurrent)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(
                '没关系，慢慢来，这一题给你一个小提示。',
                key: ValueKey('assist-encourage'),
                style: TextStyle(
                  fontFamily: LxTheme.fontFamily,
                  fontSize: 14,
                  color: LxColors.correct,
                ),
              ),
            ),
          if (run.hintUsedOnCurrent || run.assistedHint)
            Container(
              key: const ValueKey('hint-text'),
              margin: const EdgeInsets.only(top: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: LxColors.explainBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text('提示：${q.hint}'),
            ),
          if (_canUseCard)
            LxButton.secondary(
              key: const ValueKey('use-skill-card'),
              label: '使用技能卡（本题不计星）',
              onPressed: () => setState(run.useSkillCard),
            ),
          if (run.cardUsedOnCurrent)
            Container(
              key: const ValueKey('skill-card-hint'),
              margin: const EdgeInsets.only(top: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: LxColors.background,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text('技能卡提示：${q.explanation}'),
            ),
          const SizedBox(height: 16),
          if (run.lastCorrect)
            LxButton.primary(
              key: const ValueKey('next'),
              label: run.index + 1 == total ? '完成' : '下一题',
              onPressed: _next,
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
        style: TextStyle(
          fontFamily: LxTheme.fontFamily,
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  KnowledgePoint? _pointOf(Question q) => widget.knowledgePoints
      .where((k) => k.id == q.knowledgePointId)
      .firstOrNull;

  /// 答错时的讲解卡（WBS 7.3～7.5）：预写错因卡 + 本题知识点对应的语法小讲解。
  Widget _wrongCards(Question q) {
    final content = learnContentForUnit(widget.store.unitCode);
    final kind = errorKindForStage(widget.level.stage);
    // EN-T-465：先按本题生成讲解（题目是什么、选了什么、该选什么），没有再退回单元泛讲解。
    final ee =
        explanationForQuestion(
          q,
          run.lastChoice,
          kind: kind,
          vocab: content?.vocab ?? const [],
          spelled: _spellMode(q),
        ) ??
        content?.errorBank.lookup(kind);
    if (content == null && ee == null) return const SizedBox.shrink();
    final pattern = widget.knowledgePoints
        .where((k) => k.id == q.knowledgePointId)
        .map((k) => k.pattern)
        .firstOrNull;
    final notes = pattern == null || content == null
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
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: LxCard(
              key: ValueKey('grammar-note-${n.id}'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(n.point, style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text(n.explanation),
                ],
              ),
            ),
          ),
      ],
    );
  }

  /// 看图拼词（EN-T-566）：看图题里答案是 3～7 个字母的单词时，约一半换成动手拼写。
  /// 按题号确定（同一题每次一样），不影响判分与掌握记录。
  bool _spellMode(Question q) =>
      _showPicture(q) &&
      q.answer >= 0 &&
      q.answer < q.options.length &&
      canSpell(q.options[q.answer]) &&
      q.options.length > 1 &&
      q.id.codeUnits.fold<int>(0, (a, c) => a + c).isEven;

  /// 看图选词用在有专门图标、或有自制插画的词上（颜色、动物等原先没有图标的词也配图）；都没有的词保留文字题面。
  bool _showPicture(Question q) =>
      q.picture != null &&
      (hasDedicatedIcon(q.picture!) ||
          wordArtOrIllustration(q.picture!) != null);

  bool get _isDialogue =>
      widget.level.stage == Stage.sentence || widget.level.stage == Stage.use;

  Character? get _speaker {
    if (widget.characters.isEmpty) return null;
    return widget.characters[run.index % widget.characters.length];
  }

  ChoiceState _optionState(int i) {
    if (run.lastChoice != i) return ChoiceState.normal;
    if (run.lastCorrect) return ChoiceState.correct;
    return _wrongFlash ? ChoiceState.selected : ChoiceState.normal;
  }

  /// Boss 没过关：不给星、不写「做得不错」；主按钮直接进「补一补」，返回地图用白底。
  Widget _bossNotPassed(BuildContext context) {
    final theme = Theme.of(context);
    final total = widget.level.questions.length;
    final missed = run.missed.toList();
    void startRemediation() {
      Navigator.of(context).pushReplacement<bool, bool>(
        MaterialPageRoute(
          builder: (_) => LevelPage(
            level: Level(
              id: Progress.remediationId,
              stage: Stage.remediation,
              title: '补一补',
              questions: missed,
              passRate: 1.0,
            ),
            progress: widget.progress,
            store: widget.store,
            characters: widget.characters,
            knowledgePoints: widget.knowledgePoints,
            unitAssetPath: widget.unitAssetPath,
            autoAdvanceDelay: widget.autoAdvanceDelay,
          ),
        ),
      );
    }

    return Center(
      child: SingleChildScrollView(
        key: const ValueKey('level-settlement'),
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Center(child: Mascot(MascotPose.think, size: 96)),
              const SizedBox(height: 8),
              Text(
                '这次还没过关',
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              Text(
                '一次答对 ${run.firstTryCorrect} / $total 题，${_needMoreText()}',
                key: const ValueKey('boss-need-more'),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                '有 ${missed.length} 个薄弱题要补一补，补好后再挑战 Boss。',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              LxButton.primary(
                key: const ValueKey('boss-start-remediation'),
                label: '先补这 ${missed.length} 题',
                onPressed: startRemediation,
              ),
              const SizedBox(height: 8),
              LxButton.secondary(
                key: const ValueKey('boss-back-to-map'),
                label: '返回地图',
                onPressed: () => Navigator.of(context).pop(true),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 没过关时的提示：说清还差几题到通关线，不再写含糊的「差一点」（星级只反映首次正确率）。
  String _needMoreText() {
    final total = widget.level.questions.length;
    final need = (widget.level.passRate * total).ceil();
    final gap = (need - run.firstTryCorrect).clamp(1, total);
    return '再答对 $gap 题就能通关';
  }

  /// 统一结算页（EN-T-400）：乐乐、星级随首次正确率、返回地图、「这一局学到了什么」。
  /// 过关状态用提示条显示；Boss 说明、题型加练与立即再挑战放在结算面板下方。
  Widget _result(BuildContext context) {
    final passed = run.passed;
    final isBoss = widget.level.isBoss;
    if (isBoss && !passed && run.missed.isNotEmpty) {
      return _bossNotPassed(context);
    }
    final learnedNames = learnedPointNames(
      run.firstAnswers,
      widget.knowledgePoints,
    );
    final learned = <SettlementLearnedItem>[
      for (final k in widget.knowledgePoints)
        if (learnedNames.contains(k.name))
          SettlementLearnedItem(title: k.name, explanation: k.pattern),
    ];
    final notes = <String>[
      if (_combo.showKnowledgeUsed) '你用上了新的知识',
      if (learnedNames.isNotEmpty) '本次学会了：${learnedNames.join('、')}',
      if (passed && isBoss) '单元 Boss 通过！回到地图查看单元总结。',
      if (!passed && isBoss) '需要补一补 ${run.missed.length} 个薄弱题，补好后再挑战 Boss。',
    ];
    return Column(
      children: [
        Expanded(
          child: SettlementPanel(
            key: const ValueKey('level-settlement'),
            firstTryCorrect: run.firstTryCorrect,
            total: widget.level.questions.length,
            completed: passed,
            rewardText: passed ? '过关！' : _needMoreText(),
            learned: learned,
            pinActions: true,
            nextLabel: '返回地图',
            onNext: () => Navigator.of(context).pop(true),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final n in notes)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    n,
                    key: n == '你用上了新的知识'
                        ? const ValueKey('knowledge-used')
                        : n.startsWith('本次学会了')
                        ? const ValueKey('learned-summary')
                        : null,
                    textAlign: TextAlign.center,
                  ),
                ),
              if (passed && widget.unitAssetPath != null)
                LxButton.secondary(
                  key: const Key('level-question-types'),
                  label: '题型加练',
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          QuestionTypePage(assetPath: widget.unitAssetPath!),
                    ),
                  ),
                ),
              if (!passed && !(isBoss && run.missed.isNotEmpty))
                LxButton.secondary(label: '立即再挑战', onPressed: _restart),
            ],
          ),
        ),
      ],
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
        SvgPicture.asset(
          bundle: englishBundle,
          speaker.asset,
          width: 72,
          height: 72,
        ),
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
                  border: Border.all(color: LxColors.tileEdge, width: 2),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(text, style: theme.textTheme.titleMedium),
                    ),
                    if (onPlay != null)
                      LxIconButton(
                        tooltip: '播放',
                        icon: Icons.volume_up,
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
