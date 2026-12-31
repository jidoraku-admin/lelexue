import '../feedback_entry.dart';

import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../data/analytics_recorder.dart';
import '../data/progress_store.dart';
import '../domain/analytics.dart';
import '../domain/progress.dart';
import '../domain/unit.dart';

/// 验收补救页（features §3「补救流程」）：逐题完成验收失分知识点的补救练习。
/// 补救题不计入验收记录，只用于解除验收锁定。全部作答后解除锁定，
/// 返回 true 给验收页；之后仍需间隔 2 小时才能再次验收。
class RemediationPage extends StatefulWidget {
  const RemediationPage({
    super.key,
    required this.unit,
    required this.progress,
    required this.store,
  });

  final Unit unit;
  final Progress progress;
  final ProgressStore store;

  @override
  State<RemediationPage> createState() => _RemediationPageState();
}

class _RemediationPageState extends State<RemediationPage> {
  late final List<Question> _questions;
  int _index = 0;
  final Map<String, int> _answers = {};
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    final index = widget.unit.questionIndex;
    _questions = [
      for (final id in widget.progress.acceptanceRemediation)
        if (index[id] != null) index[id]!,
    ];
  }

  Future<void> _complete() async {
    widget.progress.finishAcceptanceRemediation();
    await widget.store.save(widget.progress);
    unawaited(
      AnalyticsRecorder.instance.track(
        AnalyticsEventType.remediationComplete,
        unitCode: widget.unit.code,
        props: {'source': 'acceptance', 'questions': _questions.length},
      ),
    );
    if (!mounted) return;
    setState(() => _finished = true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.unit.code} 补一补练习'),
        leading: LxIconButton(
          tooltip: '返回',
          icon: Icons.arrow_back,
          onPressed: () => Navigator.of(context).pop(_finished),
        ),
        actions: [
          englishReportButton(
            gameId: 'remediation',
            questionId: _index < _questions.length
                ? _questions[_index].id
                : null,
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: _body(context),
        ),
      ),
    );
  }

  Widget _body(BuildContext context) {
    if (_finished && _questions.isNotEmpty) return _doneView(context);
    if (_finished) {
      return _message(
        context,
        '补一补完成！两次验收之间需要间隔 2 小时，稍后再来挑战验收。',
        const ValueKey<String>('remediation-done'),
        () => Navigator.of(context).pop(true),
        '返回验收',
      );
    }
    if (_questions.isEmpty) {
      return _message(
        context,
        '没有需要补一补的题目。',
        const ValueKey<String>('remediation-empty'),
        _complete,
        '确认完成',
      );
    }
    final q = _questions[_index];
    final picked = _answers[q.id];
    final isLast = _index == _questions.length - 1;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LessonProgressBar(
            subject: 'english',
            ratio: (_index + 1) / _questions.length,
          ),
          const SizedBox(height: 8),
          Text(
            '第 ${_index + 1} / ${_questions.length} 题',
            textAlign: TextAlign.right,
          ),
          const SizedBox(height: 16),
          Text(q.prompt, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),
          for (var i = 0; i < q.options.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: ChoiceTile(
                key: ValueKey<String>('remediation-option-$i'),
                subject: 'english',
                label: q.options[i],
                state: picked == i ? ChoiceState.selected : ChoiceState.normal,
                onTap: () => setState(() => _answers[q.id] = i),
              ),
            ),
          const SizedBox(height: 16),
          LxButton.primary(
            key: const ValueKey<String>('remediation-next'),
            label: isLast ? '完成补一补' : '下一题',
            onPressed: picked == null
                ? null
                : () {
                    if (isLast) {
                      _complete();
                    } else {
                      setState(() => _index++);
                    }
                  },
          ),
        ],
      ),
    );
  }

  String _pointName(String? id) {
    for (final p in widget.unit.knowledgePoints) {
      if (p.id == id) return p.name;
    }
    return id ?? '其他';
  }

  /// 补一补结算：不给星，只说补好了几个知识点；没补好的写出来，可以再练。
  Widget _doneView(BuildContext context) {
    final theme = Theme.of(context);
    final order = <String>[];
    final ok = <String, bool>{};
    for (final q in _questions) {
      final kp = q.knowledgePointId ?? q.id;
      if (!order.contains(kp)) order.add(kp);
      ok[kp] = (ok[kp] ?? true) && _answers[q.id] == q.answer;
    }
    final fixed = [
      for (final k in order)
        if (ok[k] == true) k,
    ];
    final notYet = [
      for (final k in order)
        if (ok[k] != true) k,
    ];
    final headline = notYet.isEmpty
        ? '补好了 ${fixed.length} 个知识点！'
        : '补好了 ${fixed.length} 个知识点，还有 ${notYet.length} 个要再练练';
    return SingleChildScrollView(
      key: const ValueKey<String>('remediation-done'),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Mascot(
              notYet.isEmpty ? MascotPose.happy : MascotPose.cheer,
              size: 96,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            headline,
            key: const ValueKey<String>('remediation-headline'),
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineSmall,
          ),
          const SizedBox(height: 12),
          for (final k in fixed)
            Text(
              '✓ ${_pointName(k)}',
              key: ValueKey<String>('remediation-fixed-$k'),
            ),
          for (final k in notYet)
            Text(
              '· ${_pointName(k)}（再练练）',
              key: ValueKey<String>('remediation-notyet-$k'),
            ),
          const SizedBox(height: 16),
          Text('这一局学到了什么', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          for (final q in _questions)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              // 题目和答案分两行：第一行题目，第二行「答案：…」，讲解接在后面。
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(q.prompt),
                  Text(
                    q.explanation.isEmpty
                        ? '答案：${q.options[q.answer]}'
                        : '答案：${q.options[q.answer]}（${q.explanation}）',
                  ),
                ],
              ),
            ),
          const SizedBox(height: 16),
          LxButton.primary(
            key: const ValueKey<String>('remediation-back'),
            label: '返回验收',
            onPressed: () => Navigator.of(context).pop(true),
          ),
          const SizedBox(height: 8),
          LxButton.secondary(
            key: const ValueKey<String>('remediation-again'),
            label: '再练一次',
            onPressed: () => setState(() {
              _finished = false;
              _index = 0;
              _answers.clear();
            }),
          ),
        ],
      ),
    );
  }

  Widget _message(
    BuildContext context,
    String text,
    Key key,
    VoidCallback onPressed,
    String label,
  ) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(text, key: key, textAlign: TextAlign.center),
            const SizedBox(height: 24),
            LxButton.primary(label: label, onPressed: onPressed),
          ],
        ),
      ),
    );
  }
}
