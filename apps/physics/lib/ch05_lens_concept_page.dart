// 第五章 透镜及其应用 · 概念关「透镜」页面：学生选择选项，用 ChoiceQuestion.judge 判题。
import 'package:material_ui/material_ui.dart';

import 'physics_settlement.dart';

import 'package:shared/widgets/widgets.dart';
import 'package:shared/feedback/feedback.dart' show FeedbackTargetKind;

import 'feedback_entry.dart';

import 'data/choice_level.dart';

class Ch05LensConceptPage extends StatefulWidget {
  const Ch05LensConceptPage({super.key, required this.level});

  /// 标题、题目与对错反馈都来自数据文件（assets/data/ch05-lens-concept.json）。
  final ChoiceLevel level;

  @override
  State<Ch05LensConceptPage> createState() => _Ch05LensConceptPageState();
}

class _Ch05LensConceptPageState extends State<Ch05LensConceptPage> {
  final List<bool> _results = [];
  int _index = 0;
  int? _chosen;

  bool get _finished => _index >= widget.level.questions.length;
  bool get _answered => _chosen != null;

  void _choose(int i) {
    if (_answered) return;
    setState(() {
      _chosen = i;
      _results.add(widget.level.questions[_index].judge(i));
    });
  }

  void _next() {
    setState(() {
      _index++;
      _chosen = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return LessonScaffold(
      subject: 'physics',
      title: widget.level.title,
      phase: 1,
      onClose: () => Navigator.of(context).maybePop(),
      report: physicsReportButton(
        targetId: 'ch05_lens_concept',
        kind: FeedbackTargetKind.game,
        unit: 'u5',
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: _finished ? _buildSummary() : _buildQuestion(context),
      ),
    );
  }

  Widget _buildQuestion(BuildContext context) {
    final q = widget.level.questions[_index];
    final chosen = _chosen;
    final correct = chosen != null && q.judge(chosen);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          widget.level.text('progress', {
            'n': _index + 1,
            'total': widget.level.questions.length,
          }),
          style: Theme.of(context).textTheme.labelLarge,
        ),
        const SizedBox(height: 8),
        Text(q.prompt, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 16),
        for (var i = 0; i < q.options.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: ChoiceTile(
              key: Key('ch5s1-option-$i'),
              subject: 'physics',
              label: q.options[i],
              state: i == chosen ? ChoiceState.selected : ChoiceState.normal,
              onTap: _answered ? null : () => _choose(i),
            ),
          ),
        const SizedBox(height: 4),
        if (chosen != null)
          Text(
            correct ? widget.level.correctFeedback : widget.level.wrongFeedback,
            style: TextStyle(
              color: correct ? LxColors.correct : LxColors.error,
            ),
          ),
        const Spacer(),
        if (_answered)
          LxButton.primary(onPressed: _next, label: widget.level.text('next')),
      ],
    );
  }

  Widget _buildSummary() {
    final correct = _results.where((r) => r).length;
    return PhysicsSettlement(
      results: _results,
      summaryLine: widget.level.text('summary', {
        'correct': correct,
        'total': _results.length,
      }),
      learned: [
        SettlementLearnedItem(
          title: widget.level.title,
          explanation: widget.level.correctFeedback,
        ),
      ],
      onNext: () => Navigator.of(context).maybePop(),
      onBackToLesson: () => Navigator.of(context).maybePop(),
    );
  }
}
