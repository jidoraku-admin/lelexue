// 第 1 单元「观察物体」的作答界面（学科内实现，#3）。
// 两种玩法共用一个界面：显示题干与选项，作答后给出对错反馈。
import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:shared/animation/animation.dart';
import 'package:shared/widgets/widgets.dart' hide XpBar;

import '../build/math_settlement.dart';
import '../learn/learn_data.dart';
import '../mastery/mastery_rules.dart';
import '../mastery/mastery_tracker.dart';
import '../layout/math_layout.dart';
import 'concept_animation.dart';
import 'practice_layout.dart';
import '../unlock/island1_intro.dart';
import 'judge.dart';
import 'worked_steps.dart';
import 'shishi_guide.dart';
import '../units/unit_concepts.dart';
import '../units/unit_manifest.dart';

class Unit01Page extends StatefulWidget {
  const Unit01Page({
    super.key,
    required this.items,
    this.applyItems = const [],
    this.tracker,
    this.onMasteryDrafts,
    this.service,
    this.showConcepts = true,
    this.spec,
    this.startInApply = false,
    this.guideOpening,
    this.learnLesson,
    this.onBackToLearn,
    this.autoAdvanceDelay,
    this.groupSize,
    this.initialIndex = 0,
    this.onPositionChanged,
    this.onItemResult,
    this.onSettled,
    this.lessonNo,
  });

  /// 课号（只用来找本课场景图与考点文字，不影响作答）。
  final int? lessonNo;

  /// 一组题数（MA-46-b：一组约 5 分钟）；为空则一次做完全部。
  /// 每题作答即记入掌握度，中途离开不丢进度；一组做完可「再来一组」。
  final int? groupSize;

  /// 续做位置（MA-46-b，A3）：从第几题继续；越界时夹到合法范围。
  final int initialIndex;

  /// 题号变化时回调（做完一组回 0），上层据此保存，随时退出不丢进度。
  final void Function(int index)? onPositionChanged;

  /// 每道题首次作答后回调（题号，是否答对），上层据此维护错题本（MA-46-e）。
  final void Function(String itemId, bool correct)? onItemResult;

  /// 进入结算页（一组做完）时回调，每个阶段只一次；参数＝是否应用挑战阶段（MA-187：课页灯据此点亮）。
  final void Function(bool applyPhase)? onSettled;

  /// 答对后自动进下一题的等待时长（MA-46-b）；为空则不自动进（仍可点「下一题」）。
  final Duration? autoAdvanceDelay;

  /// 本课学习数据（MA-46-b）：答错时可「回到学习」，结算页显示「本次学会了」。
  final LearnLesson? learnLesson;

  /// 答错后点「回到学习」：参数为要跳回的学习屏序号。
  final void Function(int screen)? onBackToLearn;

  /// 本课向导开场白（MA-44-a）；为空时用单元开场白。
  final String? guideOpening;

  /// 按课进入「应用挑战」步骤（MA-43-c）：直接从应用题开始。
  final bool startInApply;

  /// 单元清单项（向导开场白与答对文案）；为空时用第 1 单元默认。
  final UnitSpec? spec;

  /// 是否在 match_viewpoint 题前播概念动画（MA-03-i）；判题类测试可关。
  final bool showConcepts;

  /// S-12 动画服务；不传时用数学默认服务。
  final AnimationService? service;

  final List<Unit01Item> items;

  /// 2★ 应用题（MA-34，math.apply_choice）；1★ 题做完后可进入「应用挑战」。为空则不显示入口。
  final List<Unit01Item> applyItems;

  /// 掌握度记录（#3 F5）；不传时界面内部新建一个。
  final MasteryTracker? tracker;

  /// 有知识点新达到 1★ 时回调，草稿交数据平台发布（#92）。
  final void Function(List<MasteryDraft> drafts)? onMasteryDrafts;

  @override
  State<Unit01Page> createState() => _Unit01PageState();
}

class _Unit01PageState extends State<Unit01Page> {
  int _index = 0;
  String? _feedback;
  ShishiState _guide = ShishiState.idle;
  late final AnimationService _service =
      widget.service ?? buildMathAnimationService();

