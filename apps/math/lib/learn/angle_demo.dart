// 学页「动一动」真操作：转动角的一边，和直角比大小（MA-72，教材 p66 认识角、p67 直角）。
// step 0/1/2 依次为 45°、90°、135°：比直角小、等于直角、比直角大。
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart' show LxColors;

const angleDemoDegrees = [45, 90, 135];

String angleDemoCaption(int step) => switch (step % 3) {
      0 => '这个角比直角小，是锐角。',
      1 => '这个角和直角一样大，是直角。',
      _ => '这个角比直角大，是钝角。',
    };

class AngleDemo extends StatelessWidget {
  const AngleDemo({super.key, required this.step});

  final int step;

  @override
  Widget build(BuildContext context) {
    final s = step % 3;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          key: const Key('angle-demo-canvas'),
          height: 120,
          width: double.infinity,
          child: CustomPaint(painter: _AnglePainter(angleDemoDegrees[s])),
        ),
        const SizedBox(height: 4),
        Text(
          angleDemoCaption(s),
          key: const Key('angle-demo-caption'),
          style: const TextStyle(fontSize: 16),
        ),
      ],
    );
  }
}

class _AnglePainter extends CustomPainter {
  _AnglePainter(this.degrees);
  final int degrees;

  @override
  void paint(Canvas canvas, Size size) {
    const len = 90.0;
    final o = Offset(40, size.height - 10);
    final edge = Paint()
      ..color = LxColors.text
      ..strokeWidth = 3;
    // 固定边：水平向右；直角参照：竖直向上的虚线。
    canvas.drawLine(o, o + const Offset(len + 30, 0), edge);
    final ref = Paint()
      ..color = LxColors.sun
      ..strokeWidth = 1.5;
    for (var d = 0.0; d < len; d += 8) {
      canvas.drawLine(o + Offset(0, -d), o + Offset(0, -(d + 4)), ref);
    }
    final r = degrees * math.pi / 180;
    canvas.drawLine(o, o + Offset(len * math.cos(r), -len * math.sin(r)), edge);
    canvas.drawArc(
      Rect.fromCircle(center: o, radius: 24),
      -r,
      r,
      false,
      Paint()
        ..color = LxColors.text
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_AnglePainter old) => old.degrees != degrees;
}
