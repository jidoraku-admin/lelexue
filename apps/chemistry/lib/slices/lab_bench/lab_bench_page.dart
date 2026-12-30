import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../../content/lab_bench_model.dart';
import '../../scoring/chemistry_scoring.dart';
import '../chem_settlement.dart';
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
  final Set<int> _missedSteps = {};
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
        _missedSteps.add(_m.current);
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
        newContext: q.level == 3,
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
        report: ChemReportButton(targetId: q.title, questionId: q.id),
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
    if (_m.finished) {
      // C-IN-81 ②：实验台做完进统一结算页，不再停在台面上。
      return LessonScaffold(
        subject: 'chemistry',
        title: q.title,
        report: ChemReportButton(targetId: q.title, questionId: q.id),
        onClose: () => Navigator.of(context).maybePop(),
        body: ChemSettlement(
          firstTryCorrect: _m.total - _missedSteps.length,
          total: _m.total,
          learned: [
            SettlementLearnedItem(title: q.title, explanation: q.explain),
          ],
        ),
      );
    }
    final step = _m.current + 1;
    return LessonScaffold(
      subject: 'chemistry',
      title: q.title,
      report: ChemReportButton(targetId: q.title, questionId: q.id),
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
                  Container(
                    key: const Key('lab-art'),
                    height: 130,
                    alignment: Alignment.center,
                    child: CustomPaint(
                      size: const Size(220, 130),
                      painter: LabBenchArtPainter(List.of(_log)),
                    ),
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
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(
            color: selected ? LxColors.text : LxColors.textSecondary,
            width: selected ? 3 : 1,
          ),
        ),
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

/// 实验台示意图：按台面已做对步骤的文字画出试管、酒精灯，每做对一步图上多一点变化。
/// 静态无动画（0043）；不示危险画面。
class LabBenchArtPainter extends CustomPainter {
  LabBenchArtPainter(this.states);
  final List<String> states;

  bool _has(List<String> keys) =>
      states.any((t) => keys.any((k) => t.contains(k)));

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = LxColors.outline
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final base = size.height - 10;
    canvas.drawLine(Offset(0, base), Offset(size.width, base), line);
    // 试管（左）：做过任何一步后装上液体，出现固体/气泡关键词再加对应图形。
    final tx = size.width * 0.3;
    final tube = RRect.fromRectAndCorners(
      Rect.fromLTWH(tx - 20, 14, 40, base - 20),
      bottomLeft: const Radius.circular(20),
      bottomRight: const Radius.circular(20),
    );
    if (states.isNotEmpty) {
      canvas.save();
      canvas.clipRRect(tube);
      canvas.drawRect(
        Rect.fromLTWH(tx - 20, base * 0.5, 40, base),
        Paint()..color = const Color(0xFFBFE3F2),
      );
      canvas.restore();
    }
    if (_has(['固体', '粉', '块', '放入', '加入'])) {
      canvas.drawCircle(
        Offset(tx, base - 18),
        7,
        Paint()..color = LxColors.textSecondary,
      );
    }
    if (_has(['气泡', '气体', '收集'])) {
      for (final o in [
        Offset(tx - 7, base * 0.4),
        Offset(tx + 6, base * 0.3),
      ]) {
        canvas.drawCircle(o, 4, Paint()..color = const Color(0xFFFFFFFF));
        canvas.drawCircle(o, 4, line..strokeWidth = 1.5);
      }
    }
    canvas.drawRRect(tube, line..strokeWidth = 2);
    // 酒精灯（右）：点燃/加热后出现火焰。
    final lx = size.width * 0.7;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(lx - 22, base - 34, 44, 34),
        const Radius.circular(8),
      ),
      Paint()..color = const Color(0xFFD9E4EC),
    );
    canvas.drawRect(Rect.fromLTWH(lx - 4, base - 48, 8, 14), line);
    if (_has(['点燃', '加热', '火焰'])) {
      final flame = Path()
        ..moveTo(lx, base - 74)
        ..quadraticBezierTo(lx + 12, base - 58, lx, base - 48)
        ..quadraticBezierTo(lx - 12, base - 58, lx, base - 74);
      canvas.drawPath(flame, Paint()..color = const Color(0xFFF2994A));
    }
  }

  @override
  bool shouldRepaint(LabBenchArtPainter old) =>
      old.states.length != states.length;
}
