import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../../content/oxygen_maker_model.dart';
import '../../scoring/chemistry_scoring.dart';
import '../chem_settlement.dart';
import '../report_entry.dart';

/// 简易供氧器试验：三处各选一种做法，点「试运行」看出气口的气泡、有没有漏气或堵住；
/// 不合适就回去改。不限时、不扣分；第一次试运行就成功算一次就对。
class OxygenMakerPage extends StatefulWidget {
  const OxygenMakerPage({super.key, required this.scoring, required this.spec});

  final ChemistryScoring scoring;
  final OxygenSpec spec;

  @override
  State<OxygenMakerPage> createState() => _OxygenMakerPageState();
}

class _OxygenMakerPageState extends State<OxygenMakerPage> {
  final Map<String, String> _choice = {};
  OxygenRun? _run;
  int _tries = 0;
  bool _recorded = false;
  bool _done = false;

  bool get _ready => widget.spec.slots.every((s) => _choice.containsKey(s.id));

  void _pick(String slot, String opt) => setState(() {
    _choice[slot] = opt;
    _run = null;
  });

  void _go() {
    final r = runOxygenMaker(widget.spec, _choice);
    _tries++;
    if (!_recorded) {
      _recorded = true;
      widget.scoring.recordAnswer(
        knowledgePointId: widget.spec.knowledgePointId,
        level: widget.spec.level,
        newContext: false,
        correct: r.passed,
        answeredAt: DateTime.now().toUtc(),
        questionId: 'oxygen-maker',
      );
    }
    setState(() => _run = r);
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.spec;
    if (_done) {
      final first = _tries == 1;
      return LessonScaffold(
        subject: 'chemistry',
        title: s.title,
        report: ChemReportButton(targetId: s.title),
        phase: 1,
        onClose: () => Navigator.of(context).maybePop(),
        body: ChemSettlement(
          firstTryCorrect: first ? 1 : 3,
          total: first ? 1 : 5,
          learned: [
            SettlementLearnedItem(title: '简易供氧器', explanation: s.explain),
          ],
        ),
      );
    }
    final r = _run;
    return LessonScaffold(
      subject: 'chemistry',
      title: s.title,
      report: ChemReportButton(targetId: s.title),
      phase: 1,
      onClose: () => Navigator.of(context).maybePop(),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              '设计一个能持续供氧的简易供氧器：三处各选一种做法，点「试运行」看出气口的气泡，'
              '漏气或没气就回去改。（课本这个活动只给任务，这里是一种可行做法的示意，不是课本步骤。）',
              key: Key('ox-intro'),
              style: TextStyle(color: LxColors.text),
            ),
            for (final slot in s.slots) ...[
              const SizedBox(height: 12),
              Text(
                slot.title,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final o in slot.options)
                    ChoiceChip(
                      key: Key('ox-${slot.id}-${o.id}'),
                      label: Text(o.label),
                      selected: _choice[slot.id] == o.id,
                      onSelected: (_) => _pick(slot.id, o.id),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 14),
            if (r != null) ...[
              Row(
                children: [
                  const Text('出气口：'),
                  for (var i = 0; i < 3; i++)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: Icon(
                        Icons.bubble_chart,
                        key: Key('ox-bubble-$i'),
                        color: i < r.bubbles
                            ? const Color(0xFF42A5F5)
                            : const Color(0xFFCFD8DC),
                      ),
                    ),
                ],
              ),
              for (final (slot, o) in r.lines)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    '${o.ok ? '✓' : '✗'} ${slot.title}：${o.note}',
                    key: Key('ox-line-${slot.id}'),
                    style: TextStyle(
                      color: o.ok ? LxColors.text : const Color(0xFFC62828),
                    ),
                  ),
                ),
              const SizedBox(height: 6),
              Text(
                r.passed ? '试运行成功！气泡稳定，没有漏气。' : '还有不合适的地方，回去改一改再试。',
                key: const Key('ox-verdict'),
                style: TextStyle(
                  color: r.passed
                      ? const Color(0xFF2E7D32)
                      : LxColors.brandAccent,
                ),
              ),
              const SizedBox(height: 8),
            ],
            Row(
              children: [
                FilledButton(
                  key: const Key('ox-run'),
                  onPressed: _ready ? _go : null,
                  child: const Text('试运行'),
                ),
                const Spacer(),
                if (r != null && r.passed)
                  FilledButton(
                    key: const Key('ox-next'),
                    onPressed: () => setState(() => _done = true),
                    child: const Text('看本局结算'),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              '仅作教材活动示意，不在家自制；不涉及药品获取与用量。',
              style: TextStyle(color: LxColors.text, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}
