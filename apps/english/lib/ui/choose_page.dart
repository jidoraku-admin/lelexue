import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../domain/choose_question.dart';
import '../domain/judge_choose.dart';
import '../domain/judge_listen_choose.dart' show JudgeVerdict;
import 'choose_card.dart';
import 'english_settlement.dart';
import 'feedback_button.dart';

/// 选择页面（WBS 9.5，英语-38）：把题目数据、界面组件与判题连起来。
class ChoosePage extends StatefulWidget {
  const ChoosePage({super.key, required this.questions, this.onFinished});

  final List<ChooseQuestion> questions;

  /// 答完全部题目后回调，参数为得分与题数。
  final void Function(int score, int total)? onFinished;

  @override
  State<ChoosePage> createState() => _ChoosePageState();
}

class _ChoosePageState extends State<ChoosePage> {
  int _current = 0;
  int _score = 0;
  JudgeVerdict? _verdict;
  bool _answered = false;

  void _choose(int index) {
    final q = widget.questions[_current];
    final j = judgeChoose(
      answerIndex: q.answerIndex,
      chosen: index,
      optionCount: q.options.length,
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
    setState(() {
      _current++;
      _verdict = null;
      _answered = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.questions.isEmpty) {
      return const Center(child: Text('暂无选择题'));
    }
    if (_current >= widget.questions.length) {
      return EnglishSettlement(
        key: const Key('chp-done'),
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
        onReplay: () => setState(() {
          _current = 0;
          _score = 0;
          _verdict = null;
          _answered = false;
        }),
        onBack: () => Navigator.of(context).maybePop(),
      );
    }
    final q = widget.questions[_current];
    return Column(
      children: [
        Text(
          '第 ${_current + 1} / ${widget.questions.length} 题',
          key: const Key('chp-progress'),
        ),
        ChooseCard(
          key: ValueKey(q.id),
          stemText: q.stem,
          options: q.options,
          onChoose: _choose,
          isCorrect: (i) => i == q.answerIndex,
        ),
        if (_verdict != null) ...[
          Text(
            _verdict == JudgeVerdict.correct ? '答对了！' : '再想想：${q.explanation}（可以改选别的答案再试一次）',
            key: const Key('chp-feedback'),
          ),
          FeedbackButton(questionId: q.id),
          LxButton.primary(
            key: const Key('chp-next'),
            label: '下一题',
            onPressed: _next,
          ),
        ],
      ],
    );
  }
}
