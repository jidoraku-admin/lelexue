// u03.l1 第 6 屏：有的物质由分子构成（水、氧气、二氧化碳），有的由原子直接构成（铁、铜）
// （课本 P67，书页 60）。原子大小按共价半径之比，同一元素同色。
import 'package:material_ui/material_ui.dart';

import '../../../../content/atom_palette.dart';
import '../../micro_models.dart';
import '../atom_draw.dart';
import '../figure_kit.dart';

class MolVsAtomFigure extends StatelessWidget {
  const MolVsAtomFigure({super.key});

  @override
  Widget build(BuildContext context) {
    return FigurePanel(
      key: const Key('fig-mol-vs-atom'),
      ratio: 1.7,
      caption: '示意图：左三格由分子构成，右两格由原子直接构成',
      child: CustomPaint(
        painter: _MolVsAtomPainter(),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _MolVsAtomPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final k = 0.19 * w / 416;
    final mols = [
      ('水', MolSpec.water()),
      ('氧气', MolSpec.diatomic('O', 'O')),
      ('二氧化碳', MolSpec.co2()),
    ];
    final cellW = 0.185 * w;
    for (var i = 0; i < 5; i++) {
      final cx = (0.115 + i * 0.19) * w;
      final cell = Rect.fromCenter(
        center: Offset(cx, 0.5 * h),
        width: cellW,
        height: 0.70 * h,
      );
      drawCell(canvas, cell);
      if (i < 3) {
        drawMolecule(
          canvas,
          Offset(cx, 0.5 * h - (i == 0 ? 0 : 0.02 * h)),
          mols[i].$2,
          k * .72,
        );
        drawLabel(canvas, mols[i].$1, Offset(cx, 0.78 * h), h * .06 + 3);
      } else {
        final sym = i == 3 ? 'Fe' : 'Cu';
        // 金属：原子紧密排成整齐的一堆（2×3）
        final r = atomRadiusOf(sym) * k * .72;
        for (var a = 0; a < 6; a++) {
          final col = a % 2;
          final row = a ~/ 2;
          drawAtomBall(
            canvas,
            Offset(cx + (col - .5) * 2 * r, 0.5 * h + (row - 1) * 1.8 * r),
            sym,
            k * .72,
          );
        }
        drawLabel(
          canvas,
          i == 3 ? '铁' : '铜',
          Offset(cx, 0.78 * h),
          h * .06 + 3,
        );
      }
    }
    drawLabel(
      canvas,
      '分子构成',
      Offset(0.115 * w + 0.19 * w, 0.1 * h),
      h * .06 + 2,
      weight: FontWeight.w700,
    );
    drawLabel(
      canvas,
      '原子直接构成',
      Offset(0.115 * w + 3.5 * 0.19 * w, 0.1 * h),
      h * .06 + 2,
      weight: FontWeight.w700,
    );
  }

  @override
  bool shouldRepaint(_MolVsAtomPainter old) => false;
}
