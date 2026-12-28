// §6B「字义与词义」：字与拼音配对界面。
//
// 左列为本单元生字，右列为打乱后的拼音。先点一个字、再点一个拼音（顺序不限），
// 配对正确则两项锁定变绿，错误则提示后清空选择。全部配对后显示完成与重玩。
// CH-72：外框改共通 v2 LessonScaffold，配对卡改 ChoiceTile，答对答错改 FeedbackSheet。

import 'package:material_ui/material_ui.dart';
import 'package:shared/game_kit/game_kit.dart';
import 'package:shared/widgets/widgets.dart'
    show
        ChoiceState,
        ChoiceTile,
        FeedbackSheet,
        GameSubmitButton,
        LessonScaffold,
        LxCard,
        LxColors,
        SettlementLearnedItem,
        SettlementPanel;

import 'tap_guide.dart';
import '../domain/match_session.dart';
import '../domain/streak.dart';
import 'learn_page.dart';
import '../feedback_entry.dart';

import 'package:shared/feedback/feedback.dart' show FeedbackTargetKind;

/// 配对的类型：字与拼音，或字与词语（把字补进词语的空缺）。
enum MatchKind { pinyin, word }

/// 把字补进词语空缺后的完整词；没有空缺标记时原样返回词语。
String fillWordBlank(String word, String char) =>
    word.replaceFirst(RegExp(r'[（(]\s*[）)]'), char);

class MatchPage extends StatefulWidget {
  const MatchPage({
    super.key,
    required this.config,
    this.rightOrder,
    this.onExit,
    this.onComplete,
    this.kind = MatchKind.pinyin,
    this.groupAbove,
  });

  final MatchConfig config;

  /// 题数超过此值时分组（每组最多 12 对）；为空则不分组（CH-206）。
  final int? groupAbove;

  /// 配对类型；决定标题、提示与结算文案。
  final MatchKind kind;

  /// 测试时固定右列顺序；为空时随机打乱。
  final List<int>? rightOrder;

  /// 由入口注入的返回动作；为空时只显示内容，不显示返回按钮。
  final VoidCallback? onExit;

  /// 本步全部完成（通关）时回调一次，供入口记录单元进度。
  final VoidCallback? onComplete;

  @override
  State<MatchPage> createState() => _MatchPageState();
}

class _MatchPageState extends State<MatchPage> {
  /// CH-206：题多（如 23 对）时分组，超过 [_noGroupUpTo] 对时每组最多 [_groupMax] 对，做完点「下一组」。
  static const _groupMax = 12;
  int get _noGroupUpTo => widget.groupAbove ?? 1 << 30;
  int _group = 0;
  int _doneBefore = 0;
  late MatchSession _session = _newSession();
  final _scroll = ScrollController();
  bool _moreBelow = false;
  late String _feedback = _hintIdle;
  bool _wrongNow = false;

  /// 刚才配错时点的右侧项，讲解里说明它为什么不对。
  String? _wrongRight;
  final _streak = Streak();

  /// CH-66-b A2：刚配错的字，翻出讲解卡（字与正确拼音），点「继续」收起。
  (GameItem, GameItem)? _explain;

  /// 配错过的字（按 id），用于结算页的「一次配对」数。
  final _missed = <String>{};

  int get _total => widget.config.pairs.length;

  int get _groupCount =>
      _total <= _noGroupUpTo ? 1 : (_total + _groupMax - 1) ~/ _groupMax;

  /// 均分各组（23 题 → 12/11），余数从前面的组各补一个。
  int _groupLen(int g) =>
      _total ~/ _groupCount + (g < _total % _groupCount ? 1 : 0);

  int _groupStart(int g) {
    var s = 0;
    for (var i = 0; i < g; i++) {
      s += _groupLen(i);
    }
    return s;
  }

  bool get _hasNextGroup => _session.isComplete && _group + 1 < _groupCount;

  bool get _allDone => _session.isComplete && !_hasNextGroup;

  MatchSession _newSession() {
    if (_groupCount <= 1) {
      return MatchSession(widget.config, rightOrder: widget.rightOrder);
    }
    final pairs = widget.config.pairs
        .skip(_groupStart(_group))
        .take(_groupLen(_group))
        .toList();
    return MatchSession(
      MatchConfig(onAnswer: widget.config.onAnswer, pairs: pairs),
    );
  }

