import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../../content/pour_sort_model.dart';
import '../../scoring/chemistry_scoring.dart';
import '../back_to_learn.dart';
import '../chem_settlement.dart';
import '../report_entry.dart';

/// 「化学反应前后什么变、什么不变」的操作玩法（倒水分类里 mode=invariant 的关卡）：
/// 先亲手把两个反应各做一遍——点反应物分子把它拆成原子，再把原子拼成新分子；
/// 旁边的读数（原子种类、原子个数、元素种类、总质量、分子种类、物质种类、分子个数）
/// 跟着你的操作变化。两个反应都做完后，对着读数把每一项放进
/// 「一定不变／一定改变／可能改变」。放错时只提示去看哪一行读数，不直接报答案。
///
/// 反应里各生成物用到的原子互不重叠（数据里保证），所以「拼成」一次拼出所有能拼的分子。
/// 不限时、不扣分；每一项第一次就放对才算「第一次就对」。
class InvariantLevelPage extends StatefulWidget {
  const InvariantLevelPage({
    super.key,
    required this.scoring,
    required this.level,
    this.onBackToLearn,
  });

  final ChemistryScoring scoring;
  final PourLevel level;

  /// 连续答错 2 次后「回到学习」的入口（C-IN-284）；不是从课内进来时为空。
  final VoidCallback? onBackToLearn;

  @override
  State<InvariantLevelPage> createState() => _InvariantLevelPageState();
}

const _atomColor = {
  'H': Color(0xFF64B5F6),
  'O': Color(0xFFE57373),
  'Cl': Color(0xFF81C784),
};

/// 读数的行：键、行名。顺序即显示顺序。
const _rows = [
  ('atype', '原子种类'),
  ('anum', '原子个数'),
  ('etype', '元素种类'),
  ('tmass', '总质量'),
  ('mtype', '分子种类'),
  ('stype', '物质种类'),
  ('mnum', '分子个数'),
];

/// 一个反应的操作状态：还没拆的反应物分子、拆出来的自由原子、已拼好的生成物分子。
class _Sim {
  _Sim(InvReaction r)
    : unsplit = [for (final m in r.before) m.count],
      made = List.filled(r.after.length, 0);
  final List<int> unsplit;
  final Map<String, int> free = {};
  final List<int> made;
}

class _InvariantLevelPageState extends State<InvariantLevelPage> {
  late final List<_Sim> _sims = [
    for (final r in widget.level.reactions) _Sim(r),
  ];
  int _tab = 0;
  String? _msg;
  bool _warn = false;

  final Map<String, List<PourItem>> _in = {};
  final Set<String> _scored = {};
  final Set<String> _firstTry = {};
  String? _selected;
  String? _hintRow;
  String? _note;
  final _wrongRun = WrongRun();
  String? _reason;

  List<InvReaction> get _rx => widget.level.reactions;

  bool _isDone(int i) {
    final s = _sims[i];
    final r = _rx[i];
    return s.unsplit.every((n) => n == 0) &&
        s.free.values.every((n) => n == 0) &&
        [for (var j = 0; j < r.after.length; j++) s.made[j] == r.after[j].count]
            .every((b) => b);
  }

  bool get _allDone => List.generate(_rx.length, _isDone).every((b) => b);

  Iterable<PourItem> get _left =>
      widget.level.items.where((i) => !_in.values.any((l) => l.contains(i)));

  void _say(String m, {bool warn = false}) {
    _msg = m;
    _warn = warn;
  }

  void _splitOne(int i) {
    final s = _sims[_tab];
    if (s.unsplit[i] == 0) return;
    setState(() {
      s.unsplit[i]--;
      for (final a in _rx[_tab].before[i].atoms.entries) {
        s.free[a.key] = (s.free[a.key] ?? 0) + a.value;
      }
      _say('${_rx[_tab].before[i].formula} 分子拆开了，变成原子，到原子堆里来了。');
    });
  }

