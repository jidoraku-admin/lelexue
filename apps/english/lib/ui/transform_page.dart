import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../domain/judge_choose.dart' show ChooseJudgement;
import '../domain/judge_listen_choose.dart' show JudgeVerdict;
import '../domain/judge_transform.dart';
import '../domain/transform_question.dart';
import 'english_settlement.dart';
import 'feedback_button.dart';
import 'transform_card.dart';

/// 句型转换页面（WBS 9.5，英语-40）：把题目数据、界面组件与判题连起来。
class TransformPage extends StatefulWidget {
  const TransformPage({super.key, required this.questions, this.onFinished});

  final List<TransformQuestion> questions;

  /// 答完全部题目后回调，参数为得分与题数。
  final void Function(int score, int total)? onFinished;

  @override
  State<TransformPage> createState() => _TransformPageState();
}

class _TransformPageState extends State<TransformPage> {
  int _current = 0;
  int _score = 0;
  JudgeVerdict? _verdict;

  void _apply(ChooseJudgement j) {
    setState(() {
      _verdict = j.verdict;
      _score += j.score;
    });
  }

  void _submitText(TransformQuestion q, String input) => _apply(
    judgeTransformText(
      accepted: q.accepted ?? const [],
      input: input,
      level: q.level,
    ),
  );

  void _submitSequence(TransformQuestion q, List<String> chosen) => _apply(
    judgeTransformSequence(
      order: q.order ?? const [],
      chosen: chosen,
      level: q.level,
    ),
  );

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
      return const Center(child: Text('暂无句型转换题'));
    }
    if (_current >= widget.questions.length) {
      return EnglishSettlement(
        key: const Key('tfp-done'),
        firstTryCorrect: _score,
        total: widget.questions.length,
        learned: [
          for (final q in widget.questions)
            if (q.explanation.isNotEmpty)
              SettlementLearnedItem(
                title: (q.accepted?.isNotEmpty ?? false)
                    ? q.accepted!.first
                    : q.stem,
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
          key: const Key('tfp-progress'),
        ),
        TransformCard(
          key: ValueKey(q.id),
          source: q.stem,
          hint: '',
          tokens: q.tokens,
          onSubmitText: (s) => _submitText(q, s),
          onSubmitSequence: (c) => _submitSequence(q, c),
        ),
        if (_verdict != null) ...[
          Text(
            _verdict == JudgeVerdict.correct ? '答对了！' : '再想想：${q.explanation}',
            key: const Key('tfp-feedback'),
          ),
          FeedbackButton(questionId: q.id),
          LxButton.primary(
            key: const Key('tfp-next'),
            label: '下一题',
            onPressed: _next,
          ),
        ],
      ],
    );
  }
}
