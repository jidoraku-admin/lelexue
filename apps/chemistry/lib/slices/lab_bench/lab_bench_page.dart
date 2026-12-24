import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../../content/lab_bench_model.dart';
import '../../scoring/chemistry_scoring.dart';
import '../report_entry.dart';

/// C-R2 实验台：先在仪器架取一件仪器，再选一个操作，台面出现对应状态。
/// 做错台面不前进，只给「应该怎样」的提示；可撤销重做。不计时，做错不扣分。
/// 全部步骤完成时计一次掌握度（中途没做错为正确）。
/// 专用理由：共通暂无实验台模板，本页为化学适配层，可上移（见 PR 描述）。
class LabBenchPage extends StatefulWidget {
  const LabBenchPage({
    super.key,
    required this.scoring,
    required this.question,
  });

  final ChemistryScoring scoring;
  final LabBenchQuestion question;

  @override
  State<LabBenchPage> createState() => _LabBenchPageState();
}

class _LabBenchPageState extends State<LabBenchPage> {
  late final LabBenchMachine _m = LabBenchMachine(widget.question);
  late bool _ready = widget.question.safety.isEmpty;
  final List<String> _log = [];
  String? _apparatus;
  String? _action;
  String? _hint;
  bool _slipped = false;
  bool _scored = false;

  void _run() {
    final a = _apparatus, act = _action;
    if (a == null || act == null) return;
    final o = _m.tryStep(a, act);
    setState(() {
      if (o.ok) {
        _log.add(o.state);
        _hint = null;
      } else {
        _slipped = true;
        _hint = o.hint;
      }
      _apparatus = null;
      _action = null;
    });
    if (_m.finished && !_scored) {
      _scored = true;
      final q = widget.question;
      widget.scoring.recordAnswer(
        knowledgePointId: q.knowledgePointId,
        level: q.level,
        correct: !_slipped,
        answeredAt: DateTime.now().toUtc(),
        questionId: q.id,
      );
    }
  }

  void _undo() => setState(() {
    _m.undo();
    if (_log.isNotEmpty) _log.removeLast();
    _hint = null;
  });

  @override
  Widget build(BuildContext context) {
    final q = widget.question;
    if (!_ready) {
      return LessonScaffold(
        subject: 'chemistry',
        title: q.title,
        report: ChemReportButton(targetId: q.title),
        phase: 1,
        onClose: () => Navigator.of(context).maybePop(),
        body: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '安全提示：${q.safety}',
                style: const TextStyle(color: LxColors.text),
              ),
              const SizedBox(height: 16),
              LxButton.primary(
                onPressed: () => setState(() => _ready = true),
                label: '我读完了',
              ),
            ],
          ),
        ),
      );
    }
    final step = _m.finished ? _m.total : _m.current + 1;
    return LessonScaffold(
      subject: 'chemistry',
      title: q.title,
      report: ChemReportButton(targetId: q.title),
      phase: 1,
      onClose: () => Navigator.of(context).maybePop(),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '第 $step / ${_m.total} 步：先取一件仪器，再选一个操作。',
              style: const TextStyle(color: LxColors.text),
            ),
            const SizedBox(height: 12),
            const Text('仪器架', style: TextStyle(color: LxColors.textSecondary)),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final a in q.apparatusList)
                  _chip('lab-app-$a', a, _apparatus == a, () {
                    setState(() => _apparatus = a);
                  }),
              ],
            ),
            const SizedBox(height: 12),
            const Text('操作', style: TextStyle(color: LxColors.textSecondary)),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final a in q.actions)
                  _chip('lab-act-$a', a, _action == a, () {
                    setState(() => _action = a);
                  }),
              ],
            ),
            const SizedBox(height: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                LxButton.primary(
                  key: const Key('lab-run'),
                  onPressed:
                      _m.finished || _apparatus == null || _action == null
                      ? null
                      : _run,
                  label: '做这一步',
                ),
                const SizedBox(height: 8),
                LxButton.secondary(
                  key: const Key('lab-undo'),
                  onPressed: _m.canUndo ? _undo : null,
                  label: '撤销上一步',
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              key: const Key('lab-stage'),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                border: Border.all(color: LxColors.textSecondary),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '实验台面',
                    style: TextStyle(color: LxColors.textSecondary),
                  ),
                  if (_log.isEmpty)
                    const Text(
                      '台面还是空的。',
                      style: TextStyle(color: LxColors.text),
                    ),
                  for (var i = 0; i < _log.length; i++)
                    Text(
                      '${i + 1}. ${_log[i]}',
                      key: Key('lab-log-$i'),
                      style: const TextStyle(color: LxColors.text),
                    ),
                ],
              ),
            ),
            if (_hint != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  '再试试：$_hint',
                  key: const Key('lab-hint'),
                  style: const TextStyle(color: LxColors.text),
                ),
              ),
            if (_m.finished) ...[
              const SizedBox(height: 12),
              FeedbackSheet.correct(message: '这一组做完了。${q.explain}'),
              const SizedBox(height: 8),
              const RestHintBar(message: '这一组完成了，休息一下再继续吧，进度已保存。'),
            ],
            const SizedBox(height: 12),
            const Text(
              '仅作教材实验示意，不在家操作',
              style: TextStyle(color: LxColors.text),
            ),
          ],
        ),
      ),
    );
  }

  Widget _chip(String key, String label, bool selected, VoidCallback onTap) =>
      Material(
        color: selected ? LxColors.brandAccent : LxColors.background,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          key: Key(key),
          borderRadius: BorderRadius.circular(8),
          onTap: _m.finished ? null : onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Text(label, style: const TextStyle(color: LxColors.text)),
            ),
          ),
        ),
      );
}
