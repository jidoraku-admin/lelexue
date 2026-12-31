// §6B 第 4 步「分析内容主要意思」：阅读选择题界面。
//
// 上方是短文，下方是当前题目的选项。选错先翻讲解，点「我知道了」后本题队尾再出；全部答完后显示完成与重玩。
// CH-72：外框改共通 v2 的 LessonScaffold，选项改 ChoiceTile，答对答错改 FeedbackSheet。

import 'package:shared/game_kit/game_kit.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart'
    show
        ChoiceTile,
        FeedbackSheet,
        LessonScaffold,
        LxCard,
        LxColors,
        SettlementLearnedItem;

import '../domain/streak.dart';
import 'chinese_settlement.dart';
import 'learn_page.dart';
import '../domain/reading_session.dart';
import '../feedback_entry.dart';

import 'package:shared/feedback/feedback.dart' show FeedbackTargetKind;

class ReadingPage extends StatefulWidget {
  const ReadingPage({
    super.key,
    required this.data,
    required this.onAnswer,
    this.onExit,
    this.onComplete,
  });

  final ReadingData data;

  /// 每次作答上报一次（itemId 为题目 id）。
  final AnswerReporter onAnswer;

  /// 由入口注入的返回动作；为空时点 ✕ 退出当前路由。
  final VoidCallback? onExit;

  /// 本步全部完成（通关）时回调一次，供入口记录单元进度。
  final VoidCallback? onComplete;

  @override
  State<ReadingPage> createState() => _ReadingPageState();
}

class _ReadingPageState extends State<ReadingPage> {
  static const _hintIdle = '读短文，选出正确的答案';

  late ReadingSession _session = ReadingSession(widget.data);
  final _streak = Streak();
  String _feedback = _hintIdle;

  /// 本局答错过的题（共通结算页星级按首次就答对的题数算）。
  final Set<String> _missed = {};
  final Stopwatch _watch = Stopwatch()..start();

  void _pick(int index) {
    final q = _session.current;
    if (q == null) return;
    final elapsed = _watch.elapsedMilliseconds;
    final outcome = _session.pick(index);
    widget.onAnswer(
      GameAnswer(
        itemId: q.id,
        correct: outcome == ReadingOutcome.correct,
        durationMs: elapsed,
      ),
    );
    setState(() {
      switch (outcome) {
        case ReadingOutcome.correct:
          _streak.hit(retry: _missed.contains(q.id));
          _feedback = _session.isComplete ? '全部答完！' : _streak.decorate('对了！');
          if (_session.isComplete) widget.onComplete?.call();
          _watch
            ..reset()
            ..start();
        case ReadingOutcome.wrong:
          _streak.miss();
          _missed.add(q.id);
          // CH-262：答错要告诉学生答案是什么，不能只说「再读一读」。
          final ans = q.answerIndex >= 0 && q.answerIndex < q.options.length
              ? q.options[q.answerIndex]
              : null;
          final why = q.why;
          _feedback = ans == null
              ? '再读一读短文，点「我知道了」，这题稍后再来一次'
              : why == null
              ? '这题的答案是「$ans」。再读一读短文，点「我知道了」，这题稍后再来一次'
              : '这题的答案是「$ans」。$why点「我知道了」，这题稍后再来一次';
      }
    });
  }

  /// 答错讲解点「我知道了」：该题放到本组队尾再出一次（CH-RV-92 A2）。
  void _continue() {
    setState(() {
      _session.continueAfterWrong();
      _feedback = _hintIdle;
    });
  }

  void _restart() {
    setState(() {
      _session = ReadingSession(widget.data);
      _missed.clear();
      _streak.reset();
      _feedback = _hintIdle;
      _watch
        ..reset()
        ..start();
    });
  }

  @override
  Widget build(BuildContext context) {
    final q = _session.current;
    final pending = _session.wrongPending;
    final Widget? sheet;
    if (pending) {
      sheet = FeedbackSheet.explain(
        key: const ValueKey('reading-feedback-sheet'),
        message: _feedback,
        onContinue: _continue,
      );
    } else if (_feedback != _hintIdle) {
      sheet = FeedbackSheet.correct(
        key: const ValueKey('reading-feedback-sheet'),
        message: _feedback,
      );
    } else {
      sheet = null;
    }
    return LessonScaffold(
      subject: 'chinese',
      title: '阅读选择',
      report: chineseReportButton(
        targetId: 'reading',
        kind: FeedbackTargetKind.game,
      ),
      phase: 1,
      step: (_session.solvedCount + 1).clamp(1, _session.total),
      total: _session.total,
      onClose: widget.onExit ?? () => Navigator.maybeOf(context)?.maybePop(),
      body: _session.isComplete
          ? _doneBody()
          : ListView(
              children: [
                LxCard(
                  child: Text(
                    widget.data.passage,
                    key: const ValueKey('passage'),
                    style: const TextStyle(color: LxColors.text),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  '已完成 ${_session.solvedCount} / ${_session.total}',
                  key: const ValueKey('progress'),
                  style: const TextStyle(color: LxColors.textSecondary),
                ),
                if (sheet == null) ...[
                  const SizedBox(height: 4),
                  Text(
                    _hintIdle,
                    key: const ValueKey('feedback'),
                    style: const TextStyle(color: LxColors.text),
                  ),
                ],
                if (pending) const BackToLearnButton(kind: 'skill'),
                const SizedBox(height: 16),
                if (q != null) ...[
                  Text(
                    q.question,
                    key: const ValueKey('question'),
                    style: const TextStyle(fontSize: 18, color: LxColors.text),
                  ),
                  const SizedBox(height: 12),
                  for (var i = 0; i < q.options.length; i++) ...[
                    ChoiceTile(
                      key: ValueKey('reading-option-$i'),
                      subject: 'chinese',
                      label: q.options[i],
                      onTap: pending ? null : () => _pick(i),
                    ),
                    const SizedBox(height: 8),
                  ],
                ],
                // 讲解框放在题卡下面、与题卡同宽，按钮随内容滚动可见。
                if (!_session.isComplete && sheet != null) ...[
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: sheet,
                  ),
                ],
              ],
            ),
    );
  }

  String get _summary => _streak.summary(
    _session.total,
    firstTry: (_session.total - _missed.length).clamp(0, _session.total),
  );

  Widget _doneBody() => Column(
    children: [
      if (_summary.isNotEmpty)
        Text(
          _summary,
          key: const ValueKey('session-summary'),
          style: const TextStyle(color: LxColors.text),
        ),
      Expanded(
        child: chineseSettlement(
          key: const ValueKey('reading-settlement'),
          firstTryCorrect: (_session.total - _missed.length).clamp(
            0,
            _session.total,
          ),
          total: _session.total,
          learnedTitle: '这一局学到了什么',
          learned: [
            // 题目和答案分两行。
            for (final q in widget.data.questions)
              SettlementLearnedItem(
                title: '${q.question}\n答案：${q.options[q.answerIndex]}',
                explanation: (q.why?.isNotEmpty ?? false)
                    ? q.why!
                    : '再读一读短文，找找依据。',
              ),
          ],
          onReplay: _restart,
          onForward:
              widget.onExit ?? () => Navigator.maybeOf(context)?.maybePop(),
        ),
      ),
    ],
  );
}
