import '../feedback_entry.dart';

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../domain/choose_question.dart';
import '../domain/diagnostic.dart';
import '../domain/diagnostic_report.dart';
import 'diagnostic_report_page.dart';

/// 入门诊断页（WBS 4.2，EN-T-212）：前哨战，由易到难，可随时停下，不显示分数。
///
/// 题目取自选择题库，按出题顺序每 [perBand] 题划为一档（低到高）。
/// 结束后显示家长报告第一页（18.2）。
class DiagnosticPage extends StatefulWidget {
  const DiagnosticPage({
    super.key,
    required this.questions,
    this.nextTopic = '第一单元',
    this.perBand = 2,
    this.maxQuestions = 8,
    this.clock,
  });

  final List<ChooseQuestion> questions;
  final String nextTopic;
  final int perBand;
  final int maxQuestions;
  final DateTime Function()? clock;

  @override
  State<DiagnosticPage> createState() => _DiagnosticPageState();
}

class _DiagnosticPageState extends State<DiagnosticPage> {
  late final List<ChooseQuestion> _pool = widget.questions
      .take(widget.maxQuestions)
      .toList();
  late final Map<String, ChooseQuestion> _byId = {
    for (final q in _pool) q.id: q,
  };
  late final DiagnosticSession _session = DiagnosticSession(
    buildDiagnosticLadder([
      for (var i = 0; i < _pool.length; i++)
        DiagnosticQuestion(id: _pool[i].id, band: i ~/ widget.perBand),
    ], perBand: widget.perBand),
  );
  late DateTime _shownAt = _now();
  int _totalSeconds = 0;

  DateTime _now() => (widget.clock ?? DateTime.now)();

  void _answer(int index) {
    final q = _byId[_session.current!.id]!;
    final seconds = _now().difference(_shownAt).inSeconds;
    _totalSeconds += seconds;
    _session.answer(correct: index == q.answerIndex, seconds: seconds);
    _afterStep();
  }

  void _stop() {
    _session.stop();
    _afterStep();
  }

  void _afterStep() {
    if (_session.finished) {
      _showReport();
    } else {
      setState(() => _shownAt = _now());
    }
  }

  void _showReport() {
    final result = _session.result();
    final page = buildDiagnosticReportPage(
      result,
      bandNames: {for (var b = 0; b < 8; b++) b: '第 ${b + 1} 阶'},
      nextTopic: widget.nextTopic,
      studySeconds: _totalSeconds,
    );
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => DiagnosticReportPageView(page: page),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cur = _session.current;
    if (cur == null) return const Scaffold(body: SizedBox.shrink());
    final q = _byId[cur.id]!;
    return Scaffold(
      appBar: AppBar(
        title: const Text('前哨战'),
        actions: [englishReportButton(gameId: 'diagnostic')],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('不打分，只看看你从哪里开始。'),
            const SizedBox(height: 12),
            Text(
              q.stem,
              key: const Key('diagnostic-stem'),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            for (var i = 0; i < q.options.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: LxButton.secondary(
                  key: Key('diagnostic-option-$i'),
                  label: q.options[i],
                  onPressed: () => _answer(i),
                ),
              ),
            const Spacer(),
            LxButton.secondary(
              key: const Key('diagnostic-stop'),
              label: '先到这里',
              onPressed: _stop,
            ),
          ],
        ),
      ),
    );
  }
}
