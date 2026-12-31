// u01.l2 第 14、15、16 屏：取用药品（课本 P22–P24，书页 15–17，图 1-12 至 1-16，已对照课本）。
// 课本：固体——块状用镊子，粉末用药匙或纸槽，试管横放，药送到管里后慢慢竖起（图 1-12、1-13）；
//   液体——瓶塞倒放，标签朝手心，瓶口紧挨试管口，缓缓倒入（图 1-14）；
//   胶头滴管——取液先捏紧胶帽再伸入，滴加时竖直悬空在管口上方（图 1-16）。
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../atom_draw.dart';
import '../figure_kit.dart';

enum SolidTool { tweezers, spoon, paper }

String solidToolName(SolidTool t) => switch (t) {
  SolidTool.tweezers => '块状：镊子',
  SolidTool.spoon => '粉末：药匙',
  SolidTool.paper => '粉末：纸槽',
};

/// 进度 [t]（0～1）对应的说明：前半把药送进横放的试管，后半把试管慢慢竖起。
String solidCaption(SolidTool tool, double t) {
  final what = switch (tool) {
    SolidTool.tweezers => '用镊子夹一块固体',
    SolidTool.spoon => '用药匙盛粉末',
    SolidTool.paper => '用纸槽盛粉末',
  };
  if (t < .5) return '示意图：先把试管横放，$what，送到试管底部';
  if (t < 1) return '示意图：药品到了管底，把试管慢慢竖起';
  return '示意图：试管竖起，药品留在试管底部';
}

class SolidDispenseFigure extends StatefulWidget {
  const SolidDispenseFigure({super.key});

  @override
  State<SolidDispenseFigure> createState() => _SolidDispenseFigureState();
}

class _SolidDispenseFigureState extends State<SolidDispenseFigure> {
  SolidTool tool = SolidTool.tweezers;
  double t = 0;

  @override
  Widget build(BuildContext context) {
    return Column(
      key: const Key('fig-dispense-solid'),
      mainAxisSize: MainAxisSize.min,
      children: [
        FigurePanel(
          ratio: 1.9,
          caption: solidCaption(tool, t),
          child: CustomPaint(
            painter: SolidPainter(tool, t),
            child: const SizedBox.expand(),
          ),
        ),
        FigureSlider(
          label: '送药 → 竖起',
          value: t,
          onChanged: (v) => setState(() => t = v),
        ),
        Wrap(
          spacing: 8,
          alignment: WrapAlignment.center,
          children: [
            for (final s in SolidTool.values)
              ChoiceChip(
                label: Text(solidToolName(s)),
                selected: tool == s,
                onSelected: (_) => setState(() => tool = s),
              ),
          ],
        ),
      ],
    );
  }
}

const _glass = Color(0xFFB9D6E6);
const _edge = Color(0xFF55707F);
const _liquid = Color(0xFF8FC7E8);

/// 试管（局部坐标：管口在原点，管身向 +y，长 0.5，半宽 0.05，圆底），[fill] 是管内液面高度比例。
void _tube(Canvas canvas, {double fill = 0}) {
  const l = .5;
  const w = .05;
  final p = Path()
    ..moveTo(-w, 0)
    ..lineTo(-w, l - w)
    ..arcToPoint(const Offset(w, l - w), radius: const Radius.circular(w))
    ..lineTo(w, 0);
  if (fill > 0) {
    final top = l - w - fill * (l - w);
    final liq = Path()
      ..moveTo(-w, top)
      ..lineTo(-w, l - w)
      ..arcToPoint(const Offset(w, l - w), radius: const Radius.circular(w))
      ..lineTo(w, top)
      ..close();
    canvas.drawPath(liq, Paint()..color = _liquid.withValues(alpha: .85));
  }
  canvas.drawPath(
    p,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.012
      ..strokeCap = StrokeCap.round
      ..color = _edge,
  );
  canvas.drawLine(
    const Offset(-w - .008, 0),
    const Offset(w + .008, 0),
    Paint()
      ..strokeWidth = 0.012
      ..strokeCap = StrokeCap.round
      ..color = _edge,
  );
}

/// 手握着试管（局部坐标，握在管身中段）。
void _hand(Canvas canvas, {double at = 0.2}) {
  canvas.drawOval(
    Rect.fromCenter(center: Offset(0, at), width: 0.15, height: 0.075),
    Paint()..color = const Color(0xFFF2C9A5),
  );
  canvas.drawOval(
    Rect.fromCenter(center: Offset(0, at), width: 0.15, height: 0.075),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.006
      ..color = const Color(0xFFB98F6A),
  );
}

