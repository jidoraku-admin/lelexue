// §6B 第 4 步「分析内容主要意思」：阅读选择题界面。
//
// 上方是短文，下方是当前题目的选项。选错先翻讲解，点「继续」后本题队尾再出；全部答完后显示完成与重玩。

import 'package:shared/game_kit/game_kit.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/streak.dart';
import 'learn_page.dart';
import '../domain/reading_session.dart';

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

  /// 由入口注入的返回动作；为空时不显示返回按钮。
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
          _streak.hit();
          _feedback = _session.isComplete ? '全部答完！' : _streak.decorate('对了！');
          if (_session.isComplete) widget.onComplete?.call();
          _watch
            ..reset()
            ..start();
        case ReadingOutcome.wrong:
          _streak.miss();
          _feedback = '再读一读短文，点「继续」，这题稍后再来一次';
      }
    });
  }

  /// 答错讲解点「继续」：该题放到本组队尾再出一次（CH-RV-92 A2）。
  void _continue() {
    setState(() {
      _session.continueAfterWrong();
      _feedback = _hintIdle;
    });
  }

  void _restart() {
    setState(() {
      _session = ReadingSession(widget.data);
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
    return Scaffold(
      appBar: AppBar(
        title: const Text('分析内容主要意思 · 阅读选择'),
        leading: widget.onExit == null
            ? null
            : IconButton(
                icon: const Icon(Icons.arrow_back),
                tooltip: '返回',
                onPressed: widget.onExit,
              ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(widget.data.passage, key: const ValueKey('passage')),
            const SizedBox(height: 16),
            Text(
              '已完成 ${_session.solvedCount} / ${_session.total}',
              key: const ValueKey('progress'),
            ),
            const SizedBox(height: 4),
            Text(_feedback, key: const ValueKey('feedback')),
            if (_session.wrongPending) ...[
              const BackToLearnButton(kind: 'skill'),
              FilledButton(
                key: const ValueKey('reading-continue'),
                onPressed: _continue,
                child: const Text('继续'),
              ),
            ],
            const SizedBox(height: 16),
            if (q != null) ...[
              Text(
                q.question,
                key: const ValueKey('question'),
                style: const TextStyle(fontSize: 18),
              ),
              const SizedBox(height: 12),
              for (var i = 0; i < q.options.length; i++) ...[
                OutlinedButton(
                  key: ValueKey('reading-option-$i'),
                  onPressed: _session.wrongPending ? null : () => _pick(i),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(q.options[i]),
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ],
            if (_session.isComplete)
              Text(
                _streak.summary(_session.total),
                key: const ValueKey('session-summary'),
              ),
            if (_session.isComplete)
              FilledButton(
                key: const ValueKey('restart'),
                onPressed: _restart,
                child: const Text('再玩一次'),
              ),
          ],
        ),
      ),
    );
  }
}
