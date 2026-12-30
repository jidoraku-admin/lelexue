import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../../content/pour_sort_model.dart';
import '../../scoring/chemistry_scoring.dart';
import '../chem_settlement.dart';
import '../report_entry.dart';

/// 配平的操作玩法（倒水分类里 mode=balance 的关卡）：
/// 点每种物质前面的 ＋／－ 调系数，下面按原子种类数左右各有几个，上面的天平跟着倾斜；
/// 每种原子左右一样多、系数是最简整数时，天平放平，才能点「下一个」。
/// 不限时、不扣分；用了「提示」的那一题不算第一次就对。
class BalanceLevelPage extends StatefulWidget {
  const BalanceLevelPage({
    super.key,
    required this.scoring,
    required this.level,
  });

  final ChemistryScoring scoring;
  final PourLevel level;

  @override
  State<BalanceLevelPage> createState() => _BalanceLevelPageState();
}

/// 把各物质的系数乘进原子个数，得到某一边每种原子的总数。
Map<String, int> balanceCount(
  List<PourSpecies> side,
  List<int> coef,
  int from,
) {
  final out = <String, int>{};
  for (var i = 0; i < side.length; i++) {
    for (final a in side[i].atoms.entries) {
      out[a.key] = (out[a.key] ?? 0) + a.value * coef[from + i];
    }
  }
  return out;
}

int _gcd(int a, int b) => b == 0 ? a : _gcd(b, a % b);

const _atomName = {
  'H': '氢',
  'O': '氧',
  'C': '碳',
  'Mg': '镁',
  'Fe': '铁',
  'Al': '铝',
  'P': '磷',
};
const _atomColor = {
  'H': Color(0xFF64B5F6),
  'O': Color(0xFFE57373),
  'C': Color(0xFF8D8D8D),
  'Mg': Color(0xFF81C784),
  'Fe': Color(0xFFFFB74D),
  'Al': Color(0xFFBA68C8),
  'P': Color(0xFFFFD54F),
};

class _BalanceLevelPageState extends State<BalanceLevelPage> {
  int _idx = 0;
  late final List<List<int>> _coef = [
    for (final i in widget.level.items) List.filled(i.eq!.all.length, 1),
  ];
  final Set<String> _hinted = {};
  final Set<String> _firstTry = {};
  bool _showHint = false;

  PourItem get _item => widget.level.items[_idx];

  void _bump(int s, int d) {
    setState(() {
      final c = _coef[_idx];
      c[s] = (c[s] + d).clamp(1, 9);
      _showHint = false;
    });
  }

  void _hint() => setState(() {
    _hinted.add(_item.id);
    _showHint = true;
  });

  void _next() {
    final it = _item;
    final ok = !_hinted.contains(it.id);
    if (ok) _firstTry.add(it.id);
    widget.scoring.recordAnswer(
      knowledgePointId: widget.level.knowledgePointId,
      level: widget.level.level,
      newContext: widget.level.level == 3,
      correct: ok,
      answeredAt: DateTime.now().toUtc(),
      questionId: it.id,
    );
    widget.scoring.recordAppliedToo(
      knowledgePointId: widget.level.knowledgePointId,
      level: widget.level.level,
      correct: ok,
      answeredAt: DateTime.now().toUtc(),
      questionId: it.id,
    );
    setState(() {
      _idx++;
      _showHint = false;
    });
  }

  String _equationText(PourItem it, List<int> c) {
    String side(List<PourSpecies> l, int from) => [
      for (var i = 0; i < l.length; i++)
        '${c[from + i] == 1 ? '' : c[from + i]}${l[i].formula}',
    ].join(' + ');
    return '${side(it.eq!.left, 0)} → ${side(it.eq!.right, it.eq!.left.length)}';
  }

