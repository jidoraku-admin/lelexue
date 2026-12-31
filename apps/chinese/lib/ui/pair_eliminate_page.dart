// CH-86 要求页 04：配对消除。
// 字音：把字卡拖到拼音卡上碰撞，配对成功两卡消除并读音，配错弹开；也可先后点两张卡。
// 找字：字格静止（S-45-z），点一个目标字，同偏旁的字一起发光并连消。
// 规则沿用 MatchSession；找字沿用 FallingChoiceConfig 的目标/干扰字（不使用生命与倒计时）。
// 不累七条：无倒计时、不扣血；连错 2 次自动高亮一对/一个目标。

import 'package:material_ui/material_ui.dart';
import 'package:shared/game_kit/game_kit.dart';
import 'package:shared/widgets/widgets.dart'
    show
        ChoiceState,
        ChoiceTile,
        GameSubmitButton,
        LessonScaffold,
        LxColors,
        SettlementLearnedItem,
        SettlementPanel;

import '../domain/match_session.dart';
import 'match_page.dart' show fillWordBlank;
import '../domain/streak.dart';
import '../feedback_entry.dart';
import 'chinese_settlement.dart' show SettlementReport;
import 'learn_page.dart' show BackToLearnButton;

import 'package:shared/feedback/feedback.dart' show FeedbackTargetKind;

enum PairMode { pinyin, radical }

class PairEliminatePage extends StatefulWidget {
  const PairEliminatePage({
    super.key,
    required this.mode,
    this.matchConfig,
    this.fallingConfig,
    this.question = '',
    this.groupSize,
    this.rightOrder,
    this.onSpeak,
    this.onExit,
    this.onComplete,
    this.wordLink = false,
  }) : assert(
         mode == PairMode.pinyin ? matchConfig != null : fallingConfig != null,
         '字音模式需要 matchConfig，找字模式需要 fallingConfig',
       );

  final PairMode mode;

  /// 字词连线：左列是字，右列是带「（ ）」的词语；配对=这个字补进空里。
  final bool wordLink;
  final MatchConfig? matchConfig;
  final FallingChoiceConfig? fallingConfig;

  /// 找字题干，例如「选出偏旁为扌的字」。
  final String question;

  /// 字音模式每组最多几对；为空则一页全出。分组时每组做完点「下一组」，
  /// 最后一组做完才出结算（CH-137：14 对挤一页，改每组 6 对）。
  final int? groupSize;

  /// 测试时固定拼音列顺序。
  final List<int>? rightOrder;

  /// 配对成功时读音（传入字）；没有录音资源时为空。
  final void Function(String text)? onSpeak;
  final VoidCallback? onExit;
  final VoidCallback? onComplete;

  @override
  State<PairEliminatePage> createState() => _PairEliminatePageState();
}

class _PairEliminatePageState extends State<PairEliminatePage> {
  late MatchSession _match;
  int _group = 0;
  int _doneBefore = 0;
  final _streak = Streak();

  /// 配错或点错的次数，结算页据此算「一次答对」题数。
  int _misses = 0;
  String _feedback = '';
  bool _bounce = false;
  bool _completed = false;
  int _since = DateTime.now().millisecondsSinceEpoch;

  // 找字
  late List<GameItem> _cards;
  final Set<String> _gone = {};
  Set<String> _glow = {};

  bool get _isPinyin => widget.mode == PairMode.pinyin;

  @override
  void initState() {
    super.initState();
    _begin();
  }

  void _begin() {
    _streak.reset();
    _misses = 0;
    _bounce = false;
    _completed = false;
    _gone.clear();
    _glow = {};
    if (_isPinyin) {
      _group = 0;
      _doneBefore = 0;
      _startGroup();
      _feedback = widget.wordLink ? '把字卡拖到它能补进的词语上' : '把字卡拖到它的拼音上';
    } else {
      final c = widget.fallingConfig!;
      _cards = [...c.targets, ...c.distractors];
      _feedback = '点一个目标字，同一组的字会一起消除';
    }
  }

