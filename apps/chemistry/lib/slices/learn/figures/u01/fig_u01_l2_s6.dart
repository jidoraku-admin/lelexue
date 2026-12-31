// u01.l2 第 6 屏：酒精灯的使用（课本 P25 附近「加热」，书页 18 附近，页码待核）。
// 以本课讲解为准：用火柴点燃，不用另一盏灯去引燃；不向燃着的灯里添酒精；用灯帽盖灭，不能吹灭。
// 三条正确做法（对）与三条错误做法（叉），点选切换。
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../atom_draw.dart';
import '../figure_kit.dart';

enum LampCase { match, cap, otherLamp, addAlcohol, blow }

bool lampIsRight(LampCase c) => c == LampCase.match || c == LampCase.cap;

String lampLabel(LampCase c) => switch (c) {
  LampCase.match => '用火柴点燃',
  LampCase.cap => '用灯帽盖灭',
  LampCase.otherLamp => '用另一盏灯引燃',
  LampCase.addAlcohol => '灯燃着时添酒精',
  LampCase.blow => '用嘴吹灭',
};

String lampCaption(LampCase c) => switch (c) {
  LampCase.match => '对：用火柴点燃酒精灯',
  LampCase.cap => '对：熄灭时用灯帽盖灭',
  LampCase.otherLamp => '错：不能用燃着的酒精灯去引燃另一盏，酒精会洒出着火',
  LampCase.addAlcohol => '错：不能向燃着的酒精灯里添酒精',
  LampCase.blow => '错：酒精灯不能用嘴吹灭，要用灯帽盖灭',
};

class AlcoholLampFigure extends StatefulWidget {
  const AlcoholLampFigure({super.key});

  @override
  State<AlcoholLampFigure> createState() => _AlcoholLampFigureState();
}

class _AlcoholLampFigureState extends State<AlcoholLampFigure> {
  LampCase c = LampCase.match;

  @override
  Widget build(BuildContext context) {
    return Column(
      key: const Key('fig-alcohol-lamp'),
      mainAxisSize: MainAxisSize.min,
      children: [
        FigurePanel(
          ratio: 1.9,
          caption: '示意图：${lampCaption(c)}',
          child: CustomPaint(
            painter: LampPainter(c),
            child: const SizedBox.expand(),
          ),
        ),
        const SizedBox(height: 4),
        Wrap(
          spacing: 8,
          runSpacing: 0,
          alignment: WrapAlignment.center,
          children: [
            for (final v in LampCase.values)
              ChoiceChip(
                label: Text('${lampIsRight(v) ? '✓' : '✗'} ${lampLabel(v)}'),
                selected: c == v,
                onSelected: (_) => setState(() => c = v),
              ),
          ],
        ),
      ],
    );
  }
}

class LampPainter extends CustomPainter {
  LampPainter(this.c);
  final LampCase c;

  @override
  void paint(Canvas canvas, Size size) {
    final s = math.min(size.height, size.width / 1.9);
    canvas.translate((size.width - 1.9 * s) / 2, (size.height - s) / 2);
    canvas.scale(s);
    // 桌面
    canvas.drawRect(
      const Rect.fromLTWH(0.2, 0.9, 1.5, 0.014),
      Paint()..color = const Color(0xFF9AA8B0),
    );
    final lit = c != LampCase.match && c != LampCase.cap;
    final lampAt = const Offset(0.8, 0.9);
    _lamp(canvas, lampAt, flame: lit);
    switch (c) {
      case LampCase.match:
        _match(canvas, const Offset(0.8, 0.52));
      case LampCase.cap:
        _cap(canvas, const Offset(0.8, 0.45), lowering: true);
      case LampCase.otherLamp:
        _tiltedLamp(canvas);
      case LampCase.addAlcohol:
        _bottle(canvas);
      case LampCase.blow:
        _breath(canvas);
    }
    // 对错标记
    final right = lampIsRight(c);
    drawLabel(
      canvas,
      right ? '✓' : '✗',
      const Offset(1.58, 0.2),
      0.2,
      weight: FontWeight.w700,
      color: right ? const Color(0xFF2E9E57) : const Color(0xFFD9381E),
    );
  }

