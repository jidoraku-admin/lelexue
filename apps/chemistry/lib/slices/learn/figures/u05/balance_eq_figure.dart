// 配平化学方程式演示图：用 + − 改系数，看两边各元素的原子个数；相等才配平。
// 依据：课本 P125–P126（书页 118–119）。原子颜色取自 atom_palette.dart。
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/lx_ui.dart';

import '../draw_kit_u4_7.dart';
import '../figure_kit.dart';
import 'balance_eq_model.dart';

class BalanceEqFigure extends StatefulWidget {
  const BalanceEqFigure({super.key, required this.spec, this.initialPreset});

  final EqSpec spec;
  final int? initialPreset;

  @override
  State<BalanceEqFigure> createState() => _BalanceEqFigureState();
}

class _BalanceEqFigureState extends State<BalanceEqFigure> {
  late List<int> _coef = List.of(
    widget.initialPreset == null
        ? widget.spec.start
        : widget.spec.presets[widget.initialPreset!].coefs,
  );
  int? _preset;

  @override
  void initState() {
    super.initState();
    _preset = widget.initialPreset;
  }

  bool get _plain => _preset != null && widget.spec.presets[_preset!].plain;

  void _step(int i, int d) {
    final v = _coef[i] + d;
    if (v < 1 || v > 9) return;
    setState(() {
      _coef[i] = v;
      _preset = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.spec;
    final ok = s.balanced(_coef);
    final bad = s.unbalanced(_coef);
    final String note = _preset != null
        ? s.presets[_preset!].note
        : ok
        ? '两边各原子个数相等，配平了。'
        : '${bad.join('、')} 两边的原子个数不相等，还没配平。${s.hint}';
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        FigurePanel(
          ratio: 1.5,
          caption: '示意图：数一数两边各种原子的个数',
          child: CustomPaint(
            size: Size.infinite,
            painter: _TallyPainter(s, _coef, ok),
          ),
        ),
        const SizedBox(height: 6),
        _equationRow(s, ok),
        if (s.presets.isNotEmpty) ...[
          const SizedBox(height: 4),
          FigureChips(
            keyPrefix: 'eq-preset',
            labels: [for (final p in s.presets) p.label],
            selected: _preset ?? -1,
            onSelected: (i) => setState(() {
              _preset = i;
              _coef = List.of(s.presets[i].coefs);
            }),
          ),
        ],
        FigureNote(note),
      ],
    );
  }

  Widget _equationRow(EqSpec s, bool ok) {
    const style = TextStyle(
      fontFamily: LxTheme.fontFamily,
      fontSize: 22,
      fontWeight: FontWeight.bold,
      color: kInk,
    );
    final children = <Widget>[];
    for (var i = 0; i < s.species.length; i++) {
      final sp = s.species[i];
      if (i > 0) {
        children.add(
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Text(
              sp.product && !s.species[i - 1].product
                  ? (_plain ? '——' : (ok ? '＝' : '→'))
                  : '+',
              style: style,
            ),
          ),
        );
      }
      children.add(
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${_coef[i] == 1 && _plain ? '' : _coef[i]}${sp.formula}${sp.gas && !_plain && ok ? '↑' : ''}',
                  key: Key('eq-term-$i'),
                  style: style,
                ),
              ],
            ),
            if (!_plain)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _btn('eq-minus-$i', Icons.remove, () => _step(i, -1)),
                  _btn('eq-plus-$i', Icons.add, () => _step(i, 1)),
                ],
              ),
          ],
        ),
      );
    }
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        ...children,
        if (!_plain && ok && s.condition.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(left: 8),
            child: Text(
              '（${s.condition}）',
              style: const TextStyle(fontFamily: LxTheme.fontFamily, fontSize: 14, color: kInk),
            ),
          ),
      ],
    );
  }

  Widget _btn(String k, IconData i, VoidCallback f) => SizedBox(
    width: 36,
    height: 32,
    child: IconButton(
      key: Key(k),
      padding: EdgeInsets.zero,
      iconSize: 18,
      onPressed: f,
      icon: Icon(i),
    ),
  );
}

class _TallyPainter extends CustomPainter {
  _TallyPainter(this.spec, this.coef, this.ok);
  final EqSpec spec;
  final List<int> coef;
  final bool ok;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final els = spec.elements;
    drawLabel(canvas, '左边：反应物', Offset(w * .27, h * .09), size: h * .07, bold: true);
    drawLabel(canvas, '右边：生成物', Offset(w * .73, h * .09), size: h * .07, bold: true);
    final rowH = (h * .8) / els.length;
    for (var r = 0; r < els.length; r++) {
      final e = els[r];
      final y = h * .2 + rowH * (r + .5);
      final l = spec.count(coef, e, product: false);
      final rt = spec.count(coef, e, product: true);
      final rad = math.min(rowH * .3, w * .028);
      void balls(int n, double x0, double dir) {
        final per = math.max(1, ((w * .26) / (rad * 2.2)).floor());
        for (var i = 0; i < n; i++) {
          final row = i ~/ per;
          final col = i % per;
          drawAtomBall(
            canvas,
            Offset(x0 + dir * col * rad * 2.2, y + (row - (n - 1) ~/ per / 2) * rad * 2.2),
            e,
            rad,
          );
        }
      }

      balls(l, w * .08, 1);
      balls(rt, w * .62, 1);
      drawLabel(canvas, e, Offset(w * .5, y - rowH * .28), size: h * .06);
      final same = l == rt;
      drawLabel(
        canvas,
        '$l ${same ? '=' : '≠'} $rt',
        Offset(w * .5, y + rowH * .05),
        size: h * .075,
        bold: true,
        color: same ? const Color(0xFF2E7D32) : const Color(0xFFC62828),
      );
    }
  }

  @override
  bool shouldRepaint(_TallyPainter o) => o.coef != coef || o.ok != ok || o.spec != spec;
}
