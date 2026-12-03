// 第五章 透镜及其应用 · 概念关「透镜」页面：学生选择选项，用 LensConceptQuestion.judge 判题。
import 'package:material_ui/material_ui.dart';

import 'ch05_lens_concept_questions.dart';

class Ch05LensConceptPage extends StatefulWidget {
  const Ch05LensConceptPage({
    super.key,
    this.questions = ch05LensConceptQuestions,
  });

  final List<LensConceptQuestion> questions;

  @override
  State<Ch05LensConceptPage> createState() => _Ch05LensConceptPageState();
}

class _Ch05LensConceptPageState extends State<Ch05LensConceptPage> {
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
      ? '回答正确。灯灯：「凸透镜让光线汇聚，凹透镜让光线散开。」'
      : '灯灯：「你觉得是哪里不一样？想想光线经过透镜后，是变得更集中还是更分散。」';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('第五章 透镜 · 透镜的会聚与发散（概念关）')),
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
              key: Key('ch5s1-option-$i'),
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
