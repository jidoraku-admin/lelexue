// CH-07-b：词语接龙界面。
//
// 挂载框架出牌（CardPlayConfig，0039 裁-3）：点手牌里含有接龙字的词语，接在上一个词后面。
// 判定由 WordChainSession（CardPlayEngine）完成，界面只渲染。
// CH-72：外框改共通 v2 LessonScaffold，手牌改 ChoiceTile，答错讲解改 FeedbackSheet，按钮改 LxButton。

import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart'
    show ChoiceTile, FeedbackSheet, LessonScaffold, LxButton, LxCard, LxColors;
import 'package:shared/game_kit/game_kit.dart';

import '../domain/word_chain_session.dart';
import 'learn_page.dart';
import '../feedback_entry.dart';

import 'package:shared/feedback/feedback.dart' show FeedbackTargetKind;

/// 自动进下一题的停留时长（测试用）。
const autoNextDelayForTest = Duration(milliseconds: 1500);

class WordChainPage extends StatefulWidget {
  const WordChainPage({
    super.key,
    required this.rounds,
    required this.onAnswer,
    this.onExit,
    this.onComplete,
  });

  final List<WordChainRound> rounds;
  final AnswerReporter onAnswer;
  final VoidCallback? onExit;

  /// 本步全部完成（通关）时回调一次，供入口记录单元进度。
  final VoidCallback? onComplete;

  @override
  State<WordChainPage> createState() => _WordChainPageState();
}

class _WordChainPageState extends State<WordChainPage> {
  static const _prompt = '点一点含有接龙字的词语';

  int _roundIndex = 0;

  /// 本组出题队列；答错讲解点「继续」后，该题移到队尾再出一次（CH-RV-92 A2，每题只移一次）。
  late final List<WordChainRound> _queue = List.of(widget.rounds);
  final Set<String> _requeued = {};
  late WordChainSession _session = _open();
  String _feedback = _prompt;
  bool _wrongNow = false;

  /// 本次已接完的接龙字（CH-66-b：通关小结「本次学会了」）。
  final Set<String> _learned = {};

  WordChainSession _open() =>
      WordChainSession(_queue[_roundIndex], widget.onAnswer);

  bool get _last => _roundIndex + 1 >= _queue.length;

  Timer? _autoNext;

  /// CH-66-b A3：接完一题后稍停即自动进下一题（「下一题」按钮保留作即时跳过）。
  static const autoNextDelay = autoNextDelayForTest;

  @override
  void dispose() {
    _autoNext?.cancel();
    super.dispose();
  }

  void _tap(int index) {
    setState(() {
      final ok = _session.play(index);
      _feedback = ok ? '接上了！' : '这个词不含接龙字，先看讲解，点「继续」稍后再来一次';
      _wrongNow = !ok;
    });
    if (_session.finished) {
      _learned.add(_queue[_roundIndex].start.key);
    }
    if (_session.finished && _last) widget.onComplete?.call();
    if (_session.finished && !_last) {
      final next = _roundIndex + 1;
      _autoNext?.cancel();
      _autoNext = Timer(autoNextDelay, () {
        if (mounted && _roundIndex + 1 == next) _goto(next);
      });
    }
  }

  /// 答错讲解点「继续」：该题移到队尾再出（已在队尾或已移过则原题重开）。
  void _continueAfterWrong() {
    final round = _queue[_roundIndex];
    if (!_last && _requeued.add(round.id)) {
      _queue.removeAt(_roundIndex);
      _queue.add(round);
    }
    _goto(_roundIndex);
  }

  void _goto(int roundIndex) {
    _autoNext?.cancel();
    setState(() {
      _roundIndex = roundIndex;
      _session = _open();
      _feedback = _prompt;
      _wrongNow = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final round = _queue[_roundIndex];
    final done = _session.finished;
    final Widget? sheet;
    if (_wrongNow) {
      sheet = FeedbackSheet.explain(
        key: const ValueKey('chain-continue'),
        message: _feedback,
        onContinue: _continueAfterWrong,
      );
    } else if (done) {
      sheet = FeedbackSheet.correct(
        key: const ValueKey('chain-feedback-sheet'),
        message: _feedback,
      );
    } else {
      sheet = null;
    }
    return LessonScaffold(
      subject: 'chinese',
      report: chineseReportButton(
        targetId: 'word_chain',
        kind: FeedbackTargetKind.game,
      ),
      title: '词语接龙',
      report: chineseReportButton(
        targetId: 'word_chain',
        kind: FeedbackTargetKind.game,
      ),
      phase: 1,
      step: _roundIndex,
      total: _queue.length,
      onClose: widget.onExit ?? () => Navigator.maybeOf(context)?.maybePop(),
      feedback: sheet,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '第 ${_roundIndex + 1}/${_queue.length} 题 · 接龙字「${round.start.key}」',
              key: const ValueKey('chain-title'),
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w600,
                color: LxColors.text,
              ),
            ),
            if (round.hint.isNotEmpty)
              Text(
                round.hint,
                style: const TextStyle(color: LxColors.textSecondary),
              ),
            const SizedBox(height: 12),
            LxCard(
              child: Text(
                '当前词语：${_session.top.item.prompt}',
                key: const ValueKey('chain-top'),
                style: const TextStyle(fontSize: 24, color: LxColors.text),
              ),
            ),
            const SizedBox(height: 8),
            if (sheet == null)
              Text(
                _feedback,
                key: const ValueKey('chain-feedback'),
                style: const TextStyle(color: LxColors.text),
              ),
            if (_wrongNow) const BackToLearnButton(kind: 'word'),
            Text(
              '接错 ${_session.mistakes} 次',
              key: const ValueKey('chain-mistakes'),
              style: const TextStyle(color: LxColors.text),
            ),
            const SizedBox(height: 12),
            for (var i = 0; i < _session.hand.length; i++) ...[
              ChoiceTile(
                key: ValueKey('chain-card-${_session.hand[i].item.id}'),
                subject: 'chinese',
                label: _session.hand[i].item.prompt,
                onTap: (done || _wrongNow) ? null : () => _tap(i),
              ),
              const SizedBox(height: 8),
            ],
            if (done) ...[
              const SizedBox(height: 8),
              const Text(
                '这一题接完了！',
                key: ValueKey('chain-done'),
                style: TextStyle(color: LxColors.text),
              ),
              if (_last)
                Text(
                  '本次学会了：${_learned.map((k) => '「$k」').join()}的词语接龙',
                  key: const ValueKey('chain-learned'),
                  style: const TextStyle(color: LxColors.text),
                ),
              const SizedBox(height: 8),
              if (_last)
                LxButton.primary(
                  key: const ValueKey('chain-restart'),
                  label: '全部完成，再玩一次',
                  onPressed: () {
                    _learned.clear();
                    _goto(0);
                  },
                )
              else
                LxButton.primary(
                  key: const ValueKey('chain-next'),
                  label: '下一题',
                  onPressed: () => _goto(_roundIndex + 1),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
