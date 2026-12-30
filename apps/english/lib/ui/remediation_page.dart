import '../feedback_entry.dart';

import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../data/analytics_recorder.dart';
import '../data/progress_store.dart';
import '../domain/analytics.dart';
import '../domain/progress.dart';
import '../domain/unit.dart';
import 'english_settlement.dart';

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
        title: Text('${widget.unit.code} 补救练习'),
        leading: LxIconButton(
          tooltip: '返回',
          icon: Icons.arrow_back,
          onPressed: () => Navigator.of(context).pop(_finished),
        ),
        actions: [englishReportButton(
            gameId: 'remediation',
            questionId: _index < _questions.length ? _questions[_index].id : null,
          )],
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
    if (_finished && _questions.isNotEmpty) {
      // EN-T-400：补救完成接统一结算页（乐乐、星级随首次作答正确率、下一步）。
      final firstTry = [
        for (final q in _questions)
          if (_answers[q.id] == q.answer) q,
      ].length;
      return EnglishSettlement(
        key: const ValueKey<String>('remediation-done'),
        firstTryCorrect: firstTry,
        total: _questions.length,
        replayLabel: '返回验收',
        learned: [
          for (final q in _questions)
            SettlementLearnedItem(
              title: q.options[q.answer],
              explanation: q.explanation.isEmpty ? q.prompt : q.explanation,
            ),
        ],
        onReplay: () => Navigator.of(context).pop(true),
        onBack: () => Navigator.of(context).pop(true),
      );
    }
    if (_finished) {
      return _message(
        context,
        '补救完成！两次验收之间需要间隔 2 小时，稍后再来挑战验收。',
        const ValueKey<String>('remediation-done'),
        () => Navigator.of(context).pop(true),
        '返回验收',
      );
    }
    if (_questions.isEmpty) {
      return _message(
        context,
        '没有需要补救的题目。',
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
            label: isLast ? '完成补救' : '下一题',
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
