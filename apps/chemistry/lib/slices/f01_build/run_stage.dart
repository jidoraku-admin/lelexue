import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

/// 试运行现象舞台（C-R4）：按 sceneKey 用代码动画示意，只用 [LxColors] 令牌，
/// 无危险画面；场景库见 `kRunSceneKeys`。循环播放，无计时、无倒计时条。
class RunStage extends StatefulWidget {
  const RunStage({super.key, required this.sceneKey, required this.caption});

  final String sceneKey;
  final String caption;

  @override
  State<RunStage> createState() => _RunStageState();
}

class _RunStageState extends State<RunStage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 3),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          key: Key('run-stage-${widget.sceneKey}'),
          height: 140,
          decoration: BoxDecoration(
            color: LxColors.background,
            border: Border.all(color: LxColors.outline),
            borderRadius: BorderRadius.circular(12),
          ),
          child: AnimatedBuilder(
            animation: _c,
            builder: (_, _) =>
                CustomPaint(painter: _ScenePainter(widget.sceneKey, _c.value)),
          ),
        ),
        const SizedBox(height: 8),
        Text(widget.caption, style: const TextStyle(color: LxColors.text)),
      ],
    );
  }
}

class _ScenePainter extends CustomPainter {
  _ScenePainter(this.key, this.t);
  final String key;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;
    final outline = Paint()
      ..color = LxColors.textSecondary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final cloudy = key == 'water_cloudy';
    final liquid = Paint()
      ..color = key == 'water_clear' ? LxColors.correctBg : LxColors.explainBg;
    final bottle = Rect.fromCenter(
      center: Offset(cx, h * 0.62),
      width: 90,
      height: h * 0.62,
    );
    final surface = bottle.top + bottle.height * 0.4;
    canvas.drawRect(
      Rect.fromLTRB(bottle.left, surface, bottle.right, bottle.bottom),
      liquid,
    );
    canvas.drawRect(bottle, outline);
    final dot = Paint()..color = LxColors.brandAccent;
    final good = Paint()..color = LxColors.correct;
    double phase(int i) => (t + i / 6) % 1.0;
    switch (key) {
      case 'bubbles':
        for (var i = 0; i < 6; i++) {
          canvas.drawCircle(
            Offset(
              cx - 25 + (i % 3) * 25,
              bottle.bottom - phase(i) * bottle.height,
            ),
            4 + (i % 2) * 2,
            good,
          );
        }
      case 'gas_leak':
        for (var i = 0; i < 6; i++) {
          final p = phase(i);
          canvas.drawCircle(
            Offset(
              cx + math.sin(p * 6 + i) * 14,
              bottle.top - p * (bottle.top - 6),
            ),
            4,
            dot,
          );
        }
      case 'gas_miss':
        for (var i = 0; i < 6; i++) {
          final p = phase(i);
          canvas.drawCircle(
            Offset(
              bottle.right + p * (w - bottle.right - 8),
              bottle.top + 10 + math.sin(p * 5 + i) * 10,
            ),
            4,
            dot,
          );
        }
      case 'water_clear' || 'water_cloudy':
        for (var i = 0; i < 5; i++) {
          canvas.drawCircle(
            Offset(cx - 30 + i * 15, 6 + phase(i) * (surface - 6)),
            3,
            cloudy ? dot : good,
          );
        }
        if (cloudy) {
          canvas.drawRect(
            Rect.fromLTRB(bottle.left, surface, bottle.right, bottle.bottom),
            Paint()..color = LxColors.brandAccent.withValues(alpha: 0.35),
          );
        }
      case 'liquid_bypass':
        for (var i = 0; i < 4; i++) {
          canvas.drawCircle(
            Offset(bottle.left - 6 - (i % 2) * 6, 6 + phase(i) * (h - 12)),
            3,
            dot,
          );
        }
      case 'liquid_spill':
        for (var i = 0; i < 6; i++) {
          final p = phase(i);
          final side = i.isEven ? 1 : -1;
          canvas.drawCircle(
            Offset(
              cx + side * (bottle.width / 2 + p * 40),
              bottle.top + 10 + p * p * (h - bottle.top - 16),
            ),
            3,
            dot,
          );
        }
      case 'water_backflow':
        for (var i = 0; i < 5; i++) {
          final p = phase(i);
          canvas.drawCircle(
            Offset(
              bottle.left + 6 + p * (bottle.width - 12),
              bottle.top + 8 + p * (bottle.height - 16),
            ),
            3,
            dot,
          );
        }
      default:
        break; // still：没有现象。
    }
  }

  @override
  bool shouldRepaint(_ScenePainter old) => old.t != t || old.key != key;
}
