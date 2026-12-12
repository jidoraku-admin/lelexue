// 第三章 物态变化 · 概念关「升华和凝华」页面（PH-305）：4 道循环排序 + 1 道选择题。
// 排序用 S-21 SortOrderView；该题全部在位即记答对，不论第几次提交。
import 'package:material_ui/material_ui.dart';
import 'package:shared/game_kit/engines.dart';
import 'package:shared/widgets/sort_order_view.dart';

import 'ch03_sublimation_questions.dart';
import 'mastery/mastery_settlement.dart';

class Ch03SublimationPage extends StatefulWidget {
  const Ch03SublimationPage({super.key});

  @override
  State<Ch03SublimationPage> createState() => _Ch03SublimationPageState();
}

class _Ch03SublimationPageState extends State<Ch03SublimationPage> {
  static final int _total = ch03SublimationSortQuestions.length + 1;

  final List<bool> _results = [];
  int _index = 0;
  SortEngine? _engine;
  bool _sortDone = false;
  int? _chosen;

  bool get _finished => _index >= _total;
  bool get _isSort => _index < ch03SublimationSortQuestions.length;

  @override
  void initState() {
    super.initState();
    _startSort();
  }

  void _startSort() {
    if (!_isSort) {
      _engine = null;
      return;
    }
    final q = ch03SublimationSortQuestions[_index];
    _engine = SortEngine()
      ..start(
        q.toConfig(
          onAnswer: (a) {
            if (a.correct) _results.add(true);
          },
        ),
      );
    _sortDone = false;
  }

  void _next() {
    setState(() {
      _index++;
      _chosen = null;
      _startSort();
    });
  }

  void _choose(int i) {
    if (_chosen != null) return;
    setState(() {
      _chosen = i;
      _results.add(ch03SublimationChoice.judge(i));
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('第三章 物态变化 · 升华和凝华（概念关）')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: _finished ? _summary() : _question(context),
      ),
    );
  }

  Widget _question(BuildContext context) {
    final head = Text(
      '第 ${_index + 1} / $_total 题',
      style: Theme.of(context).textTheme.labelLarge,
    );
    if (_isSort) {
      final q = ch03SublimationSortQuestions[_index];
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          head,
          const SizedBox(height: 8),
          Text(q.prompt, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          const Text('排成环：最后一项之后回到第一项，从哪里开始都可以。'),
          const SizedBox(height: 12),
          SortOrderView(
            key: ValueKey(q.id),
            engine: _engine!,
            onSubmitted: (r) {
              if (r.completed) setState(() => _sortDone = true);
            },
          ),
          const SizedBox(height: 12),
          if (_sortDone)
            FilledButton(
              key: const Key('ch3s5-next'),
              onPressed: _next,
              child: const Text('下一题'),
            ),
        ],
      );
    }
    final q = ch03SublimationChoice;
    final chosen = _chosen;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        head,
        const SizedBox(height: 8),
        Text(q.prompt, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 12),
        for (var i = 0; i < q.options.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: FilledButton.tonal(
              key: Key('ch3s5-option-$i'),
              onPressed: chosen != null ? null : () => _choose(i),
              child: Text(q.options[i]),
            ),
          ),
        if (chosen != null)
          Text(
            q.judge(chosen)
                ? '回答正确。凝华时气体放热变成固体。'
                : '灯灯：「想想看，物质由气态变成固态，是吸热还是放热？」',
          ),
        if (chosen != null)
          FilledButton(
            key: const Key('ch3s5-next'),
            onPressed: _next,
            child: const Text('完成'),
          ),
      ],
    );
  }

  Widget _summary() {
    final correct = _results.where((r) => r).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('本关结束：答对 $correct / $_total'),
        const SizedBox(height: 8),
        Text(
          settlementText(kind: MasteryKind.application, results: _results),
          key: const Key('ch3s5-settlement'),
        ),
      ],
    );
  }
}