  void _startGroup() {
    final c = widget.matchConfig!;
    final n = widget.groupSize;
    final pairs = n == null
        ? c.pairs
        : c.pairs.skip(_groupStart(_group)).take(_groupLen(_group)).toList();
    _match = MatchSession(
      MatchConfig(onAnswer: c.onAnswer, pairs: pairs),
      rightOrder: n == null ? widget.rightOrder : null,
    );
  }

  /// CH-144：均分各组（12 题 → 4/4/4，不再 5/5/2）；余数从前面的组各补一个。
  int _groupLen(int g) {
    final total = widget.matchConfig!.pairs.length;
    final k = _groupCount;
    return total ~/ k + (g < total % k ? 1 : 0);
  }

  int _groupStart(int g) {
    var s = 0;
    for (var i = 0; i < g; i++) {
      s += _groupLen(i);
    }
    return s;
  }

  int get _groupCount {
    final n = widget.groupSize;
    if (!_isPinyin || n == null) return 1;
    return (widget.matchConfig!.pairs.length + n - 1) ~/ n;
  }

  bool get _groupDone => _isPinyin && _match.isComplete;
  bool get _hasNextGroup => _groupDone && _group + 1 < _groupCount;

  void _nextGroup() {
    setState(() {
      _doneBefore += _match.matchedCount;
      _group++;
      _bounce = false;
      _feedback = widget.wordLink ? '把字卡拖到它能补进的词语上' : '把字卡拖到它的拼音上';
      _startGroup();
    });
  }

  bool get _done => _isPinyin
      ? _match.isComplete && !_hasNextGroup
      : widget.fallingConfig!.targets.every((t) => _gone.contains(t.id));

  void _finishIfDone() {
    if (_done && !_completed) {
      _completed = true;
      widget.onComplete?.call();
    }
  }

  // ---- 字音配对 ----
  void _pair(int l, int r) {
    if (_match.isMatched(_match.leftItems[l].id) ||
        _match.isMatched(_match.rightItems[r].id)) {
      return;
    }
    final left = _match.leftItems[l];
    setState(() {
      _match.tap(MatchSide.left, l);
      switch (_match.tap(MatchSide.right, r)) {
        case MatchOutcome.correct:
          _streak.hit();
          _bounce = false;
          _feedback = _streak.decorate(
            widget.wordLink
                ? '配对成功：「${fillWordBlank(_match.rightItems[r].prompt, left.prompt)}」'
                : '配对成功：${left.prompt}',
          );
          widget.onSpeak?.call(left.prompt);
        case MatchOutcome.wrong:
          _streak.miss();
          _misses++;
          _bounce = true;
          _feedback = widget.wordLink
              ? '弹开了：「${left.prompt}」放进「${_match.rightItems[r].prompt}」读不通，再想想'
              : '弹开了：「${left.prompt}」不读「${_match.rightItems[r].prompt}」，再读一读';
        case MatchOutcome.selected:
          break;
      }
    });
    _finishIfDone();
  }

  /// 作答前不提示方法、不自动高亮答案（总监定）：连错也不再替孩子标出一对。
  String? get _hintId => null;

