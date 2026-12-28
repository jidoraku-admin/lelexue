// CH-137：文字找茬界面。一段原创短文里藏着错别字，点出错字、选对的字改正；找全才算完成。
// 不限时、不扣分；点错只提示。外框用共通 LessonScaffold，结算用共通 SettlementPanel。
import 'package:material_ui/material_ui.dart';
import 'package:shared/game_kit/game_kit.dart';
import 'package:shared/widgets/widgets.dart'
    show
        ChoiceState,
        ChoiceTile,
        GameSubmitButton,
        LessonScaffold,
        LxCard,
        LxColors,
        SettlementLearnedItem,
        SettlementPanel;

import '../data/spot_items.dart';
import '../domain/spot_session.dart';
import '../feedback_entry.dart';
import 'tap_guide.dart';

import 'package:shared/feedback/feedback.dart' show FeedbackTargetKind;

class SpotPage extends StatefulWidget {
  const SpotPage({
    super.key,
    required this.passages,
    required this.onAnswer,
    this.onExit,
    this.onComplete,
  });

  final List<SpotPassage> passages;
  final AnswerReporter onAnswer;
  final VoidCallback? onExit;
  final VoidCallback? onComplete;

  @override
  State<SpotPage> createState() => _SpotPageState();
}

class _SpotPageState extends State<SpotPage> {
  static const _idle = '短文里藏着错别字，点一点你觉得不对的字';
  int _index = 0;
  late SpotSession _s = SpotSession(widget.passages[0], widget.onAnswer);
  String _msg = _idle;
  bool _guide = true;

  /// 点错或改错过的短文序号，结算页「一次全对」篇数。
  final _missed = <int>{};

  bool get _allDone => _index >= widget.passages.length;

  void _next() {
    setState(() {
      _index++;
      _msg = _idle;
      if (_allDone) {
        widget.onComplete?.call();
      } else {
        _s = SpotSession(widget.passages[_index], widget.onAnswer);
      }
    });
  }

  void _restart() {
    setState(() {
      _index = 0;
      _missed.clear();
      _s = SpotSession(widget.passages[0], widget.onAnswer);
      _msg = _idle;
    });
  }

  void _tap(int i) {
    setState(() {
      _guide = false;
      switch (_s.tap(i)) {
        case SpotTap.notError:
          _missed.add(_index);
          _msg = '这个字没有错，再读一读';
        case SpotTap.alreadyFixed:
          break;
        case SpotTap.pick:
          _msg = '找到啦！它应该改成哪个字？';
      }
    });
  }

  void _choose(String o) {
    setState(() {
      switch (_s.choose(o)) {
        case SpotFix.fixed:
          _msg = _s.isComplete ? '错字全找到了！' : '改对了，还有错字哦';
        case SpotFix.wrongFix:
          _missed.add(_index);
          _msg = '再想想，换一个字试试';
      }
    });
  }

  Widget _char(int i) {
    final fixed = _s.isFixed(i);
    final picking = _s.picking == i;
    return GestureDetector(
      key: ValueKey('spot-char-$i'),
      onTap: _s.isComplete ? null : () => _tap(i),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
        decoration: BoxDecoration(
          color: fixed
              ? const Color(0x3300A650)
              : picking
              ? const Color(0x33FFC107)
              : null,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          _s.charAt(i),
          style: const TextStyle(fontSize: 28, color: LxColors.text),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final exit = widget.onExit ?? () => Navigator.maybeOf(context)?.maybePop();
    if (_allDone) {
      return LessonScaffold(
        subject: 'chinese',
        title: '文字找茬',
        report: chineseReportButton(
          targetId: 'spot',
          kind: FeedbackTargetKind.game,
        ),
        phase: 1,
        step: widget.passages.length,
        total: widget.passages.length,
        onClose: exit,
        body: SettlementPanel(
          key: const ValueKey('spot-result'),
          completed: true,
          firstTryCorrect: widget.passages.length - _missed.length,
          total: widget.passages.length,
          rewardText: '${widget.passages.length} 篇短文的错别字都找全了',
          learned: [
            for (final p in widget.passages)
              for (final e in p.errors)
                SettlementLearnedItem(
                  title: '「${e.wrong}」应改为「${e.right}」',
                  explanation: '短文里的「${e.wrong}」写错了，正确的字是「${e.right}」。',
                ),
          ],
          onReplay: _restart,
          onNext: exit,
          onBackToLesson: exit,
        ),
      );
    }
    final e = _s.pickingError;
    return LessonScaffold(
      subject: 'chinese',
      title: '文字找茬 · 当小老师',
      report: chineseReportButton(
        targetId: 'spot',
        kind: FeedbackTargetKind.game,
      ),
      phase: 1,
      // CH-205：改完当前这篇的错字，进度条就记这一篇已完成，不等点「下一篇」。
      step: _index + (_s.isComplete ? 1 : 0),
      total: widget.passages.length,
      onClose: exit,
      body: SingleChildScrollView(
        child: Column(
          children: [
            Text(
              '已改正 ${_s.fixedCount} / ${_s.total} 个错字',
              key: const ValueKey('spot-progress'),
              style: const TextStyle(color: LxColors.textSecondary),
            ),
            const SizedBox(height: 4),
            Text(_msg, key: const ValueKey('spot-msg')),
            if (_guide) const TapGuide(label: '点一下你觉得不对的字'),
            const SizedBox(height: 12),
            LxCard(
              child: Wrap(
                children: [for (var i = 0; i < _s.length; i++) _char(i)],
              ),
            ),
            const SizedBox(height: 12),
            if (e != null)
              Wrap(
                spacing: 12,
                children: [
                  for (final o in _s.shuffledOptions(e))
                    SizedBox(
                      width: 96,
                      child: ChoiceTile(
                        key: ValueKey('spot-opt-$o'),
                        subject: 'chinese',
                        label: o,
                        state: ChoiceState.normal,
                        onTap: () => _choose(o),
                      ),
                    ),
                ],
              ),
            if (_s.isComplete)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: GameSubmitButton(
                  key: const ValueKey('spot-next'),
                  onPressed: _next,
                  label: _index + 1 >= widget.passages.length ? '完成' : '下一篇',
                ),
              ),
          ],
        ),
      ),
    );
  }
}
