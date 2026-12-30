import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../../content/water_filter_model.dart';
import '../../scoring/chemistry_scoring.dart';
import '../chem_settlement.dart';
import '../report_entry.dart';

/// 自制净水器试验：点材料把它放进净水器（上到下就是水流过的顺序），点「倒入浑水」看出水
/// 有多清、流得多快；不合适就改层数或顺序再试。不限时、不扣分；第一次倒水就成功算一次就对。
class WaterFilterPage extends StatefulWidget {
  const WaterFilterPage({super.key, required this.scoring, required this.spec});

  final ChemistryScoring scoring;
  final WaterFilterSpec spec;

  @override
  State<WaterFilterPage> createState() => _WaterFilterPageState();
}

class _WaterFilterPageState extends State<WaterFilterPage> {
  final List<WaterLayer> _stack = [];
  WaterRun? _run;
  int _tries = 0;
  bool _recorded = false;
  bool _done = false;

  void _add(WaterLayer l) {
    if (_stack.length >= widget.spec.maxLayers || _stack.contains(l)) return;
    setState(() {
      _stack.add(l);
      _run = null;
    });
  }

  void _remove(int i) => setState(() {
    _stack.removeAt(i);
    _run = null;
  });

  void _move(int i, int d) {
    final j = i + d;
    if (j < 0 || j >= _stack.length) return;
    setState(() {
      final t = _stack.removeAt(i);
      _stack.insert(j, t);
      _run = null;
    });
  }

  void _pour() {
    final r = runWaterFilter(widget.spec, _stack);
    _tries++;
    if (!_recorded) {
      _recorded = true;
      widget.scoring.recordAnswer(
        knowledgePointId: widget.spec.knowledgePointId,
        level: widget.spec.level,
        newContext: false,
        correct: r.passed,
        answeredAt: DateTime.now().toUtc(),
        questionId: 'water-filter',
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
            SettlementLearnedItem(title: '自制净水器', explanation: s.explain),
          ],
        ),
      );
    }
    final r = _run;
    final clear = r == null ? 0.0 : r.clarity / 100;
    final water = Color.lerp(
      const Color(0xFF8D6E4A),
      const Color(0xFFBFE3F5),
      clear,
    )!;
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
            Text(
              '一杯浑浊、发黄、有异味的水，设计一个净水器让它变清：点下面的材料放进净水器，'
              '上面的先接触水。最多 ${s.maxLayers} 层，层数和顺序自己定，不合适就改了再试。'
              '（课本这个活动只给任务，这里是一种可行做法的示意，不是课本步骤。）',
              key: const Key('wf-intro'),
              style: const TextStyle(color: LxColors.text),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final l in s.layers)
                  Tooltip(
                    message: l.desc,
                    child: ActionChip(
                      key: Key('wf-add-${l.id}'),
                      label: Text(l.name),
                      onPressed: _stack.contains(l) ? null : () => _add(l),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            for (final l in s.layers)
              Text(
                '${l.name}：${l.desc}',
                style: const TextStyle(fontSize: 12, color: LxColors.text),
              ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text('净水器（上 → 下）', style: TextStyle(fontSize: 12)),
                      if (_stack.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 18),
                          child: Text(
                            '还是空的，先点材料。',
                            key: Key('wf-empty'),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      for (var i = 0; i < _stack.length; i++)
                        _layerRow(
                          i,
                          r?.notes.length == _stack.length ? r!.notes[i] : null,
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  children: [
                    const Text('出水', style: TextStyle(fontSize: 12)),
                    Container(
                      key: const Key('wf-beaker'),
                      width: 70,
                      height: 90,
                      decoration: BoxDecoration(
                        color: r == null ? const Color(0xFF8D6E4A) : water,
                        border: Border.all(color: LxColors.tileEdge, width: 2),
                        borderRadius: const BorderRadius.vertical(
                          bottom: Radius.circular(12),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (r != null) ...[
              Text(
                '清澈度 ${r.clarity} / 100（达到 ${s.passClarity} 才算清）　流速 ${r.speed} / 100（至少 ${s.passSpeed}）',
                key: const Key('wf-result'),
                style: const TextStyle(color: LxColors.text),
              ),
              const SizedBox(height: 6),
              Text(
                r.advice,
                key: const Key('wf-advice'),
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
                  key: const Key('wf-pour'),
                  onPressed: _stack.isEmpty ? null : _pour,
                  child: const Text('倒入浑水'),
                ),
                const Spacer(),
                if (r != null && r.passed)
                  FilledButton(
                    key: const Key('wf-next'),
                    onPressed: () => setState(() => _done = true),
                    child: const Text(UxLabels.viewResult),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              '净化后的水仍含可溶物，不是纯水，不能直接饮用；仅作教材活动示意。',
              style: TextStyle(color: LxColors.text, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  Widget _layerRow(int i, LayerNote? note) {
    final l = _stack[i];
    return Container(
      key: Key('wf-layer-$i'),
      margin: const EdgeInsets.only(top: 4),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFF3E9D2),
        border: Border.all(
          color: note != null && note.bad
              ? const Color(0xFFE57373)
              : LxColors.tileEdge,
        ),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${i + 1}. ${l.name}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              IconButton(
                key: Key('wf-up-$i'),
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.arrow_upward, size: 18),
                onPressed: i == 0 ? null : () => _move(i, -1),
              ),
              IconButton(
                key: Key('wf-down-$i'),
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.arrow_downward, size: 18),
                onPressed: i == _stack.length - 1 ? null : () => _move(i, 1),
              ),
              IconButton(
                key: Key('wf-del-$i'),
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.close, size: 18),
                onPressed: () => _remove(i),
              ),
            ],
          ),
          if (note != null)
            Text(
              note.text,
              style: TextStyle(
                fontSize: 12,
                color: note.bad ? const Color(0xFFC62828) : LxColors.text,
              ),
            ),
        ],
      ),
    );
  }
}
