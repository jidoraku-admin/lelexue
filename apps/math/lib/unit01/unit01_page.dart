// 第 1 单元「观察物体」的作答界面（学科内实现，#3）。
// 两种玩法共用一个界面：显示题干与选项，作答后给出对错反馈。
import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:shared/animation/animation.dart';
import 'package:shared/mastery_loop.dart';
import 'package:shared/widgets/widgets.dart' hide XpBar;

import '../build/math_settlement.dart';
import '../learn/learn_data.dart';
import '../mastery/mastery_rules.dart';
import '../mastery/mastery_tracker.dart';
import '../layout/math_layout.dart';
import 'concept_animation.dart';
import '../unlock/island1_intro.dart';
import 'judge.dart';
import 'shishi_guide.dart';
import '../units/unit_concepts.dart';
import '../units/unit_manifest.dart';
import 'apply_rounds.dart';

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
    this.onItemAnswered,
    this.onSettled,
    this.variantItems = const [],
    this.onLessonSummary,
    this.initialApplyCorrect = 0,
    this.initialApplyTotal = 0,
    this.onApplyCarryChanged,
  });

  /// 应用挑战分局续做时，前面各局已累计的首次答对数与作答数（0 表示从头做）。
  final int initialApplyCorrect;
  final int initialApplyTotal;

  /// 应用挑战累计成绩变化时回调（答对数，作答数），上层据此保存，退出再进入不丢星。
  final void Function(int correct, int total)? onApplyCarryChanged;

  /// 备用题（MA-205，数据里 variant:true）：不进首轮主序列；答错后补做同一知识点的另一道题时用。
  final List<Unit01Item> variantItems;

  /// 课末（基础练习结算）按知识点小结回调，每次只一次；上层据此登记间隔复习（MA-208）。
  final void Function(LessonSummary summary)? onLessonSummary;

  /// 一组题数（MA-46-b：一组约 5 分钟）；为空则一次做完全部。
  /// 每题作答即记入掌握度，中途离开不丢进度；一组做完可「再来一组」。
  final int? groupSize;

  /// 续做位置（MA-46-b，A3）：从第几题继续；越界时夹到合法范围。
  final int initialIndex;

  /// 题号变化时回调（做完一组回 0），上层据此保存，随时退出不丢进度。
  final void Function(int index)? onPositionChanged;

  /// 每道题首次作答后回调（题号，是否答对），上层据此维护错题本（MA-46-e）。
  final void Function(String itemId, bool correct)? onItemResult;

  /// 同 [onItemResult]，但给整题（含 itemId 与 kpId）。
  final void Function(Unit01Item item, bool correct)? onItemAnswered;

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

  /// 本组已答对的题号 itemId（小结「本次答对了 N 道题」和「学到了什么」列表用，MA-203）。
  final Set<String> _learned = {};

  /// 本轮（本组）首次作答的成绩；「再玩一组」「再来一组」时清零，结算页只用它（MA-184）。
  int _roundCorrect = 0;
  int _roundTotal = 0;

  /// 每课掌握闭环（共用组件）：记录每次作答，答错时给同点另一道没做过的题，课末按点小结（MA-205/208）。
  final MasteryRun _run = MasteryRun();

  bool _summaryReported = false;

  /// 同一知识点下可用来补做的题（不含本组首轮题）：先备用题，再排在本组之外的本课同点题。
  List<Unit01Item> _poolOf(String kp) {
    final inGroup = {for (final i in _base) i.itemId};
    return [
      for (final i in widget.variantItems)
        if (i.kpId == kp) i,
      if (!_applyPhase)
        for (final i in widget.items)
          if (i.kpId == kp && !inGroup.contains(i.itemId)) i,
    ];
  }

  /// 当前题是否已记入掌握度。只记第一次作答，重试不重复计数，避免靠重试刷次数。
  bool _recorded = false;

  /// 当前题孩子点的选项：答对标绿勾，答错标描边叉，让人一眼看出点了哪个、对不对。
  String? _picked;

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
    if (widget.startInApply) {
      // 应用挑战分局：续做位置是全部局拼起来的序号，折算为「第几局＋局内序号」。
      var rest = start;
      final rounds = _applyRoundList;
      var r = 0;
      while (r < rounds.length - 1 && rest >= rounds[r].length) {
        rest -= rounds[r].length;
        r++;
      }
      _applyRound = r;
      _index = rest;
      if (r > 0 || rest > 0) {
        _carryCorrect = widget.initialApplyCorrect;
        _carryTotal = widget.initialApplyTotal;
      }
    } else if (!widget.startInApply && size != null && size > 0) {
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
    if (!widget.showConcepts || _index >= _seqLen) return;
    final item = _items[_index];
    if (_isExtra(item)) return;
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

  void _notifySettled(bool apply, int correct, int total) {
    if (total <= 0 || widget.onSettled == null) return;
    // 结算页写「这一关还没过」（首次答对 0 题、0 星）时不记「做完」：课页灯和 ✓ 与结算页说法一致，再玩一组拿到星才点亮。
    if (settlementStars(correct, total) == 0) return;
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

  /// 答错后紧接着补做的同点备用题：键是答错那道题的题号，值排在它后面（MA-205）。
  final Map<String, List<Unit01Item>> _after = {};
  final Set<String> _extraIds = {};
  final Set<String> _extraRecorded = {};

  void _clearExtras() {
    _after.clear();
    _extraIds.clear();
    _extraRecorded.clear();
  }

  bool _isExtra(Unit01Item i) => _extraIds.contains(i.itemId);

  /// 主序列（首轮题加插入的备用题）的长度；其后才是「错题再做一次」的队尾。
  int get _seqLen => _base.length + _extraIds.length;

  /// 第 [idx] 个位置之前（含）有几道首轮题（备用题不算）。
  int _baseOrdinal(int idx) {
    final all = _items;
    var n = 0;
    for (var k = 0; k < all.length && k <= idx; k++) {
      if (!_isExtra(all[k]) && k < _seqLen) n++;
    }
    return n;
  }

  /// 当前组在 [Unit01Page.items] 中的起点。
  int _groupStart = 0;

  /// 应用挑战「再玩一组」的轮换位移：本科应用题就这些，换一组＝换起点和顺序重来（MA-183）。
  /// 只有一局时轮换题序；分成多局时整局轮换。
  int _applyStart = 0;

  /// 应用挑战分局（一局≤10 题，每点≤3 题）；题读到后按题表缓存。
  List<Unit01Item>? _roundsSource;
  List<List<Unit01Item>> _roundsCache = const [];
  List<List<Unit01Item>> get _applyRoundList {
    if (!identical(_roundsSource, widget.applyItems)) {
      _roundsSource = widget.applyItems;
      _roundsCache = planApplyRounds(widget.applyItems);
    }
    return _roundsCache;
  }

  int get _applyRoundCount => _applyRoundList.length;
  bool get _multiRound => _applyPhase && _applyRoundCount > 1;

  /// 当前是第几局（从 0 数）；前面各局累计的首次答对数、作答数（续做时从存档带回）。
  int _applyRound = 0;
  int _carryCorrect = 0;
  int _carryTotal = 0;

  /// 本局之前所有局的题数（保存进度用）。
  int get _applyRoundOffset {
    var n = 0;
    final rounds = _applyRoundList;
    for (var r = 0; r < _applyRound && r < rounds.length; r++) {
      n += rounds[r].length;
    }
    return n;
  }

  /// 应用挑战累计成绩：前面各局（含上次退出前）加本次已作答。
  int get _applyCorrectAll => _carryCorrect + _applyTracker.totalCorrect;
  int get _applyTotalAll => _carryTotal + _applyTracker.totalAttempts;

  List<Unit01Item> get _base {
    if (_applyPhase) {
      final all = widget.applyItems;
      if (all.isEmpty) return all;
      final rounds = _applyRoundList;
      if (rounds.length > 1) {
        return rounds[(_applyRound + _applyStart) % rounds.length];
      }
      if (_applyStart == 0) return all;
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
      _clearExtras();
      _index = 0;
      _feedback = null;
      _guide = ShishiState.idle;
      _solved = false;
      _recorded = false;
      _picked = null;
      _maybeConcept();
    });
  }

  void _resetRound() {
    _roundCorrect = 0;
    _roundTotal = 0;
    _learned.clear();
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
      _clearExtras();
      _index = 0;
      _feedback = null;
      _guide = ShishiState.idle;
      _solved = false;
      _recorded = false;
      _picked = null;
      _maybeConcept();
    });
  }

  /// 应用挑战「再玩一组」：有下一组就换题，没有就从头再来；成绩只算新一组。
  void _replayApply() {
    setState(() {
      final all = widget.applyItems;
      final rounds = _applyRoundList;
      if (rounds.length > 1) {
        // 分局：全部局做完后重来，从下一局开始轮换，成绩重新累计。
        _applyStart = (_applyStart + 1) % rounds.length;
      } else if (all.length > 1) {
        // 换一组：从下一半开始，先做上一轮靠后的题；题少于 2 道时原样重来。
        _applyStart = (_applyStart + (all.length + 1) ~/ 2) % all.length;
      }
      _applyRound = 0;
      _carryCorrect = 0;
      _carryTotal = 0;
      _roundCorrect = 0;
      _roundTotal = 0;
      widget.onApplyCarryChanged?.call(0, 0);
      _applyTracker = MasteryTracker(rule: mathLevel2Rule);
      _applyLearned.clear();
      _retry.clear();
      _clearExtras();
      _requeued.clear();
      _index = 0;
      _feedback = null;
      _guide = ShishiState.idle;
      _solved = false;
      _recorded = false;
      _picked = null;
    });
  }

  List<Unit01Item> get _items => [
    for (final b in _base) ...[b, ...?_after[b.itemId]],
    ..._retry.where((i) => _applyPhase == widget.applyItems.contains(i)),
  ];

  @override
  void dispose() {
    _autoTimer?.cancel();
    super.dispose();
  }

  /// 应用挑战进入下一局：本局成绩并入累计，题号、反馈、补做队列清零。
  void _nextApplyRound() {
    setState(() {
      _applyRound++;
      _roundCorrect = 0;
      _roundTotal = 0;
      _retry.clear();
      _clearExtras();
      _index = 0;
      _feedback = null;
      _guide = ShishiState.idle;
      _solved = false;
      _recorded = false;
      _picked = null;
    });
    _saveApplyProgress(0);
  }

  void _saveApplyProgress(int at) {
    final total = widget.applyItems.length;
    final global = _applyRoundOffset + at;
    widget.onApplyCarryChanged?.call(
      global >= total ? 0 : _applyCorrectAll,
      global >= total ? 0 : _applyTotalAll,
    );
    widget.onPositionChanged?.call(global >= total ? 0 : global);
  }

  void _startApply() {
    setState(() {
      _clearExtras();
      _roundCorrect = 0;
      _roundTotal = 0;
      _applyRound = 0;
      _carryCorrect = 0;
      _carryTotal = 0;
      _applyPhase = true;
      _index = 0;
      _feedback = null;
      _guide = ShishiState.idle;
      _solved = false;
      _recorded = false;
      _picked = null;
      _concept = null;
      _unitConcept = null;
    });
  }

  void _answer(Unit01Item item, String choice) {
    _picked = choice;
    _record(item, judgeChoice(item, choice));
  }

  /// 填空题交卷（MA-94）：每个空一个输入框，全部填完才可提交。
  void _answerFill(Unit01Item item, List<String> values) =>
      _record(item, judgeFill(item, values));

  void _record(Unit01Item item, bool correct) {
    final isExtra = _isExtra(item);
    final isRetry = isExtra || _index >= _seqLen;
    final canBack = widget.learnLesson != null && widget.onBackToLearn != null;
    if (!correct && !isRetry && canBack && _requeued.add(item.itemId)) {
      // 答错：回讲解屏后换同点另一道备用题（MA-205）；池空才退回原题（原行为）。
      final pool = _poolOf(item.kpId);
      final d = _run.onWrong(
        knowledgePointId: item.kpId,
        questionId: item.itemId,
        pool: (_) => [for (final i in pool) i.itemId],
      );
      final next = d.nextQuestionId;
      Unit01Item? backup;
      if (next != null) {
        for (final i in pool) {
          if (i.itemId == next) backup = i;
        }
      }
      if (backup != null) {
        // 紧接着出同点另一道题（应用挑战与基础练习一样）；没有备用才在队尾重出原题。
        (_after[item.itemId] ??= []).add(backup);
        _extraIds.add(backup.itemId);
      } else {
        _retry.add(item);
      }
    } else if (isExtra && _extraRecorded.add(item.itemId)) {
      // 补做的备用题：记入这个知识点的掌握情况，但不计本组成绩，不重复计分。
      _run.record(
        PointAnswer(
          knowledgePointId: item.kpId,
          questionId: item.itemId,
          correct: correct,
        ),
      );
    } else if (!_recorded && !isRetry && !_applyPhase) {
      _run.record(
        PointAnswer(
          knowledgePointId: item.kpId,
          questionId: item.itemId,
          correct: correct,
        ),
      );
    }
    if (!_recorded && !isRetry) {
      _streak = correct ? _streak + 1 : 0;
      _wrongRun = correct ? 0 : _wrongRun + 1;
      _recorded = true;
      _roundTotal++;
      if (correct) _roundCorrect++;
      final tracker = _applyPhase ? _applyTracker : _tracker;
      tracker.record(item.id, correct);
      widget.onItemResult?.call(item.itemId, correct);
      widget.onItemAnswered?.call(item, correct);
      final drafts = tracker.takeNewDrafts();
      if (drafts.isNotEmpty) widget.onMasteryDrafts?.call(drafts);
    }
    if (correct) {
      (_applyPhase ? _applyLearned : _learned).add(item.itemId);
      final delay = widget.autoAdvanceDelay;
      if (delay != null) {
        final at = _index;
        _autoTimer?.cancel();
        _autoTimer = Timer(delay, () {
          if (mounted && _index == at && _solved) _next();
        });
      }
    }
    setState(() {
      _solved = correct;
      _guide = correct ? ShishiState.cheer : ShishiState.wrong;
      _feedback = correct
          ? (widget.spec ?? mathUnitManifest.first).correctText
          : [
              item.hint ?? '别着急，换个角度再看一次。',
              if (item.explanation != null && item.explanation!.isNotEmpty)
                '解析：${item.explanation}',
            ].join('\n');
    });
  }

  /// 课末按点小结（MA-208）：只含本轮作答过的知识点；课里没有知识点名数据时返回 null（沿用旧列表）。
  LessonSummary? _pointSummary() {
    final names = widget.learnLesson?.kpNames ?? const <String, String>{};
    if (names.isEmpty) return null;
    final done = [
      for (final kp in names.keys)
        if (_run.resultOf(kp).answers > 0) kp,
    ];
    if (done.isEmpty) return null;
    return _run.summary(done);
  }

  String _kpName(String kp) => widget.learnLesson?.kpNames[kp] ?? kp;

  /// 结算时把小结交给上层登记 1/3/7/15 天复习（每次进入结算只报一次）。
  void _reportSummary() {
    if (_summaryReported) return;
    final summary = _pointSummary();
    if (summary == null || widget.onLessonSummary == null) return;
    _summaryReported = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onLessonSummary!(summary);
    });
  }

  /// 答错回链的目标屏：优先「方法小结」屏，没有则回第一屏。
  int _backScreen(LearnLesson l, [String? kp]) {
    if (kp != null && l.screens.any((s) => s.kps.isNotEmpty)) {
      return l.screenFor(kp);
    }
    final i = l.screens.indexWhere((s) => s.type == 'method');
    return i < 0 ? 0 : i;
  }

  /// 随时停：跳到本阶段小结；已作答的题早已记入掌握度。
  void _pause() {
    _autoTimer?.cancel();
    // 一题没答就停：不出「别灰心」之类的 0 题结算，直接回到课（MA-106，C6）。
    final answered = _applyPhase ? _applyTotalAll : _tracker.totalAttempts;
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
      _picked = null;
      _maybeConcept();
    });
    if (_applyPhase == widget.startInApply) {
      final total = (_applyPhase ? widget.applyItems : widget.items).length;
      final ord = _baseOrdinal(_index);
      final at = _index >= _items.length
          ? _base.length
          : (_isExtra(_items[_index]) ? ord : ord - 1);
      if (_applyPhase) {
        _saveApplyProgress(at);
      } else {
        final global = _groupStart + at;
        widget.onPositionChanged?.call(global >= total ? 0 : global);
      }
    }
  }

  /// 应用挑战一局做完、后面还有局：显示本局成绩，点「下一局」继续；总星等全部局做完再评。
  Widget _applyRoundBreak(BuildContext context) {
    final spec = widget.spec ?? mathUnitManifest.first;
    final left = _applyRoundCount - _applyRound - 1;
    return MathContentWidth(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(child: ShishiGuide(service: _service, state: ShishiState.cheer)),
            const SizedBox(height: 12),
            Text(
              '第 ${_applyRound + 1} 局 / 共 $_applyRoundCount 局做完啦',
              key: const Key('apply-round-title'),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 22),
            ),
            const SizedBox(height: 8),
            Text(
              '这一局答对 $_roundCorrect / $_roundTotal 题',
              key: const Key('apply-round-score'),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              '「${spec.title}」还有 $left 局，全部做完再给星星。',
              key: const Key('apply-round-left'),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            LxButton.primary(
              key: const Key('apply-next-round'),
              onPressed: _nextApplyRound,
              label: '下一局',
              expand: false,
            ),
            const SizedBox(height: 8),
            LxButton.secondary(
              key: const Key('apply-round-leave'),
              onPressed: () => Navigator.of(context).maybePop(),
              label: '先到这里，下次接着做',
              expand: false,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_index >= _items.length) {
      final spec = widget.spec ?? mathUnitManifest.first;
      final lastApplyRound = _applyRound >= _applyRoundCount - 1;
      if (_applyPhase && _multiRound && !lastApplyRound) {
        return _applyRoundBreak(context);
      }
      _notifySettled(
        _applyPhase,
        _applyPhase ? _applyCorrectAll : _roundCorrect,
        _applyPhase ? _applyTotalAll : _roundTotal,
      );
      if (_applyPhase) {
        // MA-106：应用挑战结算也用共通结算页（乐乐、星级随首次正确率、下一步）。
        final flow = MathStepFlow.maybeOf(context);
        flow?.reportResult(_applyCorrectAll, _applyTotalAll);
        final compact = mathCompactSettlement(context);
        final body = mathSettlementBody(
          firstTryCorrect: _applyCorrectAll,
          total: _applyTotalAll,
          // 在步骤流里「完成，回到课」就是回课，不再另放一个「回到课」。
          learned: mathLearnedItems([
            for (final it in widget.applyItems)
              if (_applyLearned.contains(it.itemId))
                (title: it.prompt, hint: it.hint),
          ]),
          onReplay: _replayApply,
          onBackToLesson: flow?.onNext == null
              ? () => Navigator.of(context).maybePop()
              : null,
          pinActions: !compact,
          dare: flow?.dare ?? false,
        );
        final extras = <Widget>[
          if (flow?.onNext != null)
            Padding(
              key: const Key('apply-next-hint'),
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
              child: Text(
                _applyCorrectAll == 0
                    ? '这一组还没答对，可以再来一次，或回到课页再学一学。'
                    : '这一课的练习都做完啦，回到课页看看下一课。',
                textAlign: TextAlign.center,
              ),
            ),
          Text(
            _multiRound
                ? '应用题 $_applyRoundCount 局全部做完，答对 $_applyCorrectAll / $_applyTotalAll 题'
                : '应用题答对 $_applyCorrectAll / $_applyTotalAll 题',
            key: const Key('apply-summary'),
          ),
        ];
        if (compact) {
          return MathCompactSettlement(
            body: body,
            extras: extras,
            pinned: mathSettlementNextButton(flow),
          );
        }
        return Column(
          children: [
            Expanded(child: body),
            ...extras.take(extras.length - 1),
            mathSettlementNextButton(flow),
            extras.last,
            const SizedBox(height: 12),
          ],
        );
      }
      _reportSummary();
      // MA-67：结算统一用共通 ResultScaffold（吉祥物、星级、奖励、再来一次）。
      final flow = MathStepFlow.maybeOf(context);
      flow?.reportResult(_roundCorrect, _roundTotal);
      final compact = mathCompactSettlement(context);
      final body = mathSettlementBody(
        firstTryCorrect: _roundCorrect,
        total: _roundTotal,
        rewardText: _roundCorrect == 0
            ? '「${spec.title}」这一轮做完了，先看看下面的讲解，再来一组吧！'
            : spec.finishText ?? '「${spec.title}」这一轮完成啦，下一站再见！',
        learned:
            _pointSummary()?.toLearnedItems(_kpName) ??
            mathLearnedItems([
              // 0 分时也列出本组题目的讲解，不让「学到了什么」整块消失。
              for (final it in _base)
                if (_roundCorrect == 0 || _learned.contains(it.itemId))
                  (title: it.prompt, hint: it.hint),
            ]),
        onReplay: _restartGroup,
        onBackToLesson: flow == null
            ? () => Navigator.of(context).maybePop()
            : null,
        // 矮屏：内容、再玩一组、小结和应用挑战同在一个滚动区，不被固定按钮挤成一小条。
        pinActions: !compact,
        dare: flow?.dare ?? false,
      );
      final extras = <Widget>[
        Text('本轮答对 $_roundCorrect / $_roundTotal 题', key: const Key('summary')),
        const SizedBox(height: 4),
        Text(
          _learned.isEmpty
              ? '这一轮还没有一次答对的题，看看上面的讲解'
              : '本次答对了 ${_learned.length} 道题',
          key: const Key('learned-summary'),
        ),
        if (_remaining > 0) ...[
          const SizedBox(height: 8),
          LxButton.primary(
            key: const Key('math-next-group'),
            onPressed: _nextGroup,
            label: '再来一组（还剩 $_remaining 题，随时可停）',
            expand: false,
          ),
        ],
        if (widget.applyItems.isNotEmpty) ...[
          const SizedBox(height: 8),
          LxButton.secondary(
            key: const Key('math-apply-start'),
            onPressed: _startApply,
            label: '应用挑战（2★，${widget.applyItems.length} 题）',
            expand: false,
          ),
        ],
      ];
      if (compact) {
        return MathCompactSettlement(
          body: body,
          extras: extras,
          pinned: mathSettlementNextButton(flow),
        );
      }
      return Column(
        children: [
          Expanded(child: body),
          // 「下一步」固定在底部，和「再来一组」一样首屏可见，不埋在长列表末尾。
          mathSettlementNextButton(flow),
          ...extras,
          const SizedBox(height: 12),
        ],
      );
    }
    final unitConcept = _unitConcept;
    if (unitConcept != null) {
      return UnitConceptAnimation(
        key: ValueKey('unit-concept-$_index-${unitConcept.key}'),
        concept: unitConcept,
        service: widget.service,
        onDone: () => setState(_maybeConcept),
      );
    }
    final concept = _concept;
    if (concept != null) {
      return ConceptAnimation(
        key: ValueKey('concept-$_index-${concept.name}'),
        kind: concept,
        service: widget.service,
        onDone: () => setState(_maybeConcept),
      );
    }
    final item = _items[_index];
    final compact = MediaQuery.sizeOf(context).height < 700;
    final guideText = Text(
      widget.guideOpening ??
          (widget.spec ?? mathUnitManifest.first).guideOpening,
      key: const Key('guide-opening'),
      style: TextStyle(fontSize: compact ? 14 : 16),
    );
    return MathContentWidth(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (compact)
              // 矮屏（如 360×640）：向导缩小并和开场白并排，选项与反馈卡一屏内看全。
              Row(
                children: [
                  SizedBox(
                    width: 64,
                    height: 64,
                    child: FittedBox(
                      child: ShishiGuide(service: _service, state: _guide),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: guideText),
                ],
              )
            else ...[
              Center(
                child: ShishiGuide(service: _service, state: _guide),
              ),
              const SizedBox(height: 8),
              guideText,
            ],
            SizedBox(height: compact ? 8 : 12),
            if (item.imageAsset != null) ...[
              Image.asset(
                item.imageAsset!,
                key: const Key('prompt-image'),
                height: 160,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
              const SizedBox(height: 8),
            ],
            Text(
              _isExtra(item)
                  ? '补做同一个点的另一道题'
                  : _index < _seqLen
                  ? (_multiRound
                        ? '第 ${_baseOrdinal(_index)} / ${_base.length} 题（第 ${_applyRound + 1} / $_applyRoundCount 局）'
                        : '第 ${_baseOrdinal(_index)} / ${_base.length} 题')
                  : '错题再做一次（${_index - _seqLen + 1} / ${_retry.where((i) => _applyPhase == widget.applyItems.contains(i)).length}）',
              key: const Key('item-progress'),
              style: const TextStyle(
                fontSize: 14,
                color: LxColors.textSecondary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              item.prompt,
              key: const Key('prompt'),
              style: const TextStyle(fontSize: 20),
            ),
            const SizedBox(height: 16),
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
                    ChoiceTile(
                      key: Key('option-$option'),
                      subject: 'math',
                      // 点过的选项带 ✓/✗，答错的描边，和讲解卡一起告诉孩子「点了哪个、对不对」。
                      label: _picked == option
                          ? (_solved ? '✓ $option' : '✗ $option')
                          : option,
                      state: _picked == option
                          ? (_solved
                                ? ChoiceState.correct
                                : ChoiceState.selected)
                          : ChoiceState.normal,
                      onTap: _solved ? null : () => _answer(item, option),
                    ),
                ],
              ),
            const SizedBox(height: 16),
            // 随时可停（A3）：作答已逐题记入掌握度，先到这里直接看小结，不丢进度。
            // 矮屏上讲解卡出来时先收起它，给选项和讲解卡留地方；下一题又会出现。
            if (!(compact && _feedback != null))
              Align(
                alignment: Alignment.centerRight,
                child: LxButton.secondary(
                  key: const Key('practice-pause'),
                  label: '先到这里',
                  expand: false,
                  onPressed: _pause,
                ),
              ),
            if (_streak >= 2) ...[
              Text('连击 $_streak', key: const Key('streak')),
              const SizedBox(height: 8),
            ],
            if (_feedback != null)
              // 反馈出现时滚进可见区：手机上讲解卡和「下一题/我知道了」不再藏在屏外。
              MathEnsureVisible(
                key: ValueKey('feedback-$_index-$_solved-$_picked'),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 答错直接翻出讲解卡（不出失败画面，0043）；答对仍是一句话。v2 反馈面板（MA-50-b）。
                    if (_solved)
                      FeedbackSheet.correct(
                        key: const Key('feedback'),
                        message: _feedback!,
                      )
                    else ...[
                      // 答错也告诉孩子正确答案是什么，不只给一句泛泛的提示。
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(
                          '正确答案：${item.answer}',
                          key: const Key('correct-answer'),
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: LxColors.correct,
                          ),
                        ),
                      ),
                      FeedbackSheet.explain(
                        key: const Key('feedback'),
                        message: _feedback!,
                        onContinue: _next,
                      ),
                    ],
                    const SizedBox(height: 8),
                    if (!_solved &&
                        _wrongRun >= 2 &&
                        widget.learnLesson != null &&
                        widget.onBackToLearn != null) ...[
                      const Text(
                        '连着两题没答对，先看一遍学习再来，不着急。',
                        key: Key('wrong-run-hint'),
                      ),
                      const SizedBox(height: 8),
                      LxButton.primary(
                        key: const Key('wrong-run-back'),
                        onPressed: () => widget.onBackToLearn!(
                          _backScreen(widget.learnLesson!, item.kpId),
                        ),
                        label: '回去看一看',
                      ),
                      const SizedBox(height: 8),
                    ],
                    if (!_solved &&
                        widget.learnLesson != null &&
                        widget.onBackToLearn != null) ...[
                      LxButton.secondary(
                        key: const Key('learn-back'),
                        onPressed: () => widget.onBackToLearn!(
                          _backScreen(widget.learnLesson!, item.kpId),
                        ),
                        label: '回到学习',
                      ),
                      const SizedBox(height: 8),
                    ],
                    // MA-185 ⑥：答错时讲解卡自带「我知道了」继续键，不再并排放第二个前进键。
                    if (_solved)
                      LxButton.primary(
                        key: const Key('math-next-item'),
                        onPressed: _next,
                        label: '下一题',
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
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
