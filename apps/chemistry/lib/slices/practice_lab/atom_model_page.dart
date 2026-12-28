import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../../content/practice_lab_model.dart';
import '../../scoring/chemistry_scoring.dart';
import '../chem_settlement.dart';
import '../report_entry.dart';

/// 原子模型检验：把实验现象卡拖到（或先点现象、再点模型）三种模型上，看这个模型说不说得通，
/// 说不通会写明为什么；每种模型都检验过后，选出对所有现象都说得通的模型。
class AtomModelPage extends StatefulWidget {
  const AtomModelPage({super.key, required this.scoring, required this.spec});

  final ChemistryScoring scoring;
  final AtomModelSpec spec;

  @override
  State<AtomModelPage> createState() => _AtomModelPageState();
}

class _AtomModelPageState extends State<AtomModelPage> {
  String? _picked; // 当前选中的现象 id（点选方式）
  final Map<String, Map<String, bool>> _tried = {}; // 模型 → 现象 → 是否说得通
  bool _recorded = false;
  bool _done = false;
  String? _finalMsg;
  int _wrongFinal = 0;

  void _apply(String phenomenonId, AtomModelDef m) {
    final p = widget.spec.phenomena.firstWhere((e) => e.id == phenomenonId);
    setState(() {
      (_tried[m.id] ??= {})[p.id] = p.explains[m.id] ?? false;
      _picked = null;
    });
  }

  bool get _allTested => widget.spec.models.every(
    (m) => (_tried[m.id] ?? {}).length == widget.spec.phenomena.length,
  );