  void _splitAll() {
    final s = _sims[_tab];
    if (s.unsplit.every((n) => n == 0)) return;
    setState(() {
      for (var i = 0; i < s.unsplit.length; i++) {
        for (final a in _rx[_tab].before[i].atoms.entries) {
          s.free[a.key] = (s.free[a.key] ?? 0) + a.value * s.unsplit[i];
        }
        s.unsplit[i] = 0;
      }
      _say('反应物分子都拆开了，原子在原子堆里。再点下面的按钮把原子拼成新分子。');
    });
  }

  void _make(int j) {
    final s = _sims[_tab];
    final m = _rx[_tab].after[j];
    var n = 1 << 20;
    for (final a in m.atoms.entries) {
      n = n < (s.free[a.key] ?? 0) ~/ a.value
          ? n
          : (s.free[a.key] ?? 0) ~/ a.value;
    }
    setState(() {
      if (n == 0) {
        _say('原子堆里的原子还不够拼 ${m.formula}，先把反应物分子拆开。', warn: true);
        return;
      }
      for (final a in m.atoms.entries) {
        s.free[a.key] = s.free[a.key]! - a.value * n;
      }
      s.made[j] += n;
      _say(
        '拼出了 $n 个 ${m.formula} 分子。'
        '${_isDone(_tab) ? '这个反应做完了，看右边的读数：反应前和反应后。' : ''}',
      );
    });
  }