  /// 当前题是否已答对；答对后选项锁定，答错后允许立即重试（设计草案 §2「失败反馈」）。
  bool _solved = false;

  /// 连击：连续一次答对的题数（答错归零；不闪烁、无倒计时，0043）。
  int _streak = 0;

  /// 连续答错题数（只数首次作答；答对归零）。达 2 提示「先看一遍学习」。
  int _wrongRun = 0;

  /// 本组已答对的题号（「本次学会了」小结用）。
  final Set<String> _learned = {};

  /// 本组首次作答就答错的题号（结算页「错题」列表用，只展示、不参与判分）。
  final Set<String> _missed = {};

  /// 本轮（本组）首次作答的成绩；「再玩一组」「再来一组」时清零，结算页只用它（MA-184）。
  int _roundCorrect = 0;
  int _roundTotal = 0;

  /// 当前题已选错的选项（答错后标 ✗，并在旁边标出正确答案 ✓）。
  final Set<String> _wrongPicks = {};

  /// 题的唯一键：数据里 [Unit01Item.id] 是知识点编号、同点多题重复，不能当题号用。
  String _k(Unit01Item it) => it.sourceId ?? '${it.id}#${_base.indexOf(it)}';

  /// 当前题是否已记入掌握度。只记第一次作答，重试不重复计数，避免靠重试刷次数。
  bool _recorded = false;

  /// 本轮已播过的概念动画（每种只播一次）。
  final Set<ConceptKind> _played = {};

  /// 当前题答题前要播的概念动画；播完或跳过后取下一段或置空。
  ConceptKind? _concept;

  /// MA-32-b：第 2–7 单元的概念动画（每段只播一次）。
  UnitConcept? _unitConcept;
  final Set<String> _unitPlayed = {};

  @override
  void initState() {
    super.initState();
    _applyPhase = widget.startInApply;
    final n = (widget.startInApply ? widget.applyItems : widget.items).length;
    final start = n == 0 ? 0 : widget.initialIndex.clamp(0, n - 1);
    final size = widget.groupSize;
    if (!widget.startInApply && size != null && size > 0) {
      // 续做位置是全部题里的序号；分组时折算为「组起点＋组内序号」。
      _groupStart = start ~/ size * size;
      _index = start - _groupStart;
    } else {
      _index = start;
    }
    _maybeConcept();
  }

  /// match_viewpoint 题前：首次先播「视点换位」；k001、k004 另播一次「俯视」。
  void _maybeConcept() {
    _concept = null;
    _unitConcept = null;
    if (_applyPhase) return;
    if (!widget.showConcepts || _index >= _base.length) return;
    final item = _base[_index];
    if (item.game == 'observe_choice') {
      // MA-04-i：k006 六个面（MA-69：并排计数、遮挡已移出本册），各自答题前播一次。
      final uc = unitConceptForItem(item.id);
      // 这一段是第 1 单元「观察物体」的动画，其他单元的同号知识点不播（MA-44-a）。
      final isUnit1 = widget.spec?.viewpointConcepts ?? true;
      final kind = (uc != null || !isUnit1)
          ? null
          : switch (item.id.split('.').last) {
              'k006' => ConceptKind.cubeFaces,
              _ => null,
            };
      if (kind != null && _played.add(kind)) _concept = kind;
      if (uc != null && _unitPlayed.add(uc.key)) {
        _unitConcept = uc;
      }
      return;
    }
    if (item.game != 'match_viewpoint') return;
    final isTop = item.id.endsWith('.k001') || item.id.endsWith('.k004');
    for (final k in [ConceptKind.viewpoint, if (isTop) ConceptKind.topview]) {
      if (_played.add(k)) {
        _concept = k;
        return;
      }
    }
  }

  late final MasteryTracker _tracker = widget.tracker ?? MasteryTracker();

  /// 2★ 只统计应用题的作答（MA-18 定稿，mathLevel2Rule）。
  MasteryTracker _applyTracker = MasteryTracker(rule: mathLevel2Rule);

