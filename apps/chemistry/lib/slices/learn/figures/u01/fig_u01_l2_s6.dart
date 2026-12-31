// u01.l2 第 6 屏：酒精灯的使用（课本 P25–P26，书页 18–19，图 1-17、1-18，已对照课本）。
// 课本：玻璃灯身是扁宽的梯形瓶，平底；灯颈有灯芯管，瓶内灯芯；灯帽钟罩形。
//   图 1-17 三步：盖着帽、取帽用火柴点燃（火柴从右上方约 30° 斜伸向灯芯）、用灯帽盖灭；
//   图 1-18 画了红叉的错误操作只有「用燃着的酒精灯引燃另一盏」。
//   「燃着时添酒精」「用嘴吹灭」课本只有文字，没有画图：这里仍画成叉号图，但标「课本只有文字」。
// 两条正确做法（对）与三条错误做法（叉），点选切换。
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
  LampCase.addAlcohol => '错：不能向燃着的酒精灯里添酒精（课本只有文字，图为示意）',
  LampCase.blow => '错：酒精灯不能用嘴吹灭，要用灯帽盖灭（课本只有文字，图为示意）',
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

  static const _glass = Color(0xFFB9D6E6);
  static const _edge = Color(0xFF55707F);
  static const _alcohol = Color(0xFF8FC7E8);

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
    // 灯的灯芯顶点位置（灯身在它下面 0.28 处着桌）
    switch (c) {
      case LampCase.match:
        const wick = Offset(0.8, 0.62);
        _lamp(canvas, wick, flame: false);
        _match(canvas, wick);
        drawLabel(canvas, '灯芯', Offset(wick.dx - 0.2, wick.dy - 0.02), 0.055);
        drawLabel(canvas, '玻璃灯身', Offset(wick.dx - 0.32, wick.dy + 0.2), 0.055);
      case LampCase.cap:
        const wick = Offset(0.8, 0.62);
        _lamp(canvas, wick, flame: true);
        _cap(canvas, const Offset(0.8, 0.3));
      case LampCase.otherLamp:
        const wickA = Offset(0.62, 0.62);
        _lamp(canvas, wickA, flame: true);
        // 另一盏灯拿在手里斜着，灯芯碰到这盏的火焰；酒精从灯口洒出
        canvas.save();
        canvas.translate(wickA.dx + 0.02, wickA.dy - 0.11);
        canvas.rotate(-2.1);
        canvas.scale(.8);
        _lamp(canvas, Offset.zero, flame: false);
        canvas.restore();
        _drip(canvas, Offset(wickA.dx + 0.1, wickA.dy - 0.05));
        drawLabel(canvas, '另一盏', const Offset(1.25, 0.2), 0.06);
      case LampCase.addAlcohol:
        const wick = Offset(0.8, 0.62);
        _lamp(canvas, wick, flame: true);
        _bottle(canvas, wick);
      case LampCase.blow:
        const wick = Offset(0.7, 0.62);
        _lamp(canvas, wick, flame: true, bent: true);
        _breath(canvas, wick);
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

  /// 画一盏酒精灯：[wick] 是灯芯顶端；灯身在下方（梯形扁瓶，平底），灯颈上有灯芯管。
  void _lamp(
    Canvas canvas,
    Offset wick, {
    required bool flame,
    bool bent = false,
  }) {
    final base = wick.dy + 0.28; // 桌面高度（相对本灯）
    final x = wick.dx;
    // 灯身：梯形，下宽上窄
    final b = Path()
      ..moveTo(x - 0.2, base)
      ..lineTo(x + 0.2, base)
      ..quadraticBezierTo(x + 0.21, base - 0.12, x + 0.07, base - 0.17)
      ..lineTo(x - 0.07, base - 0.17)
      ..quadraticBezierTo(x - 0.21, base - 0.12, x - 0.2, base)
      ..close();
    canvas.drawPath(b, Paint()..color = _glass.withValues(alpha: .85));
    // 瓶内酒精（下半）
    final liq = Path()
      ..moveTo(x - 0.19, base - 0.01)
      ..lineTo(x + 0.19, base - 0.01)
      ..lineTo(x + 0.15, base - 0.1)
      ..lineTo(x - 0.15, base - 0.1)
      ..close();
    canvas.drawPath(liq, Paint()..color = _alcohol.withValues(alpha: .8));
    canvas.drawPath(
      b,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.012
        ..strokeJoin = StrokeJoin.round
        ..color = _edge,
    );
    // 灯颈（短管）与灯芯管（金属）
    canvas.drawRect(
      Rect.fromLTRB(x - 0.04, base - 0.22, x + 0.04, base - 0.17),
      Paint()..color = _glass,
    );
    canvas.drawRect(
      Rect.fromLTRB(x - 0.045, wick.dy + 0.01, x + 0.045, base - 0.22),
      Paint()..color = const Color(0xFF8A8A8A),
    );
    // 灯芯
    canvas.drawLine(
      Offset(x, wick.dy + 0.02),
      wick,
      Paint()
        ..strokeWidth = 0.018
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFF3A3A3A),
    );
    if (flame) {
      final lean = bent ? -0.09 : 0.0;
      final f = Path()
        ..moveTo(x + lean * 2, wick.dy - 0.17)
        ..quadraticBezierTo(x + 0.07 + lean, wick.dy - 0.07, x + 0.03, wick.dy)
        ..lineTo(x - 0.03, wick.dy)
        ..quadraticBezierTo(
          x - 0.07 + lean,
          wick.dy - 0.07,
          x + lean * 2,
          wick.dy - 0.17,
        );
      canvas.drawPath(
        f,
        Paint()..color = const Color(0xFFFFB02E).withValues(alpha: .9),
      );
      canvas.drawPath(
        Path()
          ..moveTo(x + lean, wick.dy - 0.08)
          ..quadraticBezierTo(x + 0.025, wick.dy - 0.03, x, wick.dy)
          ..quadraticBezierTo(
            x - 0.025,
            wick.dy - 0.03,
            x + lean,
            wick.dy - 0.08,
          ),
        Paint()..color = const Color(0xFFFFE08A),
      );
    }
  }

  void _match(Canvas canvas, Offset wick) {
    // 课本图 1-17：火柴从右上方约 30° 斜伸向灯芯，火柴头点着灯芯
    final head = wick + const Offset(0.01, -0.01);
    final tail = head + const Offset(0.3, -0.17);
    canvas.drawLine(
      tail,
      head,
      Paint()
        ..strokeWidth = 0.018
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFFC89A5C),
    );
    canvas.drawCircle(head, 0.02, Paint()..color = const Color(0xFFD9381E));
    final f = Path()
      ..moveTo(head.dx, head.dy - 0.08)
      ..quadraticBezierTo(
        head.dx + 0.035,
        head.dy - 0.03,
        head.dx + 0.014,
        head.dy,
      )
      ..lineTo(head.dx - 0.014, head.dy)
      ..quadraticBezierTo(
        head.dx - 0.035,
        head.dy - 0.03,
        head.dx,
        head.dy - 0.08,
      );
    canvas.drawPath(f, Paint()..color = const Color(0xFFFFB02E));
    drawLabel(canvas, '火柴', tail + const Offset(0.1, -0.03), 0.06);
  }

  void _cap(Canvas canvas, Offset at) {
    // 灯帽：玻璃钟罩形，从上往下盖住灯芯管，旁边向下的箭头
    final cap = Path()
      ..moveTo(at.dx - 0.07, at.dy + 0.1)
      ..lineTo(at.dx - 0.05, at.dy - 0.05)
      ..quadraticBezierTo(at.dx, at.dy - 0.1, at.dx + 0.05, at.dy - 0.05)
      ..lineTo(at.dx + 0.07, at.dy + 0.1)
      ..close();
    canvas.drawPath(cap, Paint()..color = _glass.withValues(alpha: .9));
    canvas.drawPath(
      cap,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.01
        ..color = _edge,
    );
    final arrow = Paint()
      ..strokeWidth = 0.014
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFF3C5B6B);
    final ax = at.dx + 0.16;
    canvas.drawLine(Offset(ax, at.dy - 0.08), Offset(ax, at.dy + 0.1), arrow);
    canvas.drawLine(
      Offset(ax, at.dy + 0.1),
      Offset(ax - 0.03, at.dy + 0.06),
      arrow,
    );
    canvas.drawLine(
      Offset(ax, at.dy + 0.1),
      Offset(ax + 0.03, at.dy + 0.06),
      arrow,
    );
    drawLabel(canvas, '灯帽', Offset(at.dx - 0.18, at.dy + 0.02), 0.06);
  }

  void _drip(Canvas canvas, Offset from) {
    for (var i = 0; i < 3; i++) {
      canvas.drawCircle(
        from + Offset(0.03 * i, 0.04 * i),
        0.012,
        Paint()..color = _alcohol,
      );
    }
  }

  void _bottle(Canvas canvas, Offset wick) {
    // 细口瓶斜着，酒精从瓶口流向燃着的灯口（错误做法）
    canvas.save();
    canvas.translate(wick.dx + 0.3, wick.dy - 0.3);
    canvas.rotate(0.9);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-0.07, 0.04, 0.14, 0.2),
        const Radius.circular(0.03),
      ),
      Paint()..color = const Color(0xFFE5C07B),
    );
    canvas.drawRect(
      const Rect.fromLTWH(-0.03, -0.02, 0.06, 0.07),
      Paint()..color = const Color(0xFFE5C07B),
    );
    canvas.restore();
    canvas.drawLine(
      Offset(wick.dx + 0.2, wick.dy - 0.27),
      Offset(wick.dx + 0.03, wick.dy - 0.03),
      Paint()
        ..strokeWidth = 0.014
        ..color = _alcohol,
    );
    drawLabel(canvas, '酒精', Offset(wick.dx + 0.5, wick.dy - 0.18), 0.06);
  }

  void _breath(Canvas canvas, Offset wick) {
    // 嘴在右边，几道气流吹向火焰
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(wick.dx + 0.55, wick.dy - 0.1),
        width: 0.12,
        height: 0.09,
      ),
      Paint()..color = const Color(0xFFE9A0A0),
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(wick.dx + 0.55, wick.dy - 0.1),
        width: 0.05,
        height: 0.035,
      ),
      Paint()..color = const Color(0xFF8A2A2A),
    );
    for (var i = 0; i < 3; i++) {
      final y = wick.dy - 0.16 + i * 0.05;
      canvas.drawLine(
        Offset(wick.dx + 0.47, y),
        Offset(wick.dx + 0.15, y + 0.03),
        Paint()
          ..strokeWidth = 0.008
          ..color = const Color(0xFF6B8794),
      );
    }
    drawLabel(canvas, '嘴', Offset(wick.dx + 0.55, wick.dy - 0.2), 0.06);
  }

  @override
  bool shouldRepaint(LampPainter old) => old.c != c;
}