  void _pick(AtomModelDef m) {
    final s = widget.spec;
    final ok = m.id == s.finalModel;
    if (!_recorded) {
      _recorded = true;
      widget.scoring.recordAnswer(
        knowledgePointId: s.knowledgePointId,
        level: s.level,
        newContext: false,
        correct: ok,
        answeredAt: DateTime.now().toUtc(),
        questionId: 'atom-model',
      );
    }
    setState(() {
      if (ok) {
        _done = true;
      } else {
        _wrongFinal++;
        _finalMsg = '${m.name}遇到了解释不了的现象，看看它下面的检验结果。';
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.spec;
    if (_done) {
      final first = _wrongFinal == 0;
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
            SettlementLearnedItem(title: '原子模型的发展', explanation: s.explain),
          ],
        ),
      );
    }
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
              '科学家先提出模型，再用实验现象检验。把下面的实验现象拖到模型上（也可以先点现象、再点模型），'
              '看模型能不能解释它。三种模型都检验完，选出对所有现象都说得通的那个。',
              key: Key('am-intro'),
              style: TextStyle(color: LxColors.text),
            ),
            const SizedBox(height: 12),
            const Text(
              '① 实验现象（拖走或点选）',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            for (final p in s.phenomena) _phenomenonCard(p),
            const SizedBox(height: 12),
            const Text(
              '② 三种原子模型',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            for (final m in s.models) _modelCard(m),
            if (_finalMsg != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  _finalMsg!,
                  key: const Key('am-final-msg'),
                  style: const TextStyle(color: Color(0xFFC62828)),
                ),
              ),
            const SizedBox(height: 8),
            Text(
              _allTested
                  ? '三种模型都检验完了：哪种模型对所有现象都说得通？点它下面的「就是它」。'
                  : '每种模型都要用 ${s.phenomena.length} 个现象检验。',
              key: Key(_allTested ? 'am-final' : 'am-hint'),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              '这里用拖放代替捏橡皮泥，现象是对课本实验的概括，不是原始数据。',
              style: TextStyle(fontSize: 12, color: LxColors.text),
            ),
          ],
        ),
      ),
    );
  }

  Widget _phenomenonCard(AtomPhenomenon p) {
    final selected = _picked == p.id;
    Widget card({bool dragging = false}) => Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 6),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: selected ? const Color(0xFFFFE9B8) : const Color(0xFFE8ECF8),
        border: Border.all(
          color: selected ? LxColors.brandAccent : LxColors.tileEdge,
          width: selected ? 2 : 1,
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            p.name,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: LxColors.text,
            ),
          ),
          Text(
            p.desc,
            style: const TextStyle(fontSize: 13, color: LxColors.text),
          ),
        ],
      ),
    );
    return LongPressDraggable<String>(
      key: Key('am-drag-${p.id}'),
      data: p.id,
      delay: const Duration(milliseconds: 80),
      feedback: Material(
        color: Colors.transparent,
        child: SizedBox(
          width: 280,
          child: Opacity(opacity: 0.9, child: card()),
        ),
      ),
      childWhenDragging: Opacity(opacity: 0.4, child: card()),
      child: GestureDetector(
        key: Key('am-test-${p.id}'),
        behavior: HitTestBehavior.opaque,
        onTap: () => setState(() => _picked = selected ? null : p.id),
        child: card(),
      ),
    );
  }

  Widget _modelCard(AtomModelDef m) {
    final s = widget.spec;
    final results = _tried[m.id] ?? {};
    return DragTarget<String>(
      onAcceptWithDetails: (d) => _apply(d.data, m),
      builder: (context, cand, _) => GestureDetector(
        key: Key('am-model-${m.id}'),
        behavior: HitTestBehavior.opaque,
        onTap: _picked == null ? null : () => _apply(_picked!, m),
        child: Container(
          margin: const EdgeInsets.only(top: 8),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: cand.isNotEmpty ? const Color(0xFFFFF3D6) : Colors.white,
            border: Border.all(
              color: cand.isNotEmpty || _picked != null
                  ? LxColors.brandAccent
                  : LxColors.tileEdge,
              width: cand.isNotEmpty ? 3 : 1.5,
            ),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 72,
                    height: 72,
                    child: CustomPaint(painter: _AtomPainter(m.id)),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          m.name,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: LxColors.text,
                          ),
                        ),
                        Text(
                          m.desc,
                          style: const TextStyle(
                            fontSize: 13,
                            color: LxColors.text,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              for (final p in s.phenomena)
                if (results.containsKey(p.id))
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      '${results[p.id]! ? '✓ 说得通' : '✗ 说不通'}（${p.name.split('：').first}）：${p.why[m.id]}',
                      key: Key('am-result-${m.id}-${p.id}'),
                      style: TextStyle(
                        fontSize: 13,
                        color: results[p.id]!
                            ? const Color(0xFF2E7D32)
                            : const Color(0xFFC62828),
                      ),
                    ),
                  ),
              if (_allTested)
                Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton(
                    key: Key('am-final-${m.id}'),
                    onPressed: () => _pick(m),
                    child: const Text('就是它'),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 三种原子模型的示意图：实心球、枣糕（电子嵌在正电球里）、核式（小核加外围电子）。
class _AtomPainter extends CustomPainter {
  _AtomPainter(this.id);
  final String id;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2 - 3;
    final fill = Paint()..style = PaintingStyle.fill;
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = const Color(0xFF90A4AE);
    switch (id) {
      case 'dalton':
        canvas.drawCircle(c, r, fill..color = const Color(0xFF78909C));
      case 'thomson':
        canvas.drawCircle(c, r, fill..color = const Color(0xFFFFCDD2));
        fill.color = const Color(0xFF1A237E);
        for (var i = 0; i < 7; i++) {
          final a = i * 2 * math.pi / 7;
          final d = i.isEven ? r * 0.55 : r * 0.25;
          canvas.drawCircle(c + Offset(math.cos(a), math.sin(a)) * d, 3, fill);
        }
      default:
        canvas.drawCircle(c, r, line);
        canvas.drawCircle(c, r * 0.5, line);
        canvas.drawCircle(c, 5, fill..color = const Color(0xFFC62828));
        fill.color = const Color(0xFF1A237E);
        canvas.drawCircle(c + Offset(r, 0), 3.5, fill);
        canvas.drawCircle(c + Offset(-r * 0.5, r * 0.43), 3.5, fill);
        canvas.drawCircle(c + Offset(-r * 0.3, -r * 0.8), 3.5, fill);
    }
  }

  @override
  bool shouldRepaint(_AtomPainter old) => old.id != id;
}
