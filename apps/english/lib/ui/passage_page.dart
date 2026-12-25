import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../domain/judge_listen_choose.dart' show JudgeVerdict;
import '../domain/judge_passage.dart';
import '../domain/passage_question.dart';
import 'english_settlement.dart';
import 'feedback_button.dart';
import 'passage_card.dart';

/// 短文判断页面（WBS 9.5，英语-41）：把题目数据、界面组件与判题连起来。
class PassagePage extends StatefulWidget {
  const PassagePage({super.key, required this.questions, this.onFinished});

  final List<PassageQuestion> questions;

  /// 答完全部题目后回调，参数为得分与题数。
  final void Function(int score, int total)? onFinished;

  @override
  State<PassagePage> createState() => _PassagePageState();
}

class _PassagePageState extends State<PassagePage> {
  int _current = 0;
  int _score = 0;
  JudgeVerdict? _verdict;

  void _choose(int index) {
    final q = widget.questions[_current];
    final j = judgeJudgePassage(
      answerIndex: q.answerIndex,
      chosen: index,
      optionCount: q.options.length,
      level: q.level,
    );
    setState(() {
      _verdict = j.verdict;
      _score += j.score;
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
    });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.questions.isEmpty) {
      return const Center(child: Text('暂无短文判断题'));
    }
    if (_current >= widget.questions.length) {
      return EnglishSettlement(
        key: const Key('psp-done'),
        firstTryCorrect: _score,
        total: widget.questions.length,
        learned: [
          for (final q in widget.questions)
            if (q.explanation.isNotEmpty)
              SettlementLearnedItem(
                title: (q.passage.length > 24
                    ? '${q.passage.substring(0, 24)}…'
                    : q.passage),
                explanation: q.explanation,
              ),
        ],
        onReplay: () => setState(() {
          _current = 0;
          _score = 0;
          _verdict = null;
        }),
        onBack: () => Navigator.of(context).maybePop(),
      );
    }
    final q = widget.questions[_current];
    return Column(
      children: [
        Text(
          '第 ${_current + 1} / ${widget.questions.length} 题',
          key: const Key('psp-progress'),
        ),
        PassageCard(
          key: ValueKey(q.id),
          passage: q.passage,
          options: q.options,
          onChoose: _choose,
        ),
        if (_verdict != null) ...[
          Text(
            _verdict == JudgeVerdict.correct ? '答对了！' : '再想想：${q.explanation}',
            key: const Key('psp-feedback'),
          ),
          FeedbackButton(questionId: q.id),
          LxButton.primary(
            key: const Key('psp-next'),
            label: '下一题',
            onPressed: _next,
          ),
        ],
      ],
    );
  }
}
