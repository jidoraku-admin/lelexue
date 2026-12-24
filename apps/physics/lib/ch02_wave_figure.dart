// 第二章 Boss 题干引用波形图时的示意图（PH-IN-81 ⑦）：静态绘制，无闪烁。
import 'package:material_ui/material_ui.dart';

import 'ch02_boss_logic.dart';
import 'ch02_pitch_observation.dart' show wavePoints;

class Ch02WaveFigure extends StatelessWidget {
  const Ch02WaveFigure({super.key, required this.traces});

  final List<Ch02WaveTrace> traces;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    return Column(
      key: const Key('boss-wave-figure'),
      children: [
        for (final t in traces)
          Row(
            children: [
              SizedBox(
                width: 28,
                child: Text(
                  t.label,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              Expanded(
                child: SizedBox(
                  height: 56,
                  child: CustomPaint(
                    size: Size.infinite,
                    painter: _BossWavePainter(
                      [for (final v in wavePoints(cycles: t.cycles)) v * t.amp],
                      color,
                    ),
                  ),
                ),
              ),
            ],
          ),
      ],
    );
  }
}

class _BossWavePainter extends CustomPainter {
  _BossWavePainter(this.points, this.color);

  final List<double> points;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final mid = size.height / 2;
    canvas.drawLine(
      Offset(0, mid),
      Offset(size.width, mid),
      Paint()
        ..color = color.withValues(alpha: 0.3)
        ..strokeWidth = 1,
    );
    final path = Path();
    for (var i = 0; i < points.length; i++) {
      final x = size.width * i / (points.length - 1);
      final y = mid - points[i] * (size.height / 2 - 4);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_BossWavePainter old) =>
      old.points != points || old.color != color;
}
