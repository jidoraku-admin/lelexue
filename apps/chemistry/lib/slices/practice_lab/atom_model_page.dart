import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../../content/practice_lab_model.dart';
import '../../scoring/chemistry_scoring.dart';
import '../chem_settlement.dart';
import '../report_entry.dart';

/// 原子模型检验：选一种模型，再用一个实验现象去检验它说不说得通；说不通就换模型。
/// 每个现象都检验过、并选出都说得通的模型，才算完成。
class AtomModelPage extends StatefulWidget {
  const AtomModelPage({super.key, required this.scoring, required this.spec});

  final ChemistryScoring scoring;
  final AtomModelSpec spec;

  @override
  State<AtomModelPage> createState() => _AtomModelPageState();
}

class _AtomModelPageState extends State<AtomModelPage> {
  String? _model;
  final Map<String, Set<String>> _tried = {};
  final Set<String> _failed = {};
  String? _msg;
  bool _recorded = false;
  bool _bad = false;
  bool _done = false;
  String? _finalMsg;
  int _wrongFinal = 0;

  void _test(AtomPhenomenon p) {
    final m = _model;
    if (m == null) return;
    final ok = p.explains[m] ?? false;
    setState(() {
      _tried.putIfAbsent(m, () => {}).add(p.id);
      if (!ok) _failed.add(m);
      _msg = '${ok ? '说得通' : '说不通'}：${p.why[m]}';
      _bad = !ok;
    });
  }

  bool get _allTested {
    final s = widget.spec;
    return s.models.every(
      (m) => (_tried[m.id] ?? {}).length == s.phenomena.length,
    );
  }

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
        _finalMsg = '${m.name}遇到了解释不了的现象，再看看检验结果。';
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
              '科学家先提出模型，再用实验现象检验。先选一种模型，再点下面的实验现象，'
              '看这个模型能不能解释它；把每种模型都检验一遍，最后选出都说得通的那个。',
              key: Key('am-intro'),
              style: TextStyle(color: LxColors.text),
            ),
            const SizedBox(height: 12),
            const Text(
              '① 选一种模型',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            for (final m in s.models)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: ChoiceChip(
                  key: Key('am-model-${m.id}'),
                  label: Text('${m.name}：${m.desc}'),
                  selected: _model == m.id,
                  onSelected: (_) => setState(() {
                    _model = m.id;
                    _msg = null;
                  }),
                ),
              ),
            const SizedBox(height: 12),
            const Text(
              '② 用实验现象检验',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            for (final p in s.phenomena)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: OutlinedButton(
                  key: Key('am-test-${p.id}'),
                  onPressed: _model == null ? null : () => _test(p),
                  child: Text('${p.name}。${p.desc}'),
                ),
              ),
            if (_model == null)
              const Padding(
                padding: EdgeInsets.only(top: 6),
                child: Text('先选一种模型。', key: Key('am-hint')),
              ),
            if (_msg != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  _msg!,
                  key: const Key('am-result'),
                  style: TextStyle(
                    color: _bad
                        ? const Color(0xFFC62828)
                        : const Color(0xFF2E7D32),
                  ),
                ),
              ),
            const SizedBox(height: 12),
            if (_allTested) ...[
              const Text(
                '③ 哪种模型对所有现象都说得通？',
                key: Key('am-final'),
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              Wrap(
                spacing: 8,
                children: [
                  for (final m in s.models)
                    ActionChip(
                      key: Key('am-final-${m.id}'),
                      label: Text(m.name),
                      onPressed: () => _pick(m),
                    ),
                ],
              ),
              if (_finalMsg != null)
                Text(
                  _finalMsg!,
                  key: const Key('am-final-msg'),
                  style: const TextStyle(color: Color(0xFFC62828)),
                ),
            ] else
              Text(
                '还有模型没检验完（每种模型都要用 ${s.phenomena.length} 个现象检验）。',
                style: const TextStyle(fontSize: 12, color: LxColors.text),
              ),
            const SizedBox(height: 8),
            const Text(
              '这里用点选代替捏橡皮泥，现象是对课本实验的概括，不是原始数据。',
              style: TextStyle(fontSize: 12, color: LxColors.text),
            ),
          ],
        ),
      ),
    );
  }
}