  @override
  Widget build(BuildContext context) {
    final lv = widget.level;
    if (_idx >= lv.items.length) {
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
            SettlementLearnedItem(title: '配平', explanation: lv.explain),
            for (var k = 0; k < lv.items.length; k++)
              SettlementLearnedItem(
                title: _equationText(lv.items[k], _coef[k]),
                explanation: lv.items[k].why,
              ),
          ],
        ),
      );
    }
    final it = _item;
    final eq = it.eq!;
    final c = _coef[_idx];
    final left = balanceCount(eq.left, c, 0);
    final right = balanceCount(eq.right, c, eq.left.length);
    final elems = <String>{
      for (final s in eq.all)
        for (final k in s.atoms.keys) k,
    }.toList();
    final unequal = [
      for (final e in elems)
        if ((left[e] ?? 0) != (right[e] ?? 0)) e,
    ];
    final balanced = unequal.isEmpty;
    final g = c.fold<int>(0, _gcd);
    final solved = balanced && g == 1;
    final untouched = c.every((x) => x == 1);

    String msg;
    if (solved) {
      msg = untouched ? '✓ 这个方程式本来就平了，天平是平的。点「下一个」。' : '✓ 平了！每种原子左右一样多，天平放平了。';
    } else if (balanced) {
      msg = '两边已经相等，但系数还能约成更小的整数，再调一调。';
    } else {
      msg =
          '还没平：${[for (final e in unequal) '${_atomName[e] ?? e}原子 左 ${left[e] ?? 0} 个、右 ${right[e] ?? 0} 个'].join('；')}。只调前面的系数，不改化学式。';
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
              '第 ${_idx + 1} / ${lv.items.length} 个：点 ＋／－ 调系数，让天平放平。',
              key: const Key('bal-title'),
              style: const TextStyle(color: LxColors.text),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 96,
              child: CustomPaint(
                key: const Key('bal-beam'),
                painter: _BeamPainter(
                  left: left.values.fold(0, (a, b) => a + b),
                  right: right.values.fold(0, (a, b) => a + b),
                  solved: solved,
                  balanced: balanced,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 6,
              runSpacing: 8,
              children: [
                for (var s = 0; s < eq.all.length; s++) ...[
                  if (s == eq.left.length)
                    const Text(
                      '→',
                      style: TextStyle(fontSize: 22, color: LxColors.text),
                    )
                  else if (s > 0)
                    const Text(
                      '+',
                      style: TextStyle(fontSize: 22, color: LxColors.text),
                    ),
                  _species(s, eq.all[s], c[s]),
                ],
              ],
            ),
            const SizedBox(height: 12),
            for (final e in elems) _atomRow(e, left[e] ?? 0, right[e] ?? 0),
            const SizedBox(height: 8),
            Text(
              msg,
              key: const Key('bal-msg'),
              style: TextStyle(
                color: solved ? const Color(0xFF2E7D32) : LxColors.text,
              ),
            ),
            if (_showHint && !solved)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  unequal.isEmpty
                      ? '提示：系数有公约数，同时除掉它。'
                      : '提示：先看${_atomName[unequal.first] ?? unequal.first}原子，哪边少，就把含它的那种物质的系数调大一点。',
                  key: const Key('bal-hint-text'),
                  style: const TextStyle(color: LxColors.brandAccent),
                ),
              ),
            const SizedBox(height: 12),
            Row(
              children: [
                TextButton(
                  key: const Key('bal-hint'),
                  onPressed: solved ? null : _hint,
                  child: const Text('提示'),
                ),
                const Spacer(),
                FilledButton(
                  key: const Key('bal-next'),
                  onPressed: solved ? _next : null,
                  child: Text(_idx + 1 == lv.items.length ? '完成' : '下一个'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _species(int s, PourSpecies sp, int coef) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _round('bal-minus-$s', '−', () => _bump(s, -1)),
            SizedBox(
              width: 26,
              child: Text(
                '$coef',
                key: Key('bal-coef-$s'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: LxColors.text,
                ),
              ),
            ),
            _round('bal-plus-$s', '＋', () => _bump(s, 1)),
          ],
        ),
        Text(
          sp.formula,
          style: const TextStyle(fontSize: 20, color: LxColors.text),
        ),
      ],
    );
  }

  Widget _round(String key, String t, VoidCallback f) => SizedBox(
    width: 34,
    height: 34,
    child: OutlinedButton(
      key: Key(key),
      style: OutlinedButton.styleFrom(padding: EdgeInsets.zero),
      onPressed: f,
      child: Text(t, style: const TextStyle(fontSize: 18)),
    ),
  );

  Widget _atomRow(String e, int l, int r) {
    final color = _atomColor[e] ?? const Color(0xFF90A4AE);
    Widget dots(int n) => Wrap(
      spacing: 3,
      runSpacing: 3,
      children: [
        for (var i = 0; i < n; i++)
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
      ],
    );
    final same = l == r;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 64,
            child: Text(
              '${_atomName[e] ?? e}原子',
              style: const TextStyle(color: LxColors.text),
            ),
          ),
          Expanded(child: dots(l)),
          SizedBox(
            width: 70,
            child: Text(
              '左 $l ${same ? '＝' : '≠'} 右 $r',
              key: Key('bal-count-$e'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                color: same ? const Color(0xFF2E7D32) : LxColors.text,
              ),
            ),
          ),
          Expanded(child: dots(r)),
        ],
      ),
    );
  }
}

/// 天平：左边原子多就左边低，右边多就右边低；平衡时放平变绿。
class _BeamPainter extends CustomPainter {
  _BeamPainter({
    required this.left,
    required this.right,
    required this.solved,
    required this.balanced,
  });
  final int left;
  final int right;
  final bool solved;
  final bool balanced;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final top = 26.0;
    final half = math.min(size.width / 2 - 36, 130.0);
    final tilt = balanced ? 0.0 : ((left - right) * 0.05).clamp(-0.4, 0.4);
    final dy = math.sin(tilt) * half;
    final lp = Offset(cx - half, top + dy);
    final rp = Offset(cx + half, top - dy);
    final color = solved
        ? const Color(0xFF43A047)
        : (balanced ? const Color(0xFFFFB300) : const Color(0xFF8D6E63));
    final line = Paint()
      ..color = color
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(lp, rp, line);
    canvas.drawLine(Offset(cx, top), Offset(cx, size.height - 6), line);
    canvas.drawCircle(Offset(cx, top), 6, Paint()..color = color);
    for (final e in [(lp, left), (rp, right)]) {
      final p = e.$1;
      canvas.drawLine(p, p + const Offset(0, 22), line..strokeWidth = 2);
      canvas.drawArc(
        Rect.fromCenter(center: p + const Offset(0, 22), width: 52, height: 26),
        0,
        math.pi,
        false,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4,
      );
      final tp = TextPainter(
        text: TextSpan(
          text: '${e.$2}',
          style: TextStyle(
            fontFamily: LxTheme.fontFamily,
            color: color,
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, p + Offset(-tp.width / 2, 38));
    }
  }

  @override
  bool shouldRepaint(_BeamPainter o) =>
      o.left != left ||
      o.right != right ||
      o.solved != solved ||
      o.balanced != balanced;
}
