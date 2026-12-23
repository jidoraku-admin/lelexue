// CH-86 要求页 05：短文圈句。题干给问题，孩子在短文里点出答案那一句。
// 圈对高亮并复述；圈错提示「再读读问题」；连错 2 次高亮答案句；不限次圈选、无倒计时。
// 无 answerSentence 的题回退到 ReadingPage（见 buildReadingPage）。

import 'package:material_ui/material_ui.dart';
import 'package:shared/game_kit/game_kit.dart';
import 'package:shared/widgets/widgets.dart'
    show
        FeedbackSheet,
        LessonScaffold,
        LxButton,
        LxCard,
        LxColors,
        ResultScaffold;

import '../domain/passage_sentences.dart';
import '../domain/reading_session.dart';
import '../domain/streak.dart';
import 'reading_page.dart';

/// 入口选择：全部题带 answerSentence 用圈句，否则回退原选择题页面。
Widget buildReadingPage({
  required ReadingData data,
  required AnswerReporter onAnswer,
  VoidCallback? onExit,
  VoidCallback? onComplete,
}) => data.supportsCircle
    ? PassageCirclePage(
        data: data,
        onAnswer: onAnswer,
        onExit: onExit,
        onComplete: onComplete,
      )
    : ReadingPage(
        data: data,
        onAnswer: onAnswer,
        onExit: onExit,
        onComplete: onComplete,
      );

class PassageCirclePage extends StatefulWidget {
  const PassageCirclePage({
    super.key,
    required this.data,
    required this.onAnswer,
    this.onExit,
    this.onComplete,
  });

  final ReadingData data;
  final AnswerReporter onAnswer;
  final VoidCallback? onExit;
  final VoidCallback? onComplete;

  @override
  State<PassageCirclePage> createState() => _PassageCirclePageState();
}

class _PassageCirclePageState extends State<PassageCirclePage> {
  late ReadingSession _session = ReadingSession(widget.data);
  late final List<String> _sentences = splitSentences(widget.data.passage);
  final _streak = Streak();
  final Stopwatch _watch = Stopwatch()..start();
  int? _right; // 刚圈对的句序号（等待点「下一题」）
  int? _tried; // 刚圈错的句序号
  int _misses = 0; // 当前题连错次数

  void _tap(int i) {
    final q = _session.current;
    if (q == null || _right != null) return;
    final outcome = _session.circle(i);
    widget.onAnswer(
      GameAnswer(
        itemId: q.id,
        correct: outcome == ReadingOutcome.correct,
        durationMs: _watch.elapsedMilliseconds,
      ),
    );
    setState(() {
      if (outcome == ReadingOutcome.correct) {
        _streak.hit();
        _right = i;
        _tried = null;
        _misses = 0;
        if (_session.isComplete) widget.onComplete?.call();
      } else {
        _streak.miss();
        _tried = i;
        _misses++;
      }
    });
  }

  void _next() => setState(() {
    _right = null;
    _watch
      ..reset()
      ..start();
  });

  void _restart() => setState(() {
    _session = ReadingSession(widget.data);
    _streak.reset();
    _right = null;
    _tried = null;
    _misses = 0;
    _watch
      ..reset()
      ..start();
  });

  Color? _bg(int i, int? hint) {
    if (i == _right) return const Color(0xFFFFF3B0);
    if (i == hint) return const Color(0xFFD8F0FF);
    if (i == _tried) return const Color(0xFFFFE0E0);
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final q = _session.current;
    final hint = (q != null && _misses >= 2) ? q.answerSentence : null;
    final finished = _session.isComplete;
    final Widget? sheet;
    if (_right != null) {
      sheet = FeedbackSheet.correct(
        key: const ValueKey('circle-feedback-sheet'),
        message: finished ? '你找到了答案在哪！' : '就是这一句告诉我们答案。',
      );
    } else if (_tried != null) {
      sheet = FeedbackSheet.explain(
        key: const ValueKey('circle-feedback-sheet'),
        message: '再读读问题，再圈一次',
        onContinue: () => setState(() => _tried = null),
      );
    } else {
      sheet = null;
    }
    return LessonScaffold(
      subject: 'chinese',
      title: '阅读 · 圈出答案句',
      phase: 1,
      step: _session.solvedCount,
      total: _session.total,
      onClose: widget.onExit ?? () => Navigator.maybeOf(context)?.maybePop(),
      feedback: sheet,
      body: ListView(
        children: [
          if (q != null)
            Text(
              q.question,
              key: const ValueKey('question'),
              style: const TextStyle(fontSize: 18, color: LxColors.text),
            ),
          const SizedBox(height: 8),
          LxCard(
            child: Wrap(
              children: [
                for (var i = 0; i < _sentences.length; i++)
                  GestureDetector(
                    key: ValueKey('sentence-$i'),
                    onTap: () => _tap(i),
                    child: Container(
                      key: ValueKey(
                        i == _right
                            ? 'sentence-right'
                            : (i == hint
                                  ? 'sentence-hint'
                                  : 'sentence-plain-$i'),
                      ),
                      color: _bg(i, hint),
                      child: Text(
                        _sentences[i],
                        style: const TextStyle(color: LxColors.text),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            '读短文，点一点答案那一句',
            key: ValueKey('feedback'),
            style: TextStyle(color: LxColors.textSecondary),
          ),
          if (_right != null && !finished) ...[
            const SizedBox(height: 12),
            LxButton.primary(
              key: const ValueKey('circle-next'),
              label: '下一题',
              onPressed: _next,
            ),
          ],
          if (_right != null && finished) ...[
            const SizedBox(height: 12),
            ResultScaffold(
              key: const ValueKey('session-result'),
              learnedNames: const [],
              rewardLine: '你找到了答案在哪！${_streak.summary(_session.total)}',
              primaryLabel: '再玩一次',
              onPrimary: _restart,
              onGrowth:
                  widget.onExit ?? () => Navigator.maybeOf(context)?.maybePop(),
            ),
          ],
        ],
      ),
    );
  }
}