void _unitCanvas(Canvas canvas, Size size) {
  final s = math.min(size.height, size.width / 1.9);
  canvas.translate((size.width - 1.9 * s) / 2, (size.height - s) / 2);
  canvas.scale(s);
  canvas.drawRect(
    const Rect.fromLTWH(0.2, 0.9, 1.5, 0.014),
    Paint()..color = const Color(0xFF9AA8B0),
  );
}

class SolidPainter extends CustomPainter {
  SolidPainter(this.tool, this.t);
  final SolidTool tool;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    _unitCanvas(canvas, size);
    final p1 = math.min(t / .5, 1.0); // 送药进度
    final p2 = math.max((t - .5) / .5, 0.0); // 竖起进度
    final angle = (math.pi / 2) * (1 - p2); // 1.5 弧度 ≈ 横放（口朝右），0 = 竖直（口朝上）
    const pivot = Offset(1.0, 0.32);
    canvas.save();
    canvas.translate(pivot.dx, pivot.dy);
    canvas.rotate(angle);
    _tube(canvas);
    _hand(canvas);
    // 药品沿管轴从管口外 (-0.14) 走到管底 (0.43)
    final s = -0.14 + p1 * (0.43 + 0.14);
    final inTube = s > 0;
    final holding = p1 < 1 && p2 == 0;
    if (holding) _tool(canvas, s);
    _item(canvas, s, onTool: holding && !inTube || (holding && inTube));
    canvas.restore();
    if (p1 < 1 && p2 == 0) {
      drawLabel(
        canvas,
        switch (tool) {
          SolidTool.tweezers => '镊子',
          SolidTool.spoon => '药匙',
          SolidTool.paper => '纸槽',
        },
        const Offset(1.32, 0.5),
        0.06,
      );
    }
    drawLabel(
      canvas,
      p2 > 0 ? '试管竖起（药品在管底）' : '试管横放',
      const Offset(0.62, 0.14),
      0.06,
    );
  }

  void _item(Canvas canvas, double s, {required bool onTool}) {
    if (tool == SolidTool.tweezers) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(0, s), width: 0.065, height: 0.045),
          const Radius.circular(0.01),
        ),
        Paint()..color = const Color(0xFF8E8E9A),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(0, s), width: 0.065, height: 0.045),
          const Radius.circular(0.01),
        ),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.007
          ..color = const Color(0xFF3F3F46),
      );
    } else {
      final p = Path()
        ..moveTo(-0.04, s + 0.02)
        ..quadraticBezierTo(0, s - 0.06, 0.04, s + 0.02)
        ..close();
      canvas.drawPath(p, Paint()..color = const Color(0xFFF1EEE6));
      canvas.drawPath(
        p,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.006
          ..color = const Color(0xFF9A948A),
      );
    }
  }

  void _tool(Canvas canvas, double s) {
    final paint = Paint()
      ..strokeWidth = 0.014
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFF7A7F86);
    switch (tool) {
      case SolidTool.tweezers:
        // 镊子：两臂在手柄处汇合，尖端夹住药块
        canvas.drawLine(Offset(-0.018, s), Offset(-0.03, s - 0.32), paint);
        canvas.drawLine(Offset(0.018, s), Offset(0.03, s - 0.32), paint);
      case SolidTool.spoon:
        // 药匙：细长柄，末端小勺
        canvas.drawLine(Offset(0, s - 0.01), Offset(0, s - 0.34), paint);
        canvas.drawArc(
          Rect.fromCenter(center: Offset(0, s), width: 0.07, height: 0.05),
          0,
          math.pi,
          true,
          Paint()..color = const Color(0xFF9AA0A8),
        );
      case SolidTool.paper:
        // 纸槽：对折的纸，半圆槽形
        final trough = Path()
          ..moveTo(-0.045, s + 0.02)
          ..lineTo(-0.045, s - 0.3)
          ..lineTo(0.045, s - 0.3)
          ..lineTo(0.045, s + 0.02)
          ..quadraticBezierTo(0, s + 0.05, -0.045, s + 0.02);
        canvas.drawPath(trough, Paint()..color = const Color(0xFFE9DFC6));
        canvas.drawPath(
          trough,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.008
            ..color = const Color(0xFFB5A67F),
        );
    }
  }

  @override
  bool shouldRepaint(SolidPainter old) => old.tool != tool || old.t != t;
}

