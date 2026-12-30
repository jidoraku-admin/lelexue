// 「原子重新组合」演示图：拖动滑块，看分子分成原子、原子再组合成新分子。
// 原子的颜色、大小取自 atom_palette.dart；前后原子个数相等由 RearrangeSpec 保证。
import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

import '../../../content/atom_palette.dart';
import 'draw_kit_u4_7.dart';
import 'figure_kit.dart';
import 'rearrange_model.dart';

class RearrangeFigure extends StatefulWidget {
  const RearrangeFigure({super.key, required this.spec, this.initialStage = 0});

  final RearrangeSpec spec;
  final int initialStage;

  @override
  State<RearrangeFigure> createState() => _RearrangeFigureState();
}

class _RearrangeFigureState extends State<RearrangeFigure> {
  late double _t = widget.initialStage.toDouble();

  int get _stage => _t.round();

  @override
  Widget build(BuildContext context) {
    final s = widget.spec;
    final last = (s.stages.length - 1).toDouble();
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        FigurePanel(
          caption: '示意图：原子大小按真实原子半径的比例',
          child: CustomPaint(
            size: Size.infinite,
            painter: _RearrangePainter(s, _t),
          ),
        ),
        FigureSlider(
          label: '反应进行',
          value: _t,
          max: last,
          onChanged: (v) => setState(() => _t = v),
        ),
        FigureChips(
          keyPrefix: 'rea-stage',
          labels: s.stageLabels,
          selected: _stage,
          onSelected: (i) => setState(() => _t = i.toDouble()),
        ),
        FigureNote(s.stageNotes[_stage]),
      ],
    );
  }
}

double _ease(double x) => x * x * (3 - 2 * x);

class _RearrangePainter extends CustomPainter {
  _RearrangePainter(this.spec, this.t);
  final RearrangeSpec spec;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final b = spec.bounds;
    final padX = 60.0, padY = 70.0;
    final bw = b.maxX - b.minX + 2 * padX;
    final bh = b.maxY - b.minY + 2 * padY;
    final top = size.height * .2;
    final sc = math.min(size.width / bw, (size.height - top - 6) / bh);
    final cx = size.width / 2 - (b.minX + b.maxX) / 2 * sc;
    final cy = top + (size.height - top) / 2 - (b.minY + b.maxY) / 2 * sc;
    final parts = spec.equation.split(' ＝ ');
    drawEquation(
      canvas,
      left: parts.first,
      right: parts.last,
      cond: spec.condition,
      center: Offset(size.width / 2, size.height * .1),
      size: math.min(size.height * .075, 20),
    );
    final i = t.floor().clamp(0, spec.stages.length - 2);
    final f = _ease((t - i).clamp(0.0, 1.0));
    for (final a in spec.atoms) {
      final p0 = a.positions[i];
      final p1 = a.positions[i + 1];
      final p = Offset(lerpDouble(p0.dx, p1.dx, f)!, lerpDouble(p0.dy, p1.dy, f)!);
      drawAtomBall(
        canvas,
        Offset(cx + p.dx * sc, cy + p.dy * sc),
        a.sym,
        atomRadiusOf(a.sym) * sc,
      );
    }
  }

  @override
  bool shouldRepaint(_RearrangePainter o) => o.t != t || o.spec != spec;
}