  /// 应用挑战本组答对的题号（结算页「学到了什么」用）。
  final Set<String> _applyLearned = {};

  /// false：1★ 题；true：应用挑战（2★）。
  bool _applyPhase = false;
  bool _settledPractice = false;
  bool _settledApply = false;

  void _notifySettled(bool apply, int total) {
    if (total <= 0 || widget.onSettled == null) return;
    if (apply ? _settledApply : _settledPractice) return;
    if (apply) {
      _settledApply = true;
    } else {
      _settledPractice = true;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onSettled?.call(apply);
    });
  }

  Timer? _autoTimer;

  /// 本组末尾再来一次（A2）：首次答错的题各追加一次到队尾；重做不计入掌握度。
  final List<Unit01Item> _retry = [];
  final Set<String> _requeued = {};

  /// 当前组在 [Unit01Page.items] 中的起点。
  int _groupStart = 0;

  /// 应用挑战「再玩一组」的轮换位移：本科应用题就这些，换一组＝换起点和顺序重来（MA-183）。
  int _applyStart = 0;

  List<Unit01Item> get _base {
    if (_applyPhase) {
      final all = widget.applyItems;
      if (_applyStart == 0 || all.isEmpty) return all;
      final k = _applyStart % all.length;
      return [...all.sublist(k), ...all.sublist(0, k)];
    }
    final size = widget.groupSize;
    if (size == null || size <= 0) return widget.items;
    final end = (_groupStart + size).clamp(0, widget.items.length);
    return widget.items.sublist(_groupStart, end);
  }

  int get _remaining => _applyPhase || widget.groupSize == null
      ? 0
      : widget.items.length - (_groupStart + _base.length);

  void _nextGroup() {
    setState(() {
      _groupStart += _base.length;
      _resetRound();
      _retry.clear();
      _index = 0;
      _feedback = null;
      _guide = ShishiState.idle;
      _solved = false;
      _recorded = false;
      _wrongPicks.clear();
      _maybeConcept();
    });
  }

  void _resetRound() {
    _roundCorrect = 0;
    _roundTotal = 0;
    _learned.clear();
    _missed.clear();
  }

  void _restartGroup() {
    setState(() {
      // 再玩一组换题（MA-185 ⑦）：有下一组就接着往后，到头了回到第一组；只有一组则原样重来。
      final size = widget.groupSize;
      if (size != null && size > 0 && widget.items.length > size) {
        final next = _groupStart + _base.length;
        _groupStart = next >= widget.items.length ? 0 : next;
      }
      _resetRound();
      _retry.clear();
      _index = 0;
      _feedback = null;
      _guide = ShishiState.idle;
      _solved = false;
      _recorded = false;
      _wrongPicks.clear();
      _maybeConcept();
    });
  }

  /// 应用挑战「再玩一组」：有下一组就换题，没有就从头再来；成绩只算新一组。
  void _replayApply() {
    setState(() {
      final all = widget.applyItems;
      // 换一组：从下一半开始，先做上一轮靠后的题；题少于 2 道时原样重来。
      if (all.length > 1) {
        _applyStart = (_applyStart + (all.length + 1) ~/ 2) % all.length;
      }
      _applyTracker = MasteryTracker(rule: mathLevel2Rule);
      _applyLearned.clear();
      _retry.clear();
      _requeued.clear();
      _index = 0;
      _feedback = null;
      _guide = ShishiState.idle;
      _solved = false;
      _recorded = false;
      _wrongPicks.clear();
    });
  }

  List<Unit01Item> get _items => [
    ..._base,
    ..._retry.where((i) => _applyPhase == widget.applyItems.contains(i)),
  ];

  @override
  void dispose() {
    _autoTimer?.cancel();
    super.dispose();
  }

  void _startApply() {
    setState(() {
      _applyPhase = true;
      _index = 0;
      _feedback = null;
      _guide = ShishiState.idle;
      _solved = false;
      _recorded = false;
      _wrongPicks.clear();
      _concept = null;
      _unitConcept = null;
    });
  }

  void _answer(Unit01Item item, String choice) {
    final ok = judgeChoice(item, choice);
    if (!ok) _wrongPicks.add(choice);
    _record(item, ok);
  }

  /// 填空题交卷（MA-94）：每个空一个输入框，全部填完才可提交。
  void _answerFill(Unit01Item item, List<String> values) =>
      _record(item, judgeFill(item, values));

  void _record(Unit01Item item, bool correct) {
    final isRetry = _index >= _base.length;
    if (!correct &&
        !isRetry &&
        widget.learnLesson != null &&
        widget.onBackToLearn != null &&
        _requeued.add(item.id)) {
      _retry.add(item);
    }
    if (!_recorded && !isRetry) {
      _streak = correct ? _streak + 1 : 0;
      _wrongRun = correct ? 0 : _wrongRun + 1;
      _recorded = true;
      if (!_applyPhase) {
        _roundTotal++;
        if (correct) {
          _roundCorrect++;
        } else {
          _missed.add(_k(item));
        }
      }
      final tracker = _applyPhase ? _applyTracker : _tracker;
      tracker.record(item.id, correct);
      widget.onItemResult?.call(item.id, correct);
      final drafts = tracker.takeNewDrafts();
      if (drafts.isNotEmpty) widget.onMasteryDrafts?.call(drafts);
    }
    if (correct) {
      (_applyPhase ? _applyLearned : _learned).add(_k(item));
      final delay = widget.autoAdvanceDelay;
      if (delay != null) {
        final at = _index;
        _autoTimer?.cancel();
        _autoTimer = Timer(delay, () {
          if (mounted && _index == at && _solved) _next();
        });
      }
    }
    final steps = correct ? null : workedSteps(item.prompt, item.answer);
    setState(() {
      _solved = correct;
      _guide = correct ? ShishiState.cheer : ShishiState.wrong;
      _feedback = correct
          ? (widget.spec ?? mathUnitManifest.first).correctText
          : [
              if (steps != null) '正确做法：$steps。',
              item.hint ?? '别着急，换个角度再看一次。',
            ].join('\n');
    });
  }

  /// 答错回链的目标屏：优先「方法小结」屏，没有则回第一屏。
  int _backScreen(LearnLesson l) {
    final i = l.screens.indexWhere((s) => s.type == 'method');
    return i < 0 ? 0 : i;
  }

  /// 随时停：跳到本阶段小结；已作答的题早已记入掌握度。
  void _pause() {
    _autoTimer?.cancel();
    // 一题没答就停：不出「别灰心」之类的 0 题结算，直接回到课（MA-106，C6）。
    final answered = (_applyPhase ? _applyTracker : _tracker).totalAttempts;
    if (answered == 0) {
      Navigator.of(context).maybePop();
      return;
    }
    setState(() {
      _index = _items.length;
      _feedback = null;
      _guide = ShishiState.idle;
      _solved = false;
      _concept = null;
      _unitConcept = null;
    });
  }

  void _next() {
    _autoTimer?.cancel();
    setState(() {
      _index++;
      _feedback = null;
      _guide = ShishiState.idle;
      _solved = false;
      _recorded = false;
      _wrongPicks.clear();
      _maybeConcept();
    });
    if (_applyPhase == widget.startInApply) {
      final total = (_applyPhase ? widget.applyItems : widget.items).length;
      final global = _applyPhase ? _index : _groupStart + _index;
      widget.onPositionChanged?.call(global >= total ? 0 : global);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_index >= _items.length) {
      final spec = widget.spec ?? mathUnitManifest.first;
      _notifySettled(
        _applyPhase,
        _applyPhase ? _applyTracker.totalAttempts : _roundTotal,
      );
      if (_applyPhase) {
        // MA-106：应用挑战结算也用共通结算页（乐乐、星级随首次正确率、下一步）。
        final flow = MathStepFlow.maybeOf(context);
        final applyReached =
            settlementStars(
              _applyTracker.totalCorrect,
              _applyTracker.totalAttempts,
            ) >=
            1;
        final applyReplay = (
          label: applyReached ? '再玩一组' : '再练一组',
          key: const Key('math-replay'),
          onTap: _replayApply,
        );
        final applyNext = flow?.onNext;
        final applyForward = applyNext != null
            ? (
                label: (flow?.isLast ?? false) ? '完成，回到课' : '下一步',
                key: const Key('math-settlement-next'),
                onTap: applyNext,
              )
            : (
                label: '回到课',
                key: const Key('math-back-lesson'),
                onTap: () => Navigator.of(context).maybePop(),
              );
        final applyPrimary = applyReached ? applyForward : applyReplay;
        final applyOther = applyReached ? applyReplay : applyForward;
        return Column(
          children: [
            Expanded(
              child: mathSettlementBody(
                firstTryCorrect: _applyTracker.totalCorrect,
                total: _applyTracker.totalAttempts,
                learned: mathLearnedItems([
                  for (final it in widget.applyItems)
                    if (_applyLearned.contains(_k(it)))
                      (title: it.prompt, hint: it.hint),
                ]),
              ),
            ),
            if (flow?.onNext != null)
              const Padding(
                key: Key('apply-next-hint'),
                padding: EdgeInsets.fromLTRB(24, 8, 24, 0),
                child: Text(
                  '下一步：这一课的练习都做完啦，回到课页看看下一课。',
                  textAlign: TextAlign.center,
                ),
              ),
            Text(
              '应用题答对 ${_applyTracker.totalCorrect} / ${_applyTracker.totalAttempts} 题',
              key: const Key('apply-summary'),
            ),
            Padding(
              key: const Key('settlement-bottom-bar'),
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 12,
                    runSpacing: 8,
                    children: [
                      SizedBox(
                        width: 300,
                        child: LxButton.secondary(
                          key: applyOther.key,
                          label: applyOther.label,
                          onPressed: applyOther.onTap,
                        ),
                      ),
                      SizedBox(
                        width: 300,
                        child: LxButton.primary(
                          key: applyPrimary.key,
                          label: applyPrimary.label,
                          onPressed: applyPrimary.onTap,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      }
      // MA-67：结算统一用共通 ResultScaffold（吉祥物、星级、奖励）。
      final flow = MathStepFlow.maybeOf(context);
      final info = practiceLessonInfo(spec.unitNo, widget.lessonNo);
      final reached = settlementStars(_roundCorrect, _roundTotal) >= 1;
      // 知识点＝题的 id（同点多题共用一个 id）；学会＝本组里该知识点至少有一道题最终答对。
      final learnedIds = {
        for (final it in _base)
          if (_learned.contains(_k(it))) it.id,
      };
      final retryLabel = '还要再练：${info.name ?? spec.title}';
      // 主按钮随成绩：没到 1★ 是「再练一组」；到了是「下一步：应用挑战」（没有应用题则「再来一组」/ 课内下一步）。
      final hasApply = widget.applyItems.isNotEmpty;
      final nextStep = flow?.onNext;
      final nextStepLabel = (flow?.isLast ?? false) ? '完成，回到课' : '下一步';
      final replay = (
        label: reached ? '再玩一组' : '再练一组',
        key: const Key('math-replay'),
        onTap: _restartGroup,
      );
      final forward = hasApply
          ? (
              label: '下一步：应用挑战',
              key: const Key('math-apply-start'),
              onTap: _startApply,
            )
          : _remaining > 0
          ? (
              label: '再来一组（还剩 $_remaining 题，随时可停）',
              key: const Key('math-next-group'),
              onTap: _nextGroup,
            )
          : nextStep != null
          ? (
              label: nextStepLabel,
              key: const Key('math-settlement-next'),
              onTap: nextStep,
            )
          : (
              label: '回到课',
              key: const Key('math-back-lesson'),
              onTap: () => Navigator.of(context).maybePop(),
            );
      final primary = reached ? forward : replay;
      final other = reached ? replay : forward;
      return Column(
        children: [
          Expanded(
            child: mathSettlementBody(
              firstTryCorrect: _roundCorrect,
              total: _roundTotal,
              rewardText: reached
                  ? (spec.finishText ?? '「${spec.title}」这一轮完成啦，下一站再见！')
                  : retryLabel,
              learnedTitle: '这一局的错题',
              learned: mathLearnedItems([
                // 只列首次答错的题和对应讲解；做对的不列。
                for (final it in _base)
                  if (_missed.contains(_k(it)))
                    (title: '错题：${it.prompt}', hint: it.hint),
              ]),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 4),
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: 12,
              children: [
                Text(
                  '本轮答对 $_roundCorrect / $_roundTotal 题',
                  key: const Key('summary'),
                  style: const TextStyle(
                    fontSize: 13,
                    color: LxColors.textSecondary,
                  ),
                ),
                Text(
                  reached
                      ? '本次学会了 ${learnedIds.length} 个知识点'
                      : '有 ${_missed.length} 道题要再练',
                  key: const Key('learned-summary'),
                  style: const TextStyle(
                    fontSize: 13,
                    color: LxColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          // 两个按钮固定在底栏：主按钮实心，另一个白底。
          Padding(
            key: const Key('settlement-bottom-bar'),
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    SizedBox(
                      width: 300,
                      child: LxButton.secondary(
                        key: other.key,
                        label: other.label,
                        onPressed: other.onTap,
                      ),
                    ),
                    SizedBox(
                      width: 300,
                      child: LxButton.primary(
                        key: primary.key,
                        label: primary.label,
                        onPressed: primary.onTap,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      );
    }
    final unitConcept = _unitConcept;
    if (unitConcept != null) {
      return UnitConceptAnimation(
        key: ValueKey('unit-concept-$_index-${unitConcept.key}'),
        concept: unitConcept,
        lessonNo: widget.lessonNo,
        service: widget.service,
        onDone: () => setState(_maybeConcept),
      );
    }
    final concept = _concept;
    if (concept != null) {
      return ConceptAnimation(
        key: ValueKey('concept-$_index-${concept.name}'),
        kind: concept,
        unitNo: widget.spec?.unitNo,
        lessonNo: widget.lessonNo,
        service: widget.service,
        onDone: () => setState(_maybeConcept),
      );
    }
    return _buildPractice(context, _items[_index]);
  }

  /// 答题页新版版面（只换样式）：题干与选项在一张卡里；答错的讲解与「回到学习」固定在卡下方同屏可见；
  /// 宽屏右栏放「本课进度」「本题考的知识点」。
  Widget _buildPractice(BuildContext context, Unit01Item item) {
    final wide = practiceIsWide(context);
    final spec = widget.spec ?? mathUnitManifest.first;
    final info = practiceLessonInfo(spec.unitNo, widget.lessonNo);
    final streakText = _streak >= 2
        ? Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              '连击 $_streak',
              key: const Key('streak'),
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: LxColors.textSecondary,
              ),
            ),
          )
        : null;
    final wrongNow = !_solved && _wrongPicks.isNotEmpty;
    PracticeOptionState optState(Unit01Item item, String option) {
      if (_wrongPicks.contains(option)) return PracticeOptionState.wrong;
      if (wrongNow && option == item.answer) return PracticeOptionState.correct;
      if (_solved && option == item.answer) return PracticeOptionState.correct;
      return PracticeOptionState.normal;
    }

    // 手机答完出反馈时：反馈钉在下面占大半屏，题卡收紧（选项压到 48 高），「你选的」和「正确的」同屏可见。
    final tight = !wide && _feedback != null;
    Widget cardOf(double minHeight) => LxCard(
      padding: EdgeInsets.all(wide ? 24 : 14),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 「先到这里」放右上角小字（A3）：作答已逐题记入掌握度，直接看小结，不丢进度。
          if (!tight)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                key: const Key('practice-pause'),
                onPressed: _pause,
                style: TextButton.styleFrom(
                  minimumSize: const Size(48, 36),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  foregroundColor: LxColors.textSecondary,
                  textStyle: const TextStyle(fontSize: 13),
                ),
                child: const Text('先到这里'),
              ),
            ),
          PracticeSceneStrip(
            unitNo: spec.unitNo,
            lessonNo: widget.lessonNo,
            height: wide ? (_feedback == null ? 96 : 64) : (tight ? 36 : 56),
            guide: ShishiGuide(service: _service, state: _guide),
            // 作答前只放鼓励，不说方法（方法一说等于先把答案说了）；答错后才出现方法提示。
            opening: Text(
              wrongNow
                  ? (widget.guideOpening ?? spec.guideOpening)
                  : '视视：慢慢看题，选一个你觉得对的答案。',
              key: const Key('guide-opening'),
              maxLines: tight ? 1 : 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: tight ? 13 : 15,
                fontWeight: FontWeight.w600,
                color: LxColors.text,
              ),
            ),
          ),
          // 题干与选项在卡里垂直居中，下半不留空。
          ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: (minHeight - 150).clamp(0.0, 4000.0),
            ),
            child: Align(
              alignment: Alignment.center,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(height: wide ? 16 : (tight ? 6 : 12)),
                  if (item.imageAsset != null) ...[
                    Center(
                      child: Image.asset(
                        item.imageAsset!,
                        key: const Key('prompt-image'),
                        height: wide ? 140 : 110,
                        errorBuilder: (_, _, _) => const SizedBox.shrink(),
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                  Text(
                    item.prompt,
                    key: const Key('prompt'),
                    textAlign: wide ? TextAlign.center : TextAlign.start,
                    style: TextStyle(
                      fontSize: wide ? 38 : (tight ? 20 : 22),
                      fontWeight: FontWeight.w800,
                      height: 1.35,
                      color: LxColors.text,
                    ),
                  ),
                  SizedBox(height: wide ? 28 : (tight ? 8 : 16)),
                  if (item.isFill)
                    _FillInput(
                      key: ValueKey('fill-$_index-${item.id}'),
                      blanks: item.blanks!.length,
                      locked: _solved,
                      onSubmit: (values) => _answerFill(item, values),
                    )
                  else
                    MathOptionGrid(
                      children: [
                        for (final option in displayOptions(item))
                          PracticeOption(
                            key: Key('option-$option'),
                            label: option,
                            big: wide,
                            compact: tight,
                            state: optState(item, option),
                            onTap: _solved ? null : () => _answer(item, option),
                          ),
                      ],
                    ),
                  SizedBox(height: wide ? 16 : (tight ? 0 : 8)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
    final canLearnBack =
        widget.learnLesson != null && widget.onBackToLearn != null;
    // 答完后固定在题卡下方的反馈区：讲解、「我知道了/下一题」、「回到学习」同屏可见。
    final Widget? feedback = _feedback == null
        ? null
        : Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 答错直接翻出讲解卡（不出失败画面，0043）；答对仍是一句话。v2 反馈面板（MA-50-b）。
              if (_solved)
                FeedbackSheet.correct(
                  key: const Key('feedback'),
                  message: _feedback!,
                )
              else
                FeedbackSheet.explain(
                  key: const Key('feedback'),
                  message: _feedback!,
                  onContinue: _next,
                ),
              if (!_solved && _wrongRun >= 2 && canLearnBack) ...[
                const SizedBox(height: 6),
                const Text(
                  '连着两题没答对，先看一遍学习再来，不着急。',
                  key: Key('wrong-run-hint'),
                  style: TextStyle(fontSize: 14, color: LxColors.textSecondary),
                ),
              ],
              if (!_solved && canLearnBack) ...[
                const SizedBox(height: 8),
                LxButton.secondary(
                  key: const Key('learn-back'),
                  onPressed: () =>
                      widget.onBackToLearn!(_backScreen(widget.learnLesson!)),
                  label: '回到学习',
                ),
              ],
              // MA-185 ⑥：答错时讲解卡自带「我知道了」继续键，不再并排放第二个前进键。
              if (_solved) ...[
                const SizedBox(height: 8),
                LxButton.primary(
                  key: const Key('math-next-item'),
                  onPressed: _next,
                  label: '下一题',
                ),
              ],
            ],
          );
    // 题号固定「第 i / 本组题数」；补的「再练」题另算，不改总数、不让环倒退。
    final total = _base.length;
    final inRetry = _index >= _base.length;
    final retryNo = inRetry ? _index - _base.length + 1 : 0;
    final done = _index.clamp(0, total);
    final main = Column(
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, c) => SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (tight && streakText != null) streakText,
                  if (!wide && !tight) ...[
                    _NarrowInfo(
                      done: done,
                      total: total,
                      retryNo: retryNo,
                      unitTitle: spec.title,
                      lessonName: info.name,
                      streak: streakText,
                    ),
                    const SizedBox(height: 8),
                  ],
                  cardOf(
                    wide && feedback == null
                        ? (c.maxHeight - 48).clamp(0.0, 4000.0)
                        : 0,
                  ),
                  // 宽屏：反馈卡紧跟题卡、同宽同圆角，一起滚，题卡底边不被截断。
                  if (wide && feedback != null) ...[
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(LxTheme.cardRadius),
                      child: feedback,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        if (!wide && feedback != null) ...[const SizedBox(height: 8), feedback],
      ],
    );
    if (!wide) return main;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(flex: 7, child: main),
        const SizedBox(width: 20),
        Expanded(
          flex: 4,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PracticeSideCard(
                  title: '本课进度',
                  child: PracticeProgressBody(
                    done: done,
                    total: total,
                    streak: streakText,
                    retryNo: retryNo,
                  ),
                ),
                const SizedBox(height: 16),
                PracticeSideCard(
                  title: '本题考的知识点',
                  child: PracticeKnowledgeBody(
                    unitTitle: spec.title,
                    lessonName: info.name,
                    goal: info.goal,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// 窄屏顶部一行：进度条 + 本题考点（小字）。
class _NarrowInfo extends StatelessWidget {
  const _NarrowInfo({
    required this.done,
    required this.total,
    required this.retryNo,
    required this.unitTitle,
    required this.lessonName,
    required this.streak,
  });
  final int done;
  final int total;
  final int retryNo;
  final String unitTitle;
  final String? lessonName;
  final Widget? streak;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: total <= 0 ? 0 : done / total,
                minHeight: 8,
                backgroundColor: LxColors.tileEdge,
                color: LxColors.subjectColor('math'),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Text(
            retryNo > 0
                ? '再练 $retryNo 题'
                : '第 ${(done + 1).clamp(1, total)} / $total 题',
            style: const TextStyle(fontSize: 13, color: LxColors.textSecondary),
          ),
          if (streak != null) ...[const SizedBox(width: 8), streak!],
        ],
      ),
      const SizedBox(height: 4),
      Text(
        '考点：${lessonName ?? unitTitle}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 13, color: LxColors.textSecondary),
      ),
    ],
  );
}

/// 数字输入/填空作答区（MA-94）：按空数给输入框，全部有内容才能提交；答对后锁定。
class _FillInput extends StatefulWidget {
  const _FillInput({
    super.key,
    required this.blanks,
    required this.locked,
    required this.onSubmit,
  });

  final int blanks;
  final bool locked;
  final void Function(List<String> values) onSubmit;

  @override
  State<_FillInput> createState() => _FillInputState();
}

class _FillInputState extends State<_FillInput> {
  late final List<TextEditingController> _controllers = [
    for (var i = 0; i < widget.blanks; i++) TextEditingController(),
  ];

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  bool get _ready => _controllers.every((c) => c.text.trim().isNotEmpty);

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (var i = 0; i < _controllers.length; i++) ...[
        if (widget.locked)
          Text('第 ${i + 1} 空：${_controllers[i].text}', key: Key('fill-done-$i'))
        else
          LxTextField(
            key: Key('fill-$i'),
            controller: _controllers[i],
            hint: '第 ${i + 1} 空',
            keyboardType: TextInputType.number,
            onChanged: (_) => setState(() {}),
          ),
        const SizedBox(height: 8),
      ],
      LxButton.primary(
        key: const Key('fill-submit'),
        label: '提交',
        onPressed: widget.locked || !_ready
            ? null
            : () => widget.onSubmit([for (final c in _controllers) c.text]),
      ),
    ],
  );
}
