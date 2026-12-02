// 第六章 质量与密度 · 概念关页面：学生选择选项，用 MassDensityQuestion.judge 判题。
import 'package:material_ui/material_ui.dart';

import 'ch06_mass_density_questions.dart';

class Ch06MassDensityPage extends StatefulWidget {
  const Ch06MassDensityPage({
    super.key,
    this.questions = ch06MassDensityQuestions,
  });

  final List<MassDensityQuestion> questions;

  @override
  State<Ch06MassDensityPage> createState() => _Ch06MassDensityPageState();
}

class _Ch06MassDensityPageState extends State<Ch06MassDensityPage> {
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

  static String feedbackFor({required bool correct}) => correct
      ? '回答正确。灯灯：「质量看有多少物质，密度看同种物质的质量与体积之比。」'
      : '灯灯：「先看清单位，再想想质量与体积之间的关系。」';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('第六章 质量与密度（概念关）')),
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
          '第 ${_index + 1} / ${widget.questions.length} 题',
          style: Theme.of(context).textTheme.labelLarge,
        ),
        const SizedBox(height: 8),
        Text(q.prompt, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 16),
        for (var i = 0; i < q.options.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: FilledButton.tonal(
              key: Key('ch6md-option-$i'),
              onPressed: _answered ? null : () => _choose(i),
              child: Text(q.options[i]),
            ),
          ),
        const SizedBox(height: 4),
        if (chosen != null)
          Text(
            feedbackFor(correct: correct),
            style: TextStyle(
              color: correct ? Colors.green[800] : Colors.red[800],
            ),
          ),
        const Spacer(),
        if (_answered) FilledButton(onPressed: _next, child: const Text('下一题')),
      ],
    );
  }

  Widget _buildSummary() {
    final correct = _results.where((r) => r).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [Text('本关结束：答对 $correct / ${_results.length}')],
    );
  }
}
