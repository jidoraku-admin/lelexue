// 第三章 物态变化 · 概念关「温度」页面：学生选择选项，用 ChoiceQuestion.judge 判题。
import 'core/catalog.dart';
import 'package:material_ui/material_ui.dart';


import 'data/choice_level.dart';

class Ch03TemperaturePage extends StatefulWidget {
  const Ch03TemperaturePage({
    super.key,
    required this.questions,
    required this.correctFeedback,
    required this.wrongFeedback,
  });

  final List<ChoiceQuestion> questions;

  /// 答对 / 答错的反馈文案，来自关卡数据 feedback 字段。
  final String correctFeedback;
  final String wrongFeedback;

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
    return Scaffold(
      appBar: AppBar(title: Text('${PhysicsCatalog.current.unit(3).title} · ${PhysicsCatalog.current.unit(3).lessons[0].title}（概念关）')),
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
              key: Key('ch3s1-option-$i'),
              onPressed: _answered ? null : () => _choose(i),
              child: Text(q.options[i]),
            ),
          ),
        const SizedBox(height: 4),
        if (chosen != null)
          Text(
            correct ? widget.correctFeedback : widget.wrongFeedback,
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
