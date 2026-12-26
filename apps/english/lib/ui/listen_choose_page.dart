import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../data/caption_store.dart';
import '../domain/judge_listen_choose.dart';
import '../domain/listen_choose_question.dart';
import '../domain/listening_player.dart';
import 'english_settlement.dart';
import 'feedback_button.dart';
import 'listen_choose_card.dart';

/// 听选页面（WBS 9.5，英语-37）：把题目数据、界面组件、判题与播放次数限制连起来。
/// 音频播放由 [onSpeak] 交给上层（真实环境接 SpeechPlayer）。
class ListenChoosePage extends StatefulWidget {
  const ListenChoosePage({
    super.key,
    required this.questions,
    required this.onSpeak,
    this.onFinished,
  });

  final List<ListenChooseQuestion> questions;
  final void Function(String audioKey, double rate) onSpeak;

  /// 答完全部题目后回调，参数为得分与题数。
  final void Function(int score, int total)? onFinished;

  @override
  State<ListenChoosePage> createState() => _ListenChoosePageState();
}

class _ListenChoosePageState extends State<ListenChoosePage> {
  final _player = ListeningPlayer();
  int _current = 0;
  int _score = 0;
  JudgeVerdict? _verdict;
  bool _answered = false;

  ListenChooseQuestion get _q => widget.questions[_current];

  void _choose(int index) {
    final q = _q;
    final j = judgeListenChoose(
      answerIndex: q.answerIndex,
      chosen: index,
      optionCount: q.options.length,
      hasAudio: q.audio.isNotEmpty,
    );
    setState(() {
      // 只有第一次作答计分；答错后改选对了不再加分。
      if (!_answered) {
        _score += j.score;
        _answered = true;
      }
      _verdict = j.verdict;
    });
  }

  void _next() {
    if (_current + 1 >= widget.questions.length) {
      widget.onFinished?.call(_score, widget.questions.length);
      setState(() => _current = widget.questions.length);
      return;
    }
    _player.resetForNextQuestion();
    setState(() {
      _current++;
      _verdict = null;
      _answered = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.questions.isEmpty) {
      return const Center(child: Text('暂无听选题'));
    }
    if (_current >= widget.questions.length) {
      return EnglishSettlement(
        key: const Key('lcp-done'),
        firstTryCorrect: _score,
        total: widget.questions.length,
        learned: [
          for (final q in widget.questions)
            if (q.explanation.isNotEmpty)
              SettlementLearnedItem(
                title: q.options[q.answerIndex],
                explanation: q.explanation,
              ),
        ],
        onReplay: () {
          _player.resetForNextQuestion();
          setState(() {
            _current = 0;
            _score = 0;
            _verdict = null;
            _answered = false;
          });
        },
        onBack: () => Navigator.of(context).maybePop(),
      );
    }
    final q = _q;
    return Column(
      children: [
        Text(
          '第 ${_current + 1} / ${widget.questions.length} 题',
          key: const Key('lcp-progress'),
        ),
        Text(q.prompt),
        ListenChooseCard(
          key: ValueKey(q.id),
          player: _player,
          options: q.options,
          onPlay: (rate) {
            widget.onSpeak(q.audio, rate);
            setState(() {});
          },
          onChoose: _choose,
          isCorrect: (i) => i == q.answerIndex,
        ),
        if (q.audio.isNotEmpty)
          AudioCaption(
            key: const Key('lcp-caption'),
            text: q.audio,
            playedCount: _player.played,
            settings: englishCaptions,
            resetKey: q.id,
          ),
        if (_verdict != null) ...[
          Text(
            _verdict == JudgeVerdict.correct
                ? '答对了！'
                : '再想想：${q.explanation}\n可以改选别的答案再试一次',
            key: const Key('lcp-feedback'),
          ),
          FeedbackButton(questionId: q.id),
          LxButton.primary(
            key: const Key('lcp-next'),
            onPressed: _next,
            label: '下一题',
          ),
        ],
      ],
    );
  }
}
