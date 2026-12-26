import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'lx_ui.dart';

/// 天平倾角（弧度，S-73-c ①）：按两盘重量差平滑倾斜，不再只在平衡时才变。
/// 正值表示左盘更重（左低右高）；差值按总重归一后再 tanh 压缩，
/// 差得越多越斜，但不超过 [maxAngle]；平衡（差值为 0）时精确回正。
double balanceTiltAngle(num left, num right, {double maxAngle = 0.35}) {
  final total = left.abs() + right.abs();
  if (total == 0) return 0;
  final ratio = (left - right) / total; // -1..1
  return maxAngle * _tanh(ratio * 2);
}

double _tanh(double x) {
  final e = math.exp(2 * x);
  return (e - 1) / (e + 1);
}

/// 共通天平组件：每加一个砝码，横梁按重量差平滑倾斜；平衡时回正并显示提示。
/// 组件只接收两盘重量，不计算对错。
class BalanceScale extends StatelessWidget {
  const BalanceScale({
    super.key,
    required this.left,
    required this.right,
    this.balancedHint = '平衡了！',
    this.duration = const Duration(milliseconds: 400),
  });

  final num left;
  final num right;
  final String balancedHint;
  final Duration duration;

  bool get balanced => left == right;

  @override
  Widget build(BuildContext context) {
    final angle = balanceTiltAngle(left, right);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          label: balanced ? '天平：两盘一样重' : (left > right ? '天平：左盘更重' : '天平：右盘更重'),
          child: SizedBox(
            width: 240,
            height: 120,
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(end: angle),
              duration: duration,
              curve: Curves.easeOutCubic,
              builder: (context, a, _) => CustomPaint(
                key: const Key('balance-scale-paint'),
                painter: _BeamPainter(a),
              ),
            ),
          ),
        ),
        if (balanced)
          Text(
            balancedHint,
            key: const Key('balance-scale-hint'),
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: LxColors.text,
            ),
          ),
      ],
    );
  }
}

class _BeamPainter extends CustomPainter {
  _BeamPainter(this.angle);
  final double angle;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, 30);
    final half = size.width * 0.4;
    final dy = math.sin(angle) * half;
    final dx = math.cos(angle) * half;
    final l = Offset(c.dx - dx, c.dy + dy);
    final r = Offset(c.dx + dx, c.dy - dy);
    final p = Paint()
      ..color = LxColors.brandEdge
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(c, Offset(c.dx, size.height * 0.8), p);
    canvas.drawLine(l, r, p);
    p.strokeWidth = 2;
    for (final e in [l, r]) {
      final pan = e + const Offset(0, 24);
      canvas.drawLine(e, pan, p);
      canvas.drawArc(
        Rect.fromCenter(center: pan, width: 48, height: 24),
        0,
        math.pi,
        true,
        Paint()..color = LxColors.brandEdge,
      );
    }
  }

  @override
  bool shouldRepaint(_BeamPainter o) => o.angle != angle;
}
