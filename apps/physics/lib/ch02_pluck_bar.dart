// 第二章 2.2 音调观测：可拨动的示意振动条（PH-IN-163）。
// 学生先调档位，再点「拨一下」看一次短促振动：振动次数 = 该档示意次数，约 1.2 秒后停下，
// 不循环、不闪烁（视觉健康 0043）；示意值不对应真实单位。
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

class PluckBar extends StatefulWidget {
  const PluckBar({
    super.key,
    required this.cycles,
    required this.label,
    required this.pluckLabel,
    required this.onPlucked,
    this.color,
  });

  /// 一次拨动内的振动次数（示意）。
  final int cycles;
  final String label;
  final String pluckLabel;
  final VoidCallback onPlucked;
  final Color? color;

  @override
  State<PluckBar> createState() => _PluckBarState();
}

class _PluckBarState extends State<PluckBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _pluck() {
    _c.forward(from: 0);
    widget.onPlucked();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.color ?? Theme.of(context).colorScheme.primary;
    return Column(
      children: [
        Text(widget.label),
        const SizedBox(height: 8),
        AnimatedBuilder(
          animation: _c,
          builder: (context, _) => SizedBox(
            height: 90,
            width: double.infinity,
            child: CustomPaint(
              key: const Key('pitch-pluck-bar'),
              painter: _BarPainter(
                t: _c.value,
                cycles: widget.cycles,
                color: color,
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        FilledButton(
          key: const Key('pitch-pluck'),
          onPressed: _pluck,
          child: Text(widget.pluckLabel),
        ),
      ],
    );
  }
}

class _BarPainter extends CustomPainter {
  _BarPainter({required this.t, required this.cycles, required this.color});
  final double t;
  final int cycles;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final deskH = 14.0;
    final deskW = size.width * 0.35;
    final baseY = size.height * 0.5;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(0, baseY, deskW, deskH),
        const Radius.circular(4),
      ),
      Paint()..color = color.withValues(alpha: 0.35),
    );
    final decay = 1 - t;
    final amp = t == 0 ? 0.0 : 24 * decay * math.sin(2 * math.pi * cycles * t);
    final p = Path()
      ..moveTo(deskW - 8, baseY)
      ..quadraticBezierTo(
        deskW + (size.width - deskW) * 0.5,
        baseY - amp * 0.35,
        size.width - 12,
        baseY - amp,
      );
    canvas.drawPath(
      p,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 8
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_BarPainter old) =>
      old.t != t || old.cycles != cycles || old.color != color;
}
