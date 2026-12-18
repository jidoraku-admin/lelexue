// 灯灯占位形象（PH-X05，决定 0052：学科自绘占位，正式美术属下一期）。
// 占位：静态图形 + CustomPainter。四态与 docs/product/physics-ch1-storyboard-lamp.md 对应。
// 本组件只画静态姿态；颜色缓变由调用方用动画控制。不使用红色，不只靠颜色传达状态。
import 'package:flutter/material.dart';

import '../hub_texts.dart';

enum LampState { idle, hint, cheer, wrong }

/// 各状态指示灯颜色：待机暖白、提示淡黄、鼓励淡绿、答错淡蓝（不用红色）。
Color lampIndicatorColor(LampState s) {
  switch (s) {
    case LampState.idle:
      return const Color(0xFFFFF8EE);
    case LampState.hint:
      return const Color(0xFFFFE38A);
    case LampState.cheer:
      return const Color(0xFFB5E8B5);
    case LampState.wrong:
      return const Color(0xFFBEE3F8);
  }
}

/// 各状态身体倾角（弧度）：提示转向题目、答错歪头；待机与鼓励为 0（鼓励以下沉表示点头）。
double lampTilt(LampState s) {
  switch (s) {
    case LampState.idle:
    case LampState.cheer:
      return 0;
    case LampState.hint:
      return 0.08;
    case LampState.wrong:
      return -0.12;
  }
}

class LampMascot extends StatelessWidget {
  const LampMascot({super.key, this.state = LampState.idle, this.size = 96});

  final LampState state;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: HubTexts.cached?['lampMascotLabel'],
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(painter: LampPainter(state)),
      ),
    );
  }
}

class LampPainter extends CustomPainter {
  LampPainter(this.state);
  final LampState state;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    canvas.save();
    canvas.translate(s / 2, s / 2);
    canvas.rotate(lampTilt(state));
    if (state == LampState.cheer) canvas.translate(0, s * 0.03);
    canvas.translate(-s / 2, -s / 2);

    final outline = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.04
      ..color = const Color(0xFF4A5568);
    final body = RRect.fromRectAndRadius(
        Rect.fromLTWH(s * 0.18, s * 0.2, s * 0.64, s * 0.68),
        Radius.circular(s * 0.28));
    canvas.drawRRect(body, Paint()..color = const Color(0xFFF7FAFC));
    canvas.drawRRect(body, outline);
    canvas.drawLine(Offset(s * 0.5, s * 0.2), Offset(s * 0.5, s * 0.1), outline);
    canvas.drawCircle(Offset(s * 0.5, s * 0.08), s * 0.04,
        Paint()..color = const Color(0xFF63B3ED));
    final eye = Paint()..color = const Color(0xFF2D3748);
    canvas.drawCircle(Offset(s * 0.38, s * 0.38), s * 0.035, eye);
    canvas.drawCircle(Offset(s * 0.62, s * 0.38), s * 0.035, eye);
    final c = Offset(s * 0.5, s * 0.64);
    final color = lampIndicatorColor(state);
    canvas.drawCircle(c, s * 0.2, Paint()..color = color.withOpacity(0.35));
    canvas.drawCircle(c, s * 0.12, Paint()..color = color);
    canvas.drawCircle(c, s * 0.12, outline..strokeWidth = s * 0.025);
    canvas.restore();
  }

  @override
  bool shouldRepaint(LampPainter old) => old.state != state;
}