  void _pick(String id) => setState(() {
    _selected = _selected == id ? null : id;
    _note = null;
    _hintRow = null;
  });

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
          newContext: widget.level.level == 3,
          correct: r.ok,
          answeredAt: DateTime.now().toUtc(),
          questionId: item.id,
        );
        widget.scoring.recordAppliedToo(
          knowledgePointId: widget.level.knowledgePointId,
          level: widget.level.level,
          correct: r.ok,
          answeredAt: DateTime.now().toUtc(),
          questionId: item.id,
        );
      }
      _selected = null;
      _wrongRun.record(r.ok);
      if (r.ok) {
        (_in[b.id] ??= []).add(item);
        _note = null;
        _hintRow = null;
        _reason = '✓ ${item.label}：${r.note}';
      } else {
        // 只指出去看哪一行读数，不说它属于哪一类。
        _note = '「${item.label}」不在「${b.name}」里。${item.hint}';
        _hintRow = item.row;
        _reason = null;
      }
    });
  }

  // ---- 读数 ----

  /// 一组分子（加自由原子）的读数，行键 → 文字。
  Map<String, String> _readout(
    List<(InvMolecule, int)> mols,
    Map<String, int> free,
  ) {
    final atoms = <String, int>{};
    for (final (m, n) in mols) {
      for (final a in m.atoms.entries) {
        atoms[a.key] = (atoms[a.key] ?? 0) + a.value * n;
      }
    }
    for (final e in free.entries) {
      if (e.value > 0) atoms[e.key] = (atoms[e.key] ?? 0) + e.value;
    }
    final el = widget.level.elements;
    final order = [
      for (final k in el.keys)
        if (atoms.containsKey(k)) k,
    ];
    String nm(String k) => el[k]?.name ?? k;
    var mass = 0.0;
    for (final e in atoms.entries) {
      mass += e.value * (el[e.key]?.mass ?? 0);
    }
    final present = [
      for (final (m, n) in mols)
        if (n > 0) (m, n),
    ];
    return {
      'atype': order.isEmpty ? '—' : order.map((k) => '${nm(k)}原子').join('、'),
      'anum': order.isEmpty
          ? '—'
          : order.map((k) => '${nm(k)} ${atoms[k]}').join('，'),
      'etype': order.isEmpty ? '—' : order.map((k) => '${nm(k)}元素').join('、'),
      'tmass': order.isEmpty ? '—' : _fmt(mass),
      'mtype': present.isEmpty
          ? '—'
          : present.map((p) => p.$1.formula).join('、'),
      'stype': present.isEmpty ? '—' : present.map((p) => p.$1.name).join('、'),
      'mnum': '${present.fold<int>(0, (a, p) => a + p.$2)} 个',
    };
  }

  String _fmt(double v) => v == v.roundToDouble() ? '${v.toInt()}' : '$v';

  Map<String, String> _before(int i) =>
      _readout([for (final m in _rx[i].before) (m, m.count)], const {});

  Map<String, String> _after(int i) =>
      _readout([for (final m in _rx[i].after) (m, m.count)], const {});

  Map<String, String> _now(int i) {
    final s = _sims[i];
    return _readout([
      for (var k = 0; k < _rx[i].before.length; k++)
        (_rx[i].before[k], s.unsplit[k]),
      for (var k = 0; k < _rx[i].after.length; k++)
        (_rx[i].after[k], s.made[k]),
    ], s.free);
  }

  @override
  Widget build(BuildContext context) {
    final lv = widget.level;
    if (_allDone && _left.isEmpty) {
      return LessonScaffold(
        subject: 'chemistry',
        title: lv.title,
        report: ChemReportButton(targetId: lv.title, questionId: lv.id),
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
      report: ChemReportButton(targetId: lv.title, questionId: lv.id),
      phase: 1,
      onClose: () => Navigator.of(context).maybePop(),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _allDone
                  ? '两个反应都做完了。对着读数，把每一项放进下面的三个瓶。'
                  : '先亲手做反应：点分子把它拆成原子，再拼成新分子，看读数怎么变。',
              key: const Key('inv-title'),
              style: const TextStyle(color: LxColors.text),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                for (var i = 0; i < _rx.length; i++)
                  ChoiceChip(
                    key: Key('inv-tab-$i'),
                    label: Text(
                      '反应${i + 1}：${_rx[i].title}${_isDone(i) ? ' ✓' : ''}',
                    ),
                    selected: _tab == i,
                    onSelected: (i == 0 || _isDone(i - 1))
                        ? (_) => setState(() {
                            _tab = i;
                            _msg = null;
                          })
                        : null,
                  ),
              ],
            ),
            const SizedBox(height: 10),
            _simArea(),
            if (_msg != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  _msg!,
                  key: const Key('inv-msg'),
                  style: TextStyle(
                    color: _warn ? LxColors.brandAccent : LxColors.text,
                  ),
                ),
              ),
            const SizedBox(height: 12),
            _allDone ? _bothTable() : _oneTable(),
            if (_allDone) ..._sortArea(),
          ],
        ),
      ),
    );
  }

  // ---- 操作区 ----

  Widget _atom(String sym, {double size = 20}) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: _atomColor[sym] ?? const Color(0xFF90A4AE),
      shape: BoxShape.circle,
    ),
    child: Text(
      sym,
      style: TextStyle(fontSize: size * 0.5, color: Colors.white),
    ),
  );

  Widget _molecule(InvMolecule m, {Key? key, VoidCallback? onTap}) {
    final dots = <Widget>[
      for (final a in m.atoms.entries)
        for (var k = 0; k < a.value; k++) _atom(a.key),
    ];
    return InkWell(
      key: key,
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        decoration: BoxDecoration(
          border: Border.all(color: const Color(0xFFB0BEC5)),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ...dots,
            const SizedBox(width: 4),
            Text(
              m.formula,
              style: const TextStyle(fontSize: 12, color: LxColors.text),
            ),
          ],
        ),
      ),
    );
  }

  Widget _simArea() {
    final r = _rx[_tab];
    final s = _sims[_tab];
    Widget group(String label, List<Widget> kids, {Key? key}) => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 64,
          child: Text(
            label,
            style: const TextStyle(color: LxColors.text, fontSize: 13),
          ),
        ),
        Expanded(
          child: Wrap(
            key: key,
            spacing: 6,
            runSpacing: 6,
            children: kids.isEmpty
                ? [const Text('—', style: TextStyle(color: LxColors.text))]
                : kids,
          ),
        ),
      ],
    );
    final canSplit = s.unsplit.any((n) => n > 0);
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFF3F8FB),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          group('反应物', [
            for (var i = 0; i < r.before.length; i++)
              for (var k = 0; k < s.unsplit[i]; k++)
                _molecule(
                  r.before[i],
                  key: Key('inv-mol-$_tab-$i-$k'),
                  onTap: () => _splitOne(i),
                ),
          ]),
          const SizedBox(height: 8),
          group('原子堆', [
            for (final e in s.free.entries)
              for (var k = 0; k < e.value; k++) _atom(e.key),
          ], key: const Key('inv-free')),
          const SizedBox(height: 8),
          group('新分子', [
            for (var j = 0; j < r.after.length; j++)
              for (var k = 0; k < s.made[j]; k++) _molecule(r.after[j]),
          ]),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              OutlinedButton(
                key: const Key('inv-split-all'),
                onPressed: canSplit ? _splitAll : null,
                child: const Text('一次全拆开'),
              ),
              for (var j = 0; j < r.after.length; j++)
                FilledButton(
                  key: Key('inv-make-$j'),
                  onPressed: s.made[j] >= r.after[j].count
                      ? null
                      : () => _make(j),
                  child: Text('拼成 ${r.after[j].formula}'),
                ),
            ],
          ),
        ],
      ),
    );
  }

  // ---- 读数表 ----

  Widget _cell(String t, {bool bold = false, Color? color, Key? key}) =>
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 5),
        child: Text(
          t,
          key: key,
          style: TextStyle(
            fontSize: 12,
            fontWeight: bold ? FontWeight.bold : FontWeight.normal,
            color: color ?? LxColors.text,
          ),
        ),
      );

  Widget _table(List<String> heads, Map<String, List<String>> cells) {
    return Table(
      columnWidths: {
        0: const FixedColumnWidth(64),
        for (var c = 1; c <= heads.length; c++) c: const FlexColumnWidth(),
      },
      border: TableBorder.all(color: const Color(0xFFCFD8DC)),
      children: [
        TableRow(
          decoration: const BoxDecoration(color: Color(0xFFECEFF1)),
          children: [
            _cell('读数', bold: true),
            for (final h in heads) _cell(h, bold: true),
          ],
        ),
        for (final (k, name) in _rows)
          TableRow(
            decoration: BoxDecoration(
              color: _hintRow == k ? const Color(0xFFFFF3C4) : null,
            ),
            children: [
              _cell(name, bold: true, key: Key('inv-row-$k')),
              for (var c = 0; c < heads.length; c++)
                _cell(cells[k]![c], key: Key('inv-val-$k-$c')),
            ],
          ),
      ],
    );
  }

  /// 做反应时：反应前（固定）和现在（跟着操作变）。
  Widget _oneTable() {
    final b = _before(_tab);
    final n = _now(_tab);
    return _table(
      ['反应前', _isDone(_tab) ? '反应后' : '现在'],
      {
        for (final (k, _) in _rows) k: [b[k]!, n[k]!],
      },
    );
  }

  /// 两个反应都做完：两个反应的前后并排，方便比。
  Widget _bothTable() {
    final cols = <Map<String, String>>[];
    final heads = <String>[];
    for (var i = 0; i < _rx.length; i++) {
      cols.add(_before(i));
      cols.add(_after(i));
      heads.add('反应${i + 1}前');
      heads.add('反应${i + 1}后');
    }
    return _table(heads, {
      for (final (k, _) in _rows) k: [for (final c in cols) c[k]!],
    });
  }

  // ---- 分类区 ----

  List<Widget> _sortArea() {
    final lv = widget.level;
    return [
      const SizedBox(height: 14),
      const Text('先点一项，再点它该放进的瓶。', style: TextStyle(color: LxColors.text)),
      if (_note != null)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(
            _note!,
            key: const Key('inv-note'),
            style: const TextStyle(color: LxColors.text),
          ),
        ),
      BackToLearnPrompt(run: _wrongRun, onTap: widget.onBackToLearn),
      if (_reason != null)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(
            _reason!,
            key: const Key('inv-reason'),
            style: const TextStyle(color: Color(0xFF2E7D32)),
          ),
        ),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final i in _left)
            ChoiceChip(
              key: Key('inv-card-${i.id}'),
              label: Text(i.label),
              selected: _selected == i.id,
              onSelected: (_) => _pick(i.id),
            ),
        ],
      ),
      const SizedBox(height: 10),
      for (final b in lv.bottles)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: OutlinedButton(
            key: Key('inv-bucket-${b.id}'),
            onPressed: _selected == null ? null : () => _pour(b),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                '${b.name}${(_in[b.id] ?? const []).isEmpty ? '' : '：${_in[b.id]!.map((i) => i.label).join('、')}'}',
              ),
            ),
          ),
        ),
    ];
  }
}