  void _lamp(Canvas canvas, Offset base, {required bool flame}) {
    // 灯身：圆肚玻璃瓶
    final body = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: base - const Offset(0, 0.12),
        width: 0.34,
        height: 0.22,
      ),
      const Radius.circular(0.1),
    );
    canvas.drawRRect(
      body,
      Paint()..color = const Color(0xFFB9D6E6).withValues(alpha: .9),
    );
    // 酒精
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: base - const Offset(0, 0.085),
          width: 0.3,
          height: 0.13,
        ),
        const Radius.circular(0.07),
      ),
      Paint()..color = const Color(0xFF8FC7E8).withValues(alpha: .8),
    );
    canvas.drawRRect(
      body,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.012
        ..color = const Color(0xFF55707F),
    );
    // 灯颈与灯芯
    canvas.drawRect(
      Rect.fromCenter(
        center: base - const Offset(0, 0.26),
        width: 0.1,
        height: 0.06,
      ),
      Paint()..color = const Color(0xFF8A8A8A),
    );
    canvas.drawLine(
      base - const Offset(0, 0.29),
      base - const Offset(0, 0.33),
      Paint()
        ..strokeWidth = 0.016
        ..color = const Color(0xFF3A3A3A),
    );
    if (flame) {
      final t = base - const Offset(0, 0.33);
      final f = Path()
        ..moveTo(t.dx, t.dy - 0.17)
        ..quadraticBezierTo(t.dx + 0.07, t.dy - 0.07, t.dx + 0.03, t.dy)
        ..lineTo(t.dx - 0.03, t.dy)
        ..quadraticBezierTo(t.dx - 0.07, t.dy - 0.07, t.dx, t.dy - 0.17);
      canvas.drawPath(
        f,
        Paint()..color = const Color(0xFFFFB02E).withValues(alpha: .9),
      );
    }
  }

  void _match(Canvas canvas, Offset head) {
    // 火柴：斜着靠近灯芯，火柴头有小火苗
    final tail = head + const Offset(-0.22, -0.12);
    canvas.drawLine(
      tail,
      head,
      Paint()
        ..strokeWidth = 0.018
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFFC89A5C),
    );
    canvas.drawCircle(head, 0.018, Paint()..color = const Color(0xFFD9381E));
    final f = Path()
      ..moveTo(head.dx, head.dy - 0.07)
      ..quadraticBezierTo(
        head.dx + 0.03,
        head.dy - 0.03,
        head.dx + 0.012,
        head.dy,
      )
      ..lineTo(head.dx - 0.012, head.dy)
      ..quadraticBezierTo(
        head.dx - 0.03,
        head.dy - 0.03,
        head.dx,
        head.dy - 0.07,
      );
    canvas.drawPath(f, Paint()..color = const Color(0xFFFFB02E));
    drawLabel(canvas, '火柴', Offset(head.dx - 0.34, head.dy - 0.2), 0.06);
  }

  void _cap(Canvas canvas, Offset at, {required bool lowering}) {
    final cap = Path()
      ..moveTo(at.dx - 0.07, at.dy + 0.06)
      ..lineTo(at.dx - 0.045, at.dy - 0.06)
      ..lineTo(at.dx + 0.045, at.dy - 0.06)
      ..lineTo(at.dx + 0.07, at.dy + 0.06)
      ..close();
    canvas.drawPath(cap, Paint()..color = const Color(0xFFBFD3DD));
    canvas.drawPath(
      cap,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.01
        ..color = const Color(0xFF55707F),
    );
    // 向下的箭头：盖上去
    canvas.drawLine(
      at - const Offset(0, 0.13),
      at - const Offset(0, 0.08),
      Paint()
        ..strokeWidth = 0.012
        ..color = const Color(0xFF3C5B6B),
    );
    drawLabel(canvas, '灯帽', Offset(at.dx + 0.2, at.dy), 0.06);
  }

  void _tiltedLamp(Canvas canvas) {
    // 另一盏灯斜着，灯口靠到燃着的灯火焰上
    canvas.save();
    canvas.translate(0.78, 0.29);
    canvas.rotate(0.9);
    _lamp(canvas, const Offset(0.0, 0.0), flame: false);
    canvas.restore();
    drawLabel(canvas, '另一盏', const Offset(1.2, 0.35), 0.06);
  }

  void _bottle(Canvas canvas) {
    // 从上面往燃着的灯里倒酒精：酒精壶斜着，酒精流下
    canvas.save();
    canvas.translate(0.98, 0.18);
    canvas.rotate(-0.7);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-0.07, 0, 0.14, 0.22),
        const Radius.circular(0.03),
      ),
      Paint()..color = const Color(0xFFE5C07B),
    );
    canvas.restore();
    canvas.drawLine(
      const Offset(0.86, 0.3),
      const Offset(0.8, 0.42),
      Paint()
        ..strokeWidth = 0.014
        ..color = const Color(0xFF8FC7E8),
    );
    drawLabel(canvas, '酒精', const Offset(1.16, 0.3), 0.06);
  }

  void _breath(Canvas canvas) {
    // 嘴吹气：几条气流线指向火焰
    for (var i = 0; i < 3; i++) {
      final y = 0.40 + i * 0.045;
      canvas.drawLine(
        Offset(1.2, y),
        Offset(0.9, y),
        Paint()
          ..strokeWidth = 0.008
          ..color = const Color(0xFF6B8794),
      );
    }
    drawLabel(canvas, '吹气', const Offset(1.3, 0.3), 0.06);
  }

  @override
  bool shouldRepaint(LampPainter old) => old.c != c;
}
