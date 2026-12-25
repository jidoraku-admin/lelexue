// 学页「动一动」真操作：尺子放大（MA-72，教材 p20 毫米、p22 分米与厘米）。
// 未放大：1 分米的尺，只看到 10 个 1 厘米的大格；放大：把第 1 厘米拉开，看到 10 个 1 毫米的小格。
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart' show LxColors, LxTheme;

class RulerDemo extends StatelessWidget {
  const RulerDemo({super.key, required this.zoomed});

  /// true：放大第 1 厘米，显示毫米刻度。
  final bool zoomed;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          key: const Key('ruler-demo-canvas'),
          height: zoomed ? 110 : 60,
          width: double.infinity,
          child: CustomPaint(painter: _RulerPainter(zoomed)),
        ),
        const SizedBox(height: 4),
        Text(
          zoomed ? '1 厘米被分成 10 小格，每小格是 1 毫米。' : '1 分米被分成 10 大格，每大格是 1 厘米。',
          key: const Key('ruler-demo-caption'),
          style: const TextStyle(fontSize: 16),
        ),
      ],
    );
  }
}

class _RulerPainter extends CustomPainter {
  _RulerPainter(this.zoomed);
  final bool zoomed;

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = LxColors.text
      ..strokeWidth = 1.5;
    final w = size.width - 20;
    final cm = w / 10;
    canvas.drawRect(
      Rect.fromLTWH(10, 0, w, 40),
      Paint()..color = LxColors.explainBg,
    );
    if (zoomed) {
      canvas.drawRect(
        Rect.fromLTWH(10, 0, cm, 40),
        Paint()..color = LxColors.sun,
      );
    }
    for (var i = 0; i <= 10; i++) {
      final x = 10 + i * cm;
      canvas.drawLine(Offset(x, 0), Offset(x, 22), line);
      _label(canvas, '$i', Offset(x, 24));
    }
    if (zoomed) {
      final mm = w / 10;
      const y0 = 62.0;
      canvas.drawLine(const Offset(10, 40), const Offset(10, y0), line);
      canvas.drawLine(Offset(10 + cm, 40), Offset(10 + w, y0), line);
      canvas.drawRect(
        Rect.fromLTWH(10, y0, w, 22),
        Paint()..color = LxColors.explainBg,
      );
      for (var i = 0; i <= 10; i++) {
        final x = 10 + i * mm;
        canvas.drawLine(
          Offset(x, y0),
          Offset(x, y0 + (i == 0 || i == 10 ? 22 : 14)),
          line,
        );
      }
      _label(canvas, '0', const Offset(10, y0 + 24));
      _label(canvas, '1 厘米', Offset(10 + w - 14, y0 + 24));
    }
  }

  void _label(Canvas canvas, String t, Offset at) {
    final tp = TextPainter(
      text: TextSpan(
        text: t,
        style: const TextStyle(
          fontFamily: LxTheme.fontFamily,
          color: LxColors.textSecondary,
          fontSize: 12,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(at.dx - tp.width / 2, at.dy));
  }

  @override
  bool shouldRepaint(_RulerPainter o) => o.zoomed != zoomed;
}