String liquidCaption(double t) => t <= 0
    ? '示意图：瓶塞倒放在桌上，标签朝向手心，瓶口紧挨试管口'
    : t < 1
    ? '示意图：缓缓倒入，试管里的液体慢慢升高'
    : '示意图：倒到所需的量，立即盖紧瓶塞，瓶子放回原处，标签向外';

class LiquidPourFigure extends StatefulWidget {
  const LiquidPourFigure({super.key});

  @override
  State<LiquidPourFigure> createState() => _LiquidPourFigureState();
}

class _LiquidPourFigureState extends State<LiquidPourFigure> {
  double t = 0;

  @override
  Widget build(BuildContext context) {
    return Column(
      key: const Key('fig-dispense-liquid'),
      mainAxisSize: MainAxisSize.min,
      children: [
        FigurePanel(
          ratio: 1.9,
          caption: liquidCaption(t),
          child: CustomPaint(
            painter: PourPainter(t),
            child: const SizedBox.expand(),
          ),
        ),
        FigureSlider(
          label: '倒入',
          value: t,
          onChanged: (v) => setState(() => t = v),
        ),
      ],
    );
  }
}

class PourPainter extends CustomPainter {
  PourPainter(this.t);
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    _unitCanvas(canvas, size);
    // 试管：手里拿着，接近竖直、略向右倾，管口在 (0.8, 0.42)
    const mouth = Offset(0.78, 0.42);
    canvas.save();
    canvas.translate(mouth.dx, mouth.dy);
    canvas.rotate(0.1);
    _tube(canvas, fill: .1 + .35 * t);
    _hand(canvas);
    canvas.restore();
    // 瓶塞倒放在桌上（顶面朝下，宽的一头在下）
    final cork = Path()
      ..moveTo(0.42, 0.9)
      ..lineTo(0.56, 0.9)
      ..lineTo(0.54, 0.82)
      ..lineTo(0.44, 0.82)
      ..close();
    canvas.drawPath(cork, Paint()..color = const Color(0xFFC9A16A));
    drawLabel(canvas, '瓶塞倒放', const Offset(0.49, 0.76), 0.055);
    // 细口瓶：口紧挨试管口，向上倾斜
    canvas.save();
    canvas.translate(mouth.dx - 0.01, mouth.dy - 0.015);
    canvas.rotate(-2.25);
    final bottle = Path()
      ..moveTo(-0.025, 0)
      ..lineTo(-0.025, 0.1)
      ..quadraticBezierTo(-0.11, 0.14, -0.11, 0.22)
      ..lineTo(-0.11, 0.42)
      ..quadraticBezierTo(-0.11, 0.46, -0.07, 0.46)
      ..lineTo(0.07, 0.46)
      ..quadraticBezierTo(0.11, 0.46, 0.11, 0.42)
      ..lineTo(0.11, 0.22)
      ..quadraticBezierTo(0.11, 0.14, 0.025, 0.1)
      ..lineTo(0.025, 0)
      ..close();
    canvas.drawPath(bottle, Paint()..color = const Color(0xFFE5C07B));
    canvas.drawPath(
      bottle,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.01
        ..color = const Color(0xFF8A6B2E),
    );
    // 标签（红色小块）在朝向手心的一面，手盖在上面，只露出一条边
    canvas.drawRect(
      const Rect.fromLTWH(-0.11, 0.26, 0.05, 0.12),
      Paint()..color = const Color(0xFFD9381E),
    );
    canvas.restore();
    // 手：握在瓶身标签一侧（红色标签在手心里，只露一条边）
    canvas.drawOval(
      Rect.fromCenter(
        center: const Offset(1.1, 0.27),
        width: 0.2,
        height: 0.13,
      ),
      Paint()..color = const Color(0xFFF2C9A5),
    );
    drawLabel(canvas, '标签朝手心', const Offset(1.38, 0.2), 0.055);
    // 倒出的液体
    if (t > 0 && t < 1) {
      canvas.drawLine(
        Offset(mouth.dx + 0.01, mouth.dy - 0.01),
        Offset(mouth.dx + 0.02, mouth.dy + 0.12),
        Paint()
          ..strokeWidth = 0.012
          ..strokeCap = StrokeCap.round
          ..color = _liquid,
      );
    }
  }

  @override
  bool shouldRepaint(PourPainter old) => old.t != t;
}

enum DropperStage { draw, drip }

