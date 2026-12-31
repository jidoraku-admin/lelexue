// u03.l1 第 4 屏：品红在静置的水中逐渐扩散（课本 P63 实验 3-1，书页 56；
// 热水里扩散更快见 P64，书页 57）。左杯冷水、右杯热水，拖动时间滑块看颜色向四周扩散。
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/lx_ui.dart';

import '../figure_kit.dart';

/// 扩散半径（占杯宽的比例）：时间 [t] 0～1，冷水 [hot]=false 走得慢。
double diffusionRadius(double t, {required bool hot}) =>
    (hot ? 1.0 : 0.55) * math.sqrt(t.clamp(0, 1));

class DiffusionFigure extends StatefulWidget {
  const DiffusionFigure({super.key});

  @override
  State<DiffusionFigure> createState() => _DiffusionFigureState();
}

class _DiffusionFigureState extends State<DiffusionFigure> {
  double t = 0;

  @override
  Widget build(BuildContext context) {
    return Column(
      key: const Key('fig-diffusion'),
      mainAxisSize: MainAxisSize.min,
      children: [
        FigurePanel(
          ratio: 1.9,
          caption: '示意图：不搅拌，品红向四周扩散；热水里扩散得更快（课本文字提到，冷热对比图是拓展）',
          child: CustomPaint(
            painter: _DiffusionPainter(t),
            child: const SizedBox.expand(),
          ),
        ),
        FigureSlider(
          label: '时间',
          value: t,
          display: t == 0 ? '刚加入' : '${(t * 60).round()} 秒后',
          onChanged: (v) => setState(() => t = v),
        ),
      ],
    );
  }
}

class _DiffusionPainter extends CustomPainter {
  _DiffusionPainter(this.t);
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    for (var i = 0; i < 2; i++) {
      final hot = i == 1;
      final cx = (0.27 + i * 0.46) * w;
      final cup = Rect.fromCenter(
        center: Offset(cx, 0.52 * h),
        width: 0.34 * w,
        height: 0.62 * h,
      );
      canvas.save();
      canvas.clipRRect(RRect.fromRectAndRadius(cup, const Radius.circular(8)));
      canvas.drawRect(cup, Paint()..color = const Color(0x889ED8F5));
      // 品红：从杯子中心的一滴开始，半径随时间变大，颜色逐渐变淡
      final r = diffusionRadius(t, hot: hot) * cup.width * .75 + 10;
      final alpha = (0.95 - 0.55 * t).clamp(0.3, 0.95);
      canvas.drawCircle(
        cup.center,
        r,
        Paint()
          ..shader = RadialGradient(
            colors: [
              const Color(0xFFC2549D).withValues(alpha: alpha),
              const Color(0xFFC2549D).withValues(alpha: alpha * .35),
            ],
          ).createShader(Rect.fromCircle(center: cup.center, radius: r)),
      );
      canvas.restore();
      canvas.drawRRect(
        RRect.fromRectAndRadius(cup, const Radius.circular(8)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4
          ..color = const Color(0xFF7F9ABF),
      );
      if (hot) {
        // 热气：杯口上方三道向上的波纹，表示这杯是热水（水的颜色和冷水一样）
        final steam = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round
          ..color = const Color(0xFF9AA8BA);
        for (var k = -1; k <= 1; k++) {
          final x = cup.center.dx + k * 0.07 * w;
          final y0 = cup.top - 0.02 * h;
          canvas.drawPath(
            Path()
              ..moveTo(x, y0)
              ..cubicTo(
                x - 8,
                y0 - 0.05 * h,
                x + 8,
                y0 - 0.08 * h,
                x,
                y0 - 0.12 * h,
              ),
            steam,
          );
        }
      }
      final tp = TextPainter(
        text: TextSpan(
          text: hot ? '热水' : '冷水',
          style: TextStyle(
            fontFamily: LxTheme.fontFamily,
            fontSize: math.max(11, 0.06 * h),
            color: const Color(0xFF3D4A5C),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(cx - tp.width / 2, cup.bottom + 0.03 * h));
    }
  }

  @override
  bool shouldRepaint(_DiffusionPainter old) => old.t != t;
}
