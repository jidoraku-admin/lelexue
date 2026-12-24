// 第三章 物态变化 · 概念关「温度」页面：学生选择选项，用 ChoiceQuestion.judge 判题。
import 'package:material_ui/material_ui.dart';

import 'physics_settlement.dart';

import 'package:shared/widgets/widgets.dart';
import 'package:shared/feedback/feedback.dart' show FeedbackTargetKind;

import 'feedback_entry.dart';

import 'data/choice_level.dart';

class Ch03TemperaturePage extends StatefulWidget {
  const Ch03TemperaturePage({super.key, required this.level});

  /// 标题、题目、反馈与页面固定文案全部来自关卡数据（PH-IN-24）。
  final ChoiceLevel level;

  List<ChoiceQuestion> get questions => level.questions;

  @override
  State<Ch03TemperaturePage> createState() => _Ch03TemperaturePageState();
}

class _Ch03TemperaturePageState extends State<Ch03TemperaturePage> {
  final List<bool> _results = [];
  int _index = 0;
  int? _chosen;

  bool get _finished => _index >= widget.questions.length;
  bool get _answered => _chosen != null;

  void _choose(int i) {
    if (_answered) return;
    setState(() {
      _chosen = i;
      _results.add(widget.questions[_index].judge(i));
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
        targetId: 'ch03_temperature',
        kind: FeedbackTargetKind.game,
        unit: 'u3',
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: _finished ? _buildSummary() : _buildQuestion(context),
      ),
    );
  }

  Widget _buildQuestion(BuildContext context) {
    final q = widget.questions[_index];
    final chosen = _chosen;
    final correct = chosen != null && q.judge(chosen);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          widget.level.text('progress', {
            'n': _index + 1,
            'total': widget.questions.length,
          }),
          style: Theme.of(context).textTheme.labelLarge,
        ),
        const SizedBox(height: 8),
        Text(q.prompt, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 16),
        for (var i = 0; i < q.options.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: LxButton.secondary(
              key: Key('ch3s1-option-$i'),
              onPressed: _answered ? null : () => _choose(i),
              label: q.options[i],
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