String dropperCaption(DropperStage s) => switch (s) {
  DropperStage.draw => '示意图：取液时，先捏紧胶帽排出空气，再伸入液体，松开吸液',
  DropperStage.drip => '示意图：滴加时，滴管竖直悬空在试管口上方，不伸进试管、不碰管壁',
};

class DropperFigure extends StatefulWidget {
  const DropperFigure({super.key});

  @override
  State<DropperFigure> createState() => _DropperFigureState();
}

class _DropperFigureState extends State<DropperFigure> {
  DropperStage st = DropperStage.draw;

  @override
  Widget build(BuildContext context) {
    return Column(
      key: const Key('fig-dispense-dropper'),
      mainAxisSize: MainAxisSize.min,
      children: [
        FigurePanel(
          ratio: 1.9,
          caption: dropperCaption(st),
          child: CustomPaint(
            painter: DropperPainter(st),
            child: const SizedBox.expand(),
          ),
        ),
        const SizedBox(height: 4),
        Wrap(
          spacing: 8,
          alignment: WrapAlignment.center,
          children: [
            ChoiceChip(
              label: const Text('取液'),
              selected: st == DropperStage.draw,
              onSelected: (_) => setState(() => st = DropperStage.draw),
            ),
            ChoiceChip(
              label: const Text('滴加'),
              selected: st == DropperStage.drip,
              onSelected: (_) => setState(() => st = DropperStage.drip),
            ),
          ],
        ),
      ],
    );
  }
}

class DropperPainter extends CustomPainter {
  DropperPainter(this.st);
  final DropperStage st;

  /// 胶头滴管：胶帽在上，玻璃管在下，[tip] 是尖端位置；[squeezed] 为捏紧的胶帽。
  void _dropper(
    Canvas canvas,
    Offset tip, {
    required bool squeezed,
    double fill = 0,
  }) {
    const len = 0.32;
    final top = tip - const Offset(0, len);
    final glass = Rect.fromLTRB(tip.dx - 0.016, top.dy, tip.dx + 0.016, tip.dy);
    canvas.drawRect(glass, Paint()..color = _glass.withValues(alpha: .9));
    if (fill > 0) {
      canvas.drawRect(
        Rect.fromLTRB(glass.left, tip.dy - fill * len, glass.right, tip.dy),
        Paint()..color = _liquid,
      );
    }
    canvas.drawRect(
      glass,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.008
        ..color = _edge,
    );
    final bulbW = squeezed ? 0.05 : 0.07;
    final bulbH = squeezed ? 0.07 : 0.1;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(tip.dx - bulbW / 2, top.dy - bulbH, bulbW, bulbH),
        const Radius.circular(0.03),
      ),
      Paint()..color = const Color(0xFF3F3F46),
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    _unitCanvas(canvas, size);
    if (st == DropperStage.draw) {
      // 细口瓶里有液体，滴管伸进去
      final b = Path()
        ..moveTo(0.78, 0.9)
        ..lineTo(0.78, 0.62)
        ..quadraticBezierTo(0.78, 0.55, 0.85, 0.53)
        ..lineTo(0.85, 0.47)
        ..lineTo(0.95, 0.47)
        ..lineTo(0.95, 0.53)
        ..quadraticBezierTo(1.02, 0.55, 1.02, 0.62)
        ..lineTo(1.02, 0.9)
        ..close();
      canvas.drawPath(
        Path()
          ..moveTo(0.785, 0.9)
          ..lineTo(0.785, 0.68)
          ..lineTo(1.015, 0.68)
          ..lineTo(1.015, 0.9)
          ..close(),
        Paint()..color = _liquid.withValues(alpha: .8),
      );
      canvas.drawPath(
        b,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.01
          ..color = _edge,
      );
      _dropper(canvas, const Offset(0.9, 0.82), squeezed: false, fill: .6);
      drawLabel(canvas, '先捏紧胶帽，再伸入液体', const Offset(0.9, 0.22), 0.055);
    } else {
      // 试管竖直放在桌上（架子省略），滴管悬在管口上方
      canvas.save();
      canvas.translate(0.95, 0.5);
      _tube(canvas, fill: .25);
      canvas.restore();
      _dropper(canvas, const Offset(0.95, 0.4), squeezed: true, fill: .3);
      canvas.drawCircle(
        const Offset(0.95, 0.46),
        0.013,
        Paint()..color = _liquid,
      );
      drawLabel(canvas, '悬空，不伸进管里', const Offset(1.36, 0.45), 0.055);
    }
  }

  @override
  bool shouldRepaint(DropperPainter old) => old.st != st;
}
