// 化学方程式的含义（课本 P124–P125，书页 117–118）：同一个方程式，从「物质」「粒子个数」
// 「质量」三个角度读。质量份数 = 化学计量数 × 相对分子质量，见 eq_quant_model.dart。
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../micro_models.dart';
import '../draw_kit_u4_7.dart';
import '../figure_kit.dart';
import 'eq_quant_model.dart';

class EqMeaningFigure extends StatefulWidget {
  const EqMeaningFigure({super.key, this.initial = 0});
  final int initial;

  @override
  State<EqMeaningFigure> createState() => _EqMeaningFigureState();
}

class _EqMeaningFigureState extends State<EqMeaningFigure> {
  late int _mode = widget.initial;
  static const _labels = ['什么物质反应', '粒子个数比', '质量比'];

  String _note() {
    const e = quantH2Burn;
    switch (_mode) {
      case 0:
        return '氢气和氧气在点燃的条件下反应，生成水。';
      case 1:
        return '每 ${e.species[0].coef} 个氢分子和 ${e.species[1].coef} 个氧分子反应，生成 ${e.species[2].coef} 个水分子。';
      default:
        return '质量比 ${e.species[0].share} : ${e.species[1].share} : ${e.species[2].share}：'
            '${e.species[0].share} + ${e.species[1].share} = ${e.species[2].share}，反应前后质量守恒。';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        FigurePanel(
          caption: '质量份数 = 化学计量数 × 相对分子质量（H 1，O 16）',
          child: CustomPaint(size: Size.infinite, painter: _MeaningPainter(_mode)),
        ),
        const SizedBox(height: 6),
        FigureChips(
          keyPrefix: 'eqm',
          labels: _labels,
          selected: _mode,
          onSelected: (i) => setState(() => _mode = i),
        ),
        FigureNote(_note()),
      ],
    );
  }
}

class _MeaningPainter extends CustomPainter {
  _MeaningPainter(this.mode);
  final int mode;

  @override
  void paint(Canvas canvas, Size size) {
    const e = quantH2Burn;
    final w = size.width;
    final h = size.height;
    drawEquation(canvas, left: '2H₂ + O₂', right: '2H₂O', cond: '点燃', center: Offset(w / 2, h * .1), size: h * .075);
    final colX = [w * .2, w * .5, w * .8];
    final names = ['氢气', '氧气', '水'];
    for (var i = 0; i < 3; i++) {
      final s = e.species[i];
      drawLabel(canvas, names[i], Offset(colX[i], h * .24), size: h * .065);
      switch (mode) {
        case 0:
          final mol = i == 0
              ? MolSpec.diatomic('H', 'H')
              : (i == 1 ? MolSpec.diatomic('O', 'O') : MolSpec.water());
          drawMol(canvas, mol, Offset(colX[i], h * .55), h * .0011);
          drawLabel(canvas, s.formula, Offset(colX[i], h * .85), size: h * .07);
        case 1:
          final mol = i == 0
              ? MolSpec.diatomic('H', 'H')
              : (i == 1 ? MolSpec.diatomic('O', 'O') : MolSpec.water());
          for (var k = 0; k < s.coef; k++) {
            drawMol(canvas, mol, Offset(colX[i], h * (.42 + .22 * k)), h * .0009);
          }
          drawLabel(canvas, '${s.coef} 个', Offset(colX[i], h * .9), size: h * .075, bold: true);
        default:
          final maxShare = e.species.map((x) => x.share).reduce(math.max);
          final barH = (h * .38) * s.share / maxShare;
          final r = Rect.fromLTWH(colX[i] - w * .07, h * .8 - barH, w * .14, barH);
          canvas.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(4)), fillP(const Color(0xFF7FB8E8)));
          drawLabel(canvas, '${s.share}', Offset(colX[i], r.top - h * .06), size: h * .075, bold: true);
          drawLabel(canvas, '${s.coef}×${s.mr}', Offset(colX[i], h * .88), size: h * .06);
      }
    }
  }

  @override
  bool shouldRepaint(_MeaningPainter o) => o.mode != mode;
}