  // ---- 找字 ----
  void _pickChar(GameItem item) {
    if (_gone.contains(item.id)) return;
    final c = widget.fallingConfig!;
    final isTarget = c.targets.any((t) => t.id == item.id);
    final ms = DateTime.now().millisecondsSinceEpoch;
    c.onAnswer(
      GameAnswer(itemId: item.id, correct: isTarget, durationMs: ms - _since),
    );
    _since = ms;
    if (!isTarget) {
      setState(() {
        _streak.miss();
        _misses++;
        _bounce = true;
        _feedback = '「${item.prompt}」不在这一组，再看看';
      });
      return;
    }
    final group =
        c.targets
            .where((t) => t.hint == item.hint && !_gone.contains(t.id))
            .map((t) => t.id)
            .toSet()
          ..add(item.id);
    setState(() {
      _streak.hit();
      _bounce = false;
      _glow = group;
      _feedback = _streak.decorate('同一组的字一起亮了');
    });
    // 发光一瞬后连消。
    Future<void>.delayed(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      setState(() {
        _gone.addAll(group);
        _glow = {};
      });
      widget.onSpeak?.call(item.prompt);
      _finishIfDone();
    });
  }

  // ---- 界面 ----
  Widget _card(
    String key,
    String label, {
    bool glow = false,
    bool hint = false,
  }) => SizedBox(
    width: 120,
    child: IgnorePointer(
      child: ChoiceTile(
        key: ValueKey(key),
        subject: 'chinese',
        label: label,
        state: glow
            ? ChoiceState.correct
            : hint
            ? ChoiceState.selected
            : ChoiceState.normal,
        onTap: null,
      ),
    ),
  );

  Widget _pinyinBoard() {
    final left = _match.leftItems;
    final right = _match.rightItems;
    final hint = _hintId;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            children: [
              for (var i = 0; i < left.length; i++)
                if (!_match.isMatched(left[i].id))
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Draggable<int>(
                      key: ValueKey('pair-drag-${left[i].id}'),
                      data: i,
                      feedback: Material(
                        color: Colors.transparent,
                        child: _card(
                          'pair-fly-${left[i].id}',
                          left[i].prompt,
                          hint: true,
                        ),
                      ),
                      childWhenDragging: const Opacity(
                        opacity: 0.3,
                        child: SizedBox(width: 96, height: 56),
                      ),
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        key: ValueKey('pair-pick-${left[i].id}'),
                        onTap: () =>
                            setState(() => _match.tap(MatchSide.left, i)),
                        child: _card(
                          'pair-char-${left[i].id}',
                          left[i].prompt,
                          hint: hint == left[i].id || _match.selectedLeft == i,
                        ),
                      ),
                    ),
                  ),
            ],
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            children: [
              for (var j = 0; j < right.length; j++)
                if (!_match.isMatched(right[j].id))
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: DragTarget<int>(
                      key: ValueKey('pair-target-${right[j].id}'),
                      onAcceptWithDetails: (d) => _pair(d.data, j),
                      builder: (_, _, _) => GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        key: ValueKey('pair-tap-${right[j].id}'),
                        onTap: () {
                          final l = _match.selectedLeft;
                          if (l != null) _pair(l, j);
                        },
                        child: _card(
                          'pair-py-${right[j].id}',
                          right[j].prompt,
                          hint: hint == right[j].id,
                        ),
                      ),
                    ),
                  ),
            ],
          ),
        ),
      ],
    );
  }

  final ScrollController _boardScroll = ScrollController();
  bool _moreBelow = false;

  void _syncMore(ScrollMetrics m) {
    final more = m.extentAfter > 1;
    if (more != _moreBelow) setState(() => _moreBelow = more);
  }

  @override
  void dispose() {
    _boardScroll.dispose();
    super.dispose();
  }

  /// 棋盘可滚动：滚动条常显，且还没到底时在底部显示「往下滑，还有」提示。
  Widget _scrollBoard() {
    return Column(
      children: [
        Expanded(
          child: NotificationListener<Notification>(
            onNotification: (n) {
              if (n is ScrollMetricsNotification) {
                final m = n.metrics;
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted) _syncMore(m);
                });
              } else if (n is ScrollNotification) {
                _syncMore(n.metrics);
              }
              return false;
            },
            child: Scrollbar(
              controller: _boardScroll,
              thumbVisibility: true,
              child: SingleChildScrollView(
                controller: _boardScroll,
                child: _isPinyin ? _pinyinBoard() : _radicalBoard(),
              ),
            ),
          ),
        ),
        if (_moreBelow)
          const Padding(
            key: ValueKey('pair-scroll-hint'),
            padding: EdgeInsets.only(top: 4),
            child: Text(
              '↓ 往下滑，还有',
              style: TextStyle(color: LxColors.textSecondary),
            ),
          ),
      ],
    );
  }

  Widget _radicalBoard() {
    final hint = _hintId;
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 12,
      runSpacing: 12,
      children: [
        for (final it in _cards)
          if (!_gone.contains(it.id))
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              key: ValueKey('find-${it.id}'),
              onTap: () => _pickChar(it),
              child: _card(
                'find-card-${it.id}',
                it.prompt,
                glow: _glow.contains(it.id),
                hint: hint == it.id,
              ),
            ),
      ],
    );
  }

  List<SettlementLearnedItem> _learnedItems() {
    final m = widget.matchConfig;
    if (m != null) {
      return [
        for (final p in m.pairs)
          SettlementLearnedItem(
            title: '「${p.$1.prompt}」配「${p.$2.prompt}」',
            explanation: widget.wordLink
                ? '「${p.$1.prompt}」补进「${p.$2.prompt}」，合起来是「${fillWordBlank(p.$2.prompt, p.$1.prompt)}」。'
                : '「${p.$1.prompt}」和「${p.$2.prompt}」是一对。',
          ),
      ];
    }
    final f = widget.fallingConfig;
    if (f == null) return const [];
    return [
      for (final t in f.targets)
        SettlementLearnedItem(
          title: '「${t.prompt}」',
          explanation: t.hint?.isNotEmpty == true
              ? t.hint!
              : '「${t.prompt}」是本局要找的答案。',
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final total = _isPinyin
        ? widget.matchConfig!.pairs.length
        : widget.fallingConfig!.targets.length;
    final step = _isPinyin
        ? _doneBefore + _match.matchedCount
        : widget.fallingConfig!.targets
              .where((t) => _gone.contains(t.id))
              .length;
    return LessonScaffold(
      subject: 'chinese',
      title: _isPinyin ? (widget.wordLink ? '消除·字词' : '消除·字音') : '消除·找字',
      report: chineseReportButton(
        targetId: 'pair_eliminate',
        kind: FeedbackTargetKind.game,
      ),
      phase: 1,
      step: step,
      total: total,
      onClose: widget.onExit ?? () => Navigator.maybeOf(context)?.maybePop(),
      body: Column(
        children: [
          if (!_isPinyin && widget.question.isNotEmpty)
            Text(
              widget.question,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w600,
                color: LxColors.text,
              ),
            ),
          Text(
            '已消除 $step / $total',
            key: const ValueKey('pair-progress'),
            style: const TextStyle(color: LxColors.textSecondary),
          ),
          Text(
            _feedback,
            key: const ValueKey('pair-feedback'),
            style: TextStyle(
              color: _bounce ? LxColors.textSecondary : LxColors.text,
            ),
          ),
          if (_bounce) const SizedBox(key: ValueKey('pair-bounce'), height: 4),
          // CH-211：字音连线并入配对消除后，答错仍可「回到学习」看对应的字卡（有学习数据时才显示）。
          if (_bounce && _isPinyin)
            BackToLearnButton(kind: widget.wordLink ? 'word' : 'char'),
          const SizedBox(height: 12),
          Expanded(
            child: _done
                ? SettlementReport(
                    firstTryCorrect: total - _misses,
                    total: total,
                    child: SettlementPanel(
                      key: const ValueKey('session-result'),
                      completed: true,
                      firstTryCorrect: total - _misses,
                      total: total,
                      rewardText:
                          _streak
                              .summary(total, firstTry: total - _misses)
                              .isEmpty
                          ? null
                          : _streak.summary(total, firstTry: total - _misses),
                      learned: _learnedItems(),
                      onNext:
                          widget.onExit ??
                          () => Navigator.maybeOf(context)?.maybePop(),
                      onReplay: () => setState(_begin),
                      onBackToLesson:
                          widget.onExit ??
                          () => Navigator.maybeOf(context)?.maybePop(),
                    ),
                  )
                : _hasNextGroup
                ? Center(
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '这一组 ${_match.config.pairs.length} 对都消除了！',
                            key: const ValueKey('pair-group-done'),
                            style: const TextStyle(
                              fontSize: 20,
                              color: LxColors.text,
                            ),
                          ),
                          const SizedBox(height: 8),
                          for (final p in _match.config.pairs)
                            Text(
                              '${p.$1.prompt}  ${p.$2.prompt}',
                              style: const TextStyle(
                                fontSize: 18,
                                color: LxColors.text,
                              ),
                            ),
                          const SizedBox(height: 16),
                          GameSubmitButton(
                            key: const ValueKey('pair-next-group'),
                            onPressed: _nextGroup,
                            label: '下一组（${_group + 1}/$_groupCount）',
                          ),
                        ],
                      ),
                    ),
                  )
                : _scrollBoard(),
          ),
        ],
      ),
    );
  }
}
