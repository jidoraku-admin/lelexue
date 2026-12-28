// 第三章 物态变化 · 概念关「升华和凝华」页面（PH-305）：4 道循环排序 + 1 道选择题。
// 排序用 S-21 SortOrderView；该题全部在位即记答对，不论第几次提交。
import 'package:material_ui/material_ui.dart';

import 'physics_settlement.dart';

import 'package:shared/game_kit/engines.dart';
import 'package:shared/widgets/sort_order_view.dart';
import 'package:shared/widgets/widgets.dart';
import 'package:shared/feedback/feedback.dart' show FeedbackTargetKind;

import 'feedback_entry.dart';

import 'ch03_sublimation_questions.dart';
import 'mastery/mastery_settlement.dart';

class Ch03SublimationPage extends StatefulWidget {
  const Ch03SublimationPage({super.key, required this.level});

  final SublimationLevel level;

  @override
  State<Ch03SublimationPage> createState() => _Ch03SublimationPageState();
}

class _Ch03SublimationPageState extends State<Ch03SublimationPage> {
  SublimationLevel get _level => widget.level;
  int get _total => _level.total;

  final List<bool> _results = [];
  int _index = 0;
  SortEngine? _engine;
  bool _sortDone = false;
  bool _sortReported = false;
  int? _chosen;

  bool get _finished => _index >= _total;
  bool get _isSort => _index < _level.sorts.length;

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
    final q = _level.sorts[_index];
    _engine = SortEngine()
      ..start(
        q.toConfig(
          onAnswer: (a) {
            // 每题只记第一次提交（PH-IN-173）：重复提交不再多算一题，结算才不会出现「4/6」。
            if (_sortReported) return;
            _sortReported = true;
            _results.add(a.correct);
          },
        ),
      );
    _sortDone = false;
    _sortReported = false;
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
      _results.add(_level.choice.judge(i));
    });
  }

  @override
  Widget build(BuildContext context) {
    return LessonScaffold(
      subject: 'physics',
      title: _level.title,
      phase: 1,
      onClose: () => Navigator.of(context).maybePop(),
      report: physicsReportButton(
        targetId: 'ch03_sublimation',
        kind: FeedbackTargetKind.game,
        unit: 'u3',
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: _finished ? _summary() : _question(context),
      ),
    );
  }

  Widget _question(BuildContext context) {
    final head = Text(
      _level.text('progress', {'n': _index + 1, 'total': _total}),
      style: Theme.of(context).textTheme.labelLarge,
    );
    if (_isSort) {
      final q = _level.sorts[_index];
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          head,
          const SizedBox(height: 8),
          Text(q.prompt, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(_level.sortNote),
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
            LxButton.primary(
              key: const Key('ch3s5-next'),
              onPressed: _next,
              label: _level.text('next'),
            ),
        ],
      );
    }
    final q = _level.choice;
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
            child: LxButton.secondary(
              key: Key('ch3s5-option-$i'),
              onPressed: chosen != null ? null : () => _choose(i),
              label: q.options[i],
            ),
          ),
        if (chosen != null)
          Text(q.judge(chosen) ? q.correctFeedback : q.wrongFeedback),
        if (chosen != null)
          LxButton.primary(
            key: const Key('ch3s5-next'),
            onPressed: _next,
            label: _level.text('finish'),
          ),
      ],
    );
  }

  Widget _summary() {
    return PhysicsSettlement(
      key: const Key('ch3s5-settlement'),
      results: _results,
      summaryLine: settlementText(
        kind: MasteryKind.application,
        results: _results,
      ),
      learned: [
        SettlementLearnedItem(
          title: _level.title,
          explanation: _level.choice.correctFeedback,
        ),
      ],
      onNext: () => Navigator.of(context).maybePop(),
      onBackToLesson: () => Navigator.of(context).maybePop(),
    );
  }
}