  void _nextGroup() {
    setState(() {
      _doneBefore += _session.matchedCount;
      _group++;
      _session = _newSession();
      _feedback = _hintIdle;
      _wrongNow = false;
      _explain = null;
      _moreBelow = false;
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
    WidgetsBinding.instance.addPostFrameCallback((_) => _updateMore());
  }

  void _updateMore() {
    if (!mounted || !_scroll.hasClients) return;
    final more = _scroll.position.maxScrollExtent - _scroll.offset > 4;
    if (more != _moreBelow) setState(() => _moreBelow = more);
  }

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_updateMore);
    WidgetsBinding.instance.addPostFrameCallback((_) => _updateMore());
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  bool _guide = true;

  void _tap(MatchSide side, int index) {
    final leftIdx = side == MatchSide.left ? index : _session.selectedLeft;
    final leftItem = leftIdx == null ? null : _session.leftItems[leftIdx];
    final rightIdx = side == MatchSide.right ? index : _session.selectedRight;
    final rightItem = rightIdx == null ? null : _session.rightItems[rightIdx];
    setState(() {
      _guide = false;
      switch (_session.tap(side, index)) {
        case MatchOutcome.correct:
          _wrongNow = false;
          _streak.hit();
          _feedback = _allDone
              ? '全部配对完成！'
              : _hasNextGroup
              ? '这一组配完了！'
              : _streak.decorate('对了！');
          if (_allDone) widget.onComplete?.call();
        case MatchOutcome.wrong:
          _wrongNow = true;
          _streak.miss();
          _feedback = _isWord ? '再想想，这个字补进哪个词最合适' : '再想想，读一读这个字';
          _wrongRight = rightItem?.prompt;
          if (leftItem != null) {
            _missed.add(leftItem.id);
            _explain = widget.config.pairs.firstWhere(
              (p) => p.$1.id == leftItem.id,
            );
          }
        case MatchOutcome.selected:
          break;
      }
    });
  }

  void _restart() {
    setState(() {
      _group = 0;
      _doneBefore = 0;
      _session = _newSession();
      _feedback = _hintIdle;
      _wrongNow = false;
      _explain = null;
      _streak.reset();
      _missed.clear();
    });
  }

  // 字音连线留 240，字词连线（讲解含合起来的词）留 300；CH-206 后反馈卡实高约 236，留足才不挤动列表（CH-141）。
  double get _feedbackSlotHeight => _isWord ? 300.0 : 240.0;

  bool get _isWord => widget.kind == MatchKind.word;

  String get _hintIdle => _isWord ? '先点一个字，再点它能补进的词语' : '先点一个字，再点它的拼音';

  String _learnedTitle((GameItem, GameItem) p) => _isWord
      ? '「${p.$1.prompt}」补进「${p.$2.prompt}」'
      : '「${p.$1.prompt}」读「${p.$2.prompt}」';

  String _learnedText((GameItem, GameItem) p) => _isWord
      ? '把「${p.$1.prompt}」放进空缺，合起来是「${fillWordBlank(p.$2.prompt, p.$1.prompt)}」。'
      : '字「${p.$1.prompt}」的读音是「${p.$2.prompt}」。';

  Widget _tile(MatchSide side, int index, GameItem item, bool selected) {
    final matched = _session.isMatched(item.id);
    return Padding(
      // CH-182 ②：题多（如单元级 14 行）时行距收紧，一屏多看几行。
      padding: EdgeInsets.symmetric(
        vertical: _session.leftItems.length > 6 ? 2 : 6,
      ),
      child: ChoiceTile(
        key: ValueKey('${side.name}-${item.id}'),
        subject: 'chinese',
        label: item.prompt,
        state: matched
            ? ChoiceState.correct
            : selected
            ? ChoiceState.selected
            : ChoiceState.normal,
        onTap: matched ? null : () => _tap(side, index),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final left = _session.leftItems;
    final right = _session.rightItems;
    final Widget? sheet;
    if (_explain != null) {
      sheet = FeedbackSheet.explain(
        key: const ValueKey('match-feedback-sheet'),
        message: _feedback,
        onContinue: () => setState(() {
          _explain = null;
          _wrongNow = false;
          _feedback = _hintIdle;
        }),
      );
    } else if (_feedback != _hintIdle) {
      sheet = FeedbackSheet.correct(
        key: const ValueKey('match-feedback-sheet'),
        message: _feedback,
      );
    } else {
      sheet = null;
    }
    return LessonScaffold(
      subject: 'chinese',
      title: _isWord ? '字词连线' : '字音连线',
      report: chineseReportButton(
        targetId: 'match',
        kind: FeedbackTargetKind.game,
      ),
      phase: 1,
      step: _doneBefore + _session.matchedCount,
      total: _total,
      onClose: widget.onExit ?? () => Navigator.maybeOf(context)?.maybePop(),
      // 进行中反馈条放在固定高度的区域里（CH-141）。
      // CH-143：反馈条都放进版面里，不用底部浮层（会盖住结算按钮）。
      feedback: null,
      body: Column(
        children: [
          Text(
            '已配对 ${_doneBefore + _session.matchedCount} / $_total',
            key: const ValueKey('progress'),
            style: const TextStyle(color: LxColors.textSecondary),
          ),
          // CH-141：反馈区高度固定，反馈条/讲解卡出现与消失都不挤动下面的列表。
          if (!_allDone)
            ConstrainedBox(
              key: const ValueKey('match-feedback-slot'),
              constraints: BoxConstraints(
                minHeight: _feedbackSlotHeight,
                // CH-206：内容比固定高度高时整块长高，不再截掉「我知道了」。
                maxHeight:
                    _feedbackSlotHeight >
                        MediaQuery.sizeOf(context).height * 0.5
                    ? _feedbackSlotHeight
                    : MediaQuery.sizeOf(context).height * 0.5,
              ),
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    if (sheet == null) ...[
                      if (_guide)
                        TapGuide(
                          label: _isWord
                              ? '先点左边的字，再点右边它能补进的词语'
                              : '先点左边的字，再点右边配的',
                        ),
                      const SizedBox(height: 4),
                      if (!(_guide && _feedback == _hintIdle))
                        Text(
                          _feedback,
                          key: const ValueKey('feedback'),
                          style: const TextStyle(color: LxColors.text),
                        ),
                    ],
                    if (_wrongNow) const BackToLearnButton(kind: 'char'),
                    if (_explain != null)
                      LxCard(
                        key: const ValueKey('explain-card'),
                        child: Text(
                          '${_wrongRight == null
                              ? ''
                              : _isWord
                              ? '「${_explain!.$1.prompt}」放进「$_wrongRight」读不通。'
                              : '「${_explain!.$1.prompt}」不读「$_wrongRight」。'}'
                          '${_learnedTitle(_explain!)}'
                          '${_isWord ? '，合起来是「${fillWordBlank(_explain!.$2.prompt, _explain!.$1.prompt)}」' : ''}。'
                          '再试一次，把它配对好。',
                          style: const TextStyle(
                            fontSize: 18,
                            color: LxColors.text,
                          ),
                        ),
                      ),
                    ?sheet,
                  ],
                ),
              ),
            ),
          // CH-143：通关后的反馈条放进版面里（不再叠在底部盖住结算按钮）。
          if (_allDone && sheet != null) sheet,
          const SizedBox(height: 12),
          Expanded(
            child: _allDone
                ? SettlementPanel(
                    key: const ValueKey('session-result'),
                    completed: true,
                    firstTryCorrect: _total - _missed.length,
                    total: _total,
                    learned: [
                      for (final p in widget.config.pairs)
                        SettlementLearnedItem(
                          title: _learnedTitle(p),
                          explanation: _learnedText(p),
                        ),
                    ],
                    onReplay: _restart,
                    onNext:
                        widget.onExit ??
                        () => Navigator.maybeOf(context)?.maybePop(),
                    onBackToLesson:
                        widget.onExit ??
                        () => Navigator.maybeOf(context)?.maybePop(),
                  )
                : _hasNextGroup
                ? Center(
                    child: GameSubmitButton(
                      key: const ValueKey('match-next-group'),
                      onPressed: _nextGroup,
                      label: '下一组（${_group + 1}/$_groupCount）',
                    ),
                  )
                : Stack(
                    children: [
                      SingleChildScrollView(
                        controller: _scroll,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                children: [
                                  for (var i = 0; i < left.length; i++)
                                    _tile(
                                      MatchSide.left,
                                      i,
                                      left[i],
                                      _session.selectedLeft == i,
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                children: [
                                  for (var i = 0; i < right.length; i++)
                                    _tile(
                                      MatchSide.right,
                                      i,
                                      right[i],
                                      _session.selectedRight == i,
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (_moreBelow)
                        const Positioned(
                          key: ValueKey('match-more-below'),
                          left: 0,
                          right: 0,
                          bottom: 0,
                          child: IgnorePointer(
                            child: Center(
                              child: Text(
                                '↓ 往下滑，还有',
                                style: TextStyle(
                                  color: LxColors.textSecondary,
                                  backgroundColor: Color(0xE6FFFFFF),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
