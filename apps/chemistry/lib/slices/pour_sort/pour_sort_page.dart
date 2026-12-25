import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../../content/pour_sort_model.dart';
import '../../scoring/chemistry_scoring.dart';
import '../chem_settlement.dart';
import '../report_entry.dart';

/// C-IN-82 倒水分类：先点一个物品，再点要倒入的瓶。
/// 不限时、不会输；倒错时该瓶变浑并说明原因，物品留在原处，不扣分；
/// 一瓶倒满开一朵花。每个物品首次倒对或首次倒错各计一次作答。
class PourSortPage extends StatefulWidget {
  const PourSortPage({super.key, required this.scoring, required this.level});

  final ChemistryScoring scoring;
  final PourLevel level;

  @override
  State<PourSortPage> createState() => _PourSortPageState();
}

class _PourSortPageState extends State<PourSortPage> {
  final Map<String, List<PourItem>> _in = {};
  final Set<String> _scored = {};
  final Set<String> _firstTry = {};
  String? _selected;
  String? _cloudy;
  String? _note;
  String? _reason;

  Iterable<PourItem> get _left =>
      widget.level.items.where((i) => !_in.values.any((l) => l.contains(i)));

  bool get _done => _left.isEmpty;

  void _pour(PourBottle b) {
    final sel = _selected;
    if (sel == null) return;
    final item = widget.level.items.firstWhere((i) => i.id == sel);
    final r = judgePour(widget.level, item, b.id);
    setState(() {
      if (_scored.add(item.id)) {
        if (r.ok) _firstTry.add(item.id);
        widget.scoring.recordAnswer(
          knowledgePointId: widget.level.knowledgePointId,
          level: widget.level.level,
          correct: r.ok,
          answeredAt: DateTime.now().toUtc(),
          questionId: item.id,
          newContext: widget.level.level == 3,
        );
      }
      _selected = null;
      if (r.ok) {
        (_in[b.id] ??= []).add(item);
        _cloudy = null;
        _note = null;
        _reason = '✓ ${r.note}';
      } else {
        _cloudy = b.id;
        _note = r.note;
        _reason = null;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final lv = widget.level;
    if (_done) {
      return LessonScaffold(
        subject: 'chemistry',
        title: lv.title,
        report: ChemReportButton(targetId: lv.title),
        phase: 1,
        onClose: () => Navigator.of(context).maybePop(),
        body: ChemSettlement(
          firstTryCorrect: _firstTry.length,
          total: lv.items.length,
          learned: [
            SettlementLearnedItem(title: '这一关分类', explanation: lv.explain),
            for (final i in lv.items)
              SettlementLearnedItem(title: i.label, explanation: i.why),
          ],
        ),
      );
    }
    return LessonScaffold(
      subject: 'chemistry',
      title: lv.title,
      report: ChemReportButton(targetId: lv.title),
      phase: 1,
      onClose: () => Navigator.of(context).maybePop(),
      // 说明与瓶子固定在上方，物品在下面滚动：答错后的讲解和瓶子始终完整可见。
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              '先点一个物品，再点它该倒进的瓶。',
              style: TextStyle(color: LxColors.text),
            ),
            if (_note != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  _note!,
                  key: const Key('ps-note'),
                  style: const TextStyle(color: LxColors.text),
                ),
              ),
            if (_reason != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  _reason!,
                  key: const Key('ps-reason'),
                  style: const TextStyle(color: LxColors.text),
                ),
              ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final b in lv.bottles) Expanded(child: _bottle(b)),
              ],
            ),
            const SizedBox(height: 12),
            if (_selected == null && _in.isEmpty && _scored.isEmpty)
              const Padding(
                padding: EdgeInsets.only(bottom: 8),
                child: Text(
                  '👆 先点一个物品试试',
                  key: Key('ps-finger'),
                  style: TextStyle(color: LxColors.brandAccent),
                ),
              ),
            Expanded(
              child: SingleChildScrollView(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [for (final i in _left) _item(i)],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _item(PourItem i) {
    return Material(
      color: _selected == i.id ? LxColors.brandAccent : LxColors.background,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        key: Key('ps-item-${i.id}'),
        borderRadius: BorderRadius.circular(8),
        onTap: () => setState(() => _selected = i.id),
        child: Container(
          constraints: const BoxConstraints(minWidth: 72, minHeight: 48),
          alignment: Alignment.center,
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            border: Border.all(color: LxColors.textSecondary),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            i.label,
            style: const TextStyle(
              color: LxColors.text,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }

  Widget _bottle(PourBottle b) {
    final got = _in[b.id] ?? const <PourItem>[];
    final total = widget.level.countIn(b.id);
    final full = got.length == total;
    final cloudy = _cloudy == b.id;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: InkWell(
        key: Key('ps-bottle-${b.id}'),
        onTap: () => _pour(b),
        child: Column(
          children: [
            // 瓶口：窄一点，看起来像瓶子。
            Container(
              width: 36,
              height: 12,
              decoration: BoxDecoration(
                color: cloudy ? const Color(0xFFCFD8DC) : LxColors.background,
                border: Border.all(color: LxColors.textSecondary),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(6),
                ),
              ),
            ),
            Container(
              constraints: const BoxConstraints(minHeight: 120),
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: cloudy ? const Color(0xFFCFD8DC) : LxColors.background,
                border: Border.all(color: LxColors.textSecondary),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(10),
                  topRight: Radius.circular(10),
                  bottomLeft: Radius.circular(24),
                  bottomRight: Radius.circular(24),
                ),
              ),
              child: Column(
                children: [
                  Text(
                    full ? '🌸 ${b.name}' : b.name,
                    style: const TextStyle(
                      color: LxColors.text,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    '${got.length}/$total',
                    key: Key('ps-count-${b.id}'),
                    style: const TextStyle(color: LxColors.text),
                  ),
                  if (cloudy) const Text('放错了', key: Key('ps-cloudy')),
                  for (final i in got)
                    Text(i.label, style: const TextStyle(color: LxColors.text)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
