// 根据化学方程式计算（课本 P127–P128，书页 120–121）：设、写、找、列、答五步，
// 拖动已知物质的质量，看另外两种物质的质量按质量比变化。数据见 eq_quant_model.dart。
import 'package:material_ui/material_ui.dart';

import '../draw_kit_u4_7.dart';
import '../figure_kit.dart';
import 'eq_quant_model.dart';

class RatioCalcFigure extends StatefulWidget {
  const RatioCalcFigure({super.key, this.initialStep = 0});
  final int initialStep;

  @override
  State<RatioCalcFigure> createState() => _RatioCalcFigureState();
}

class _RatioCalcFigureState extends State<RatioCalcFigure> {
  late int _step = widget.initialStep;
  double _m = 10; // 碳酸钙质量（吨）
  static const _steps = ['设', '写', '找', '列', '答'];
  static const _eq = quantLimestone;

  String _f(double v) => v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);

  String _note() {
    final x = _eq.massOf(1, 0, _m);
    final y = _eq.massOf(2, 0, _m);
    switch (_step) {
      case 0:
        return '设：${_f(_m)} t 碳酸钙完全分解，可得氧化钙的质量为 x。（单位统一用 t）';
      case 1:
        return '写：CaCO₃ ＝ CaO + CO₂↑，条件高温写在等号上方（先写出配平的化学方程式）';
      case 2:
        return '找：CaCO₃ 100，CaO 56，CO₂ 44——相对分子质量乘化学计量数，质量比 100 : 56 : 44。';
      case 3:
        return '列：100 / 56 = ${_f(_m)} t / x，解得 x = ${_f(x)} t。';
      default:
        return '答：可得氧化钙 ${_f(x)} t（同时放出二氧化碳 ${_f(y)} t）。';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        FigurePanel(
          caption: '质量比按相对原子质量算：Ca 40，C 12，O 16',
          child: CustomPaint(size: Size.infinite, painter: _RatioPainter(_m, _step)),
        ),
        FigureSlider(
          label: '碳酸钙',
          value: _m,
          min: 5,
          max: 20,
          display: '${_f(_m)} t',
          onChanged: (v) => setState(() => _m = v.roundToDouble()),
        ),
        FigureChips(
          keyPrefix: 'ratio-step',
          labels: _steps,
          selected: _step,
          onSelected: (i) => setState(() => _step = i),
        ),
        FigureNote(_note()),
      ],
    );
  }
}

class _RatioPainter extends CustomPainter {
  _RatioPainter(this.m, this.step);
  final double m;
  final int step;

  @override
  void paint(Canvas canvas, Size size) {
    const e = quantLimestone;
    final w = size.width;
    final h = size.height;
    drawEquation(canvas, left: 'CaCO₃', right: 'CaO + CO₂↑', cond: '高温', center: Offset(w / 2, h * .1), size: h * .075);
    final names = ['碳酸钙', '氧化钙', '二氧化碳'];
    final colX = [w * .2, w * .5, w * .8];
    final cols = [const Color(0xFFD8C7A8), const Color(0xFFF4F0E6), const Color(0xFFB9C6D6)];
    const maxM = 25.0;
    for (var i = 0; i < 3; i++) {
      final mass = e.massOf(i, 0, m);
      final bh = (h * .52) * mass / maxM;
      final hidden = i > 0 && step < 4; // 「答」之前不显示要求的量
      final r = Rect.fromLTWH(colX[i] - w * .08, h * .78 - (hidden ? h * .3 : bh), w * .16, hidden ? h * .3 : bh);
      if (hidden) {
        canvas.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(4)), strokeP(kGlass, 1.2));
      } else {
        canvas.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(4)), fillP(cols[i]));
        canvas.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(4)), strokeP(kGlass, 1.2));
      }
      final txt = hidden ? (i == 1 ? 'x' : '？') : '${mass.toStringAsFixed(mass == mass.roundToDouble() ? 0 : 1)} t';
      drawLabel(canvas, txt, Offset(colX[i], r.top - h * .05), size: h * .07, bold: true, color: hidden ? kAccent : kInk);
      drawLabel(canvas, step == 0 && i < 2 ? '${names[i]}${i == 0 ? '（已知）' : '（求 x）'}' : names[i], Offset(colX[i], h * .85), size: h * .06);
      if (step >= 2) {
        drawLabel(canvas, '${e.species[i].share}', Offset(colX[i], h * .94), size: h * .06, color: kAccent, bold: true);
      }
    }
    // 质量守恒：氧化钙 + 二氧化碳 = 碳酸钙
    final sum = e.massOf(1, 0, m) + e.massOf(2, 0, m);
    if (step >= 4) {
      drawLabel(canvas, '${e.massOf(1, 0, m).toStringAsFixed(1)} t + ${e.massOf(2, 0, m).toStringAsFixed(1)} t = ${sum.toStringAsFixed(0)} t（质量守恒）', Offset(w * .5, h * .21), size: h * .055, color: const Color(0xFF2E7D32));
    }
  }

  @override
  bool shouldRepaint(_RatioPainter o) => o.m != m || o.step != step;
}
