// u03.l1 第 3 屏：温度越高，分子运动越快（课本 P64，书页 57）。
// 一杯水里的 14 个微粒不停运动，拖动温度滑块，粒子速度跟着变（只是示意，不表示真实速率）。
import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../figure_kit.dart';

/// 微粒速度随温度的比例：20 ℃ 为 1，80 ℃ 为 2.5（示意，便于看出快慢，不是真实速率）。
double particleSpeedFactor(double celsius) => 1 + 1.5 * (celsius - 20) / 60;

class HeatMotionFigure extends StatefulWidget {
  const HeatMotionFigure({super.key});

  @override
  State<HeatMotionFigure> createState() => HeatMotionFigureState();
}

class HeatMotionFigureState extends State<HeatMotionFigure>
    with SingleTickerProviderStateMixin {
  double temp = 20;
  late final Ticker _ticker;
  Duration _last = Duration.zero;
  final List<Offset> pos = [];
  final List<Offset> dir = [];
  static const n = 14;
  double travelled = 0;

  @override
  void initState() {
    super.initState();
    final rnd = math.Random(7);
    for (var i = 0; i < n; i++) {
      pos.add(Offset(.1 + .8 * rnd.nextDouble(), .15 + .75 * rnd.nextDouble()));
      final a = rnd.nextDouble() * 2 * math.pi;
      dir.add(Offset(math.cos(a), math.sin(a)));
    }
    _ticker = createTicker(_tick)..start();
  }

  void _tick(Duration t) {
    final dt = (t - _last).inMicroseconds / 1e6;
    _last = t;
    if (dt <= 0 || dt > .2) return;
    step(dt);
    setState(() {});
  }

  /// 推进 [dt] 秒（测试可直接调用）。
  void step(double dt) {
    final v = 0.16 * particleSpeedFactor(temp);
    for (var i = 0; i < n; i++) {
      var p = pos[i] + dir[i] * (v * dt);
      var d = dir[i];
      if (p.dx < .06 || p.dx > .94) d = Offset(-d.dx, d.dy);
      if (p.dy < .12 || p.dy > .94) d = Offset(d.dx, -d.dy);
      p = Offset(p.dx.clamp(.06, .94), p.dy.clamp(.12, .94));
      pos[i] = p;
      dir[i] = d;
      travelled += v * dt;
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      key: const Key('fig-heat-motion'),
      mainAxisSize: MainAxisSize.min,
      children: [
        FigurePanel(
          ratio: 1.9,
          caption: '示意图：水里的微粒不停运动，温度越高运动越快',
          child: CustomPaint(
            painter: _HeatPainter(List.of(pos), temp),
            child: const SizedBox.expand(),
          ),
        ),
        FigureSlider(
          label: '温度',
          value: temp,
          min: 20,
          max: 80,
          display: '${temp.round()} ℃',
          onChanged: (v) => setState(() => temp = v),
        ),
      ],
    );
  }
}

class _HeatPainter extends CustomPainter {
  _HeatPainter(this.pos, this.temp);
  final List<Offset> pos;
  final double temp;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cup = Rect.fromLTWH(0.22 * w, 0.08 * h, 0.56 * w, 0.84 * h);
    final warm = (temp - 20) / 60;
    final water = Color.lerp(
      const Color(0xFF9ED8F5),
      const Color(0xFFF2A488),
      warm,
    )!;
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        Rect.fromLTRB(cup.left, cup.top + 0.1 * h, cup.right, cup.bottom),
        bottomLeft: const Radius.circular(10),
        bottomRight: const Radius.circular(10),
      ),
      Paint()..color = water.withValues(alpha: .55),
    );
    canvas.drawPath(
      Path()
        ..moveTo(cup.left, cup.top)
        ..lineTo(cup.left, cup.bottom - 10)
        ..quadraticBezierTo(cup.left, cup.bottom, cup.left + 10, cup.bottom)
        ..lineTo(cup.right - 10, cup.bottom)
        ..quadraticBezierTo(cup.right, cup.bottom, cup.right, cup.bottom - 10)
        ..lineTo(cup.right, cup.top),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..color = const Color(0xFF7F9ABF),
    );
    final r = 0.032 * h + 2;
    for (final p in pos) {
      final c = Offset(
        cup.left + p.dx * cup.width,
        cup.top + p.dy * cup.height,
      );
      canvas.drawCircle(c, r, Paint()..color = const Color(0xFFC2549D));
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = const Color(0x66506080),
      );
    }
  }

  @override
  bool shouldRepaint(_HeatPainter old) => true;
}
