// 灭火的原理（课本 P168，书页 161）：破坏燃烧三个条件中的任意一个。
// 三种办法：清除或隔离可燃物、隔绝氧气（空气）、使温度降到着火点以下。
import 'package:material_ui/material_ui.dart';

import '../draw_kit_u4_7.dart';
import '../figure_kit.dart';

const List<String> kExtLabels = ['点燃的蜡烛', '清除可燃物', '隔绝氧气', '降到着火点以下'];
const List<String> kExtNotes = [
  '蜡烛在燃烧：可燃物、氧气、温度三个条件都满足。',
  '把蜡烛的烛芯（可燃物）移走或隔离，火就灭了，例如移走燃气、开辟隔离带。',
  '用烧杯或湿布盖住火焰，隔绝氧气（空气），火就灭了，例如盖锅盖、用灭火毯。',
  '往火上浇水，使温度降到可燃物的着火点以下，火就灭了。着火点是物质的性质，不能随意降低。',
];

class ExtinguishFigure extends StatefulWidget {
  const ExtinguishFigure({super.key, this.initial = 0});

  final int initial;

  @override
  State<ExtinguishFigure> createState() => _ExtinguishFigureState();
}

class _ExtinguishFigureState extends State<ExtinguishFigure> with SingleTickerProviderStateMixin {
  late int _m = widget.initial;
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      FigurePanel(
        caption: '示意图：破坏三个条件中的任何一个，都能灭火',
        child: AnimatedBuilder(
          animation: _c,
          builder: (_, _) => CustomPaint(size: Size.infinite, painter: _ExtPainter(_m, _c.value)),
        ),
      ),
      const SizedBox(height: 6),
      FigureChips(
        keyPrefix: 'ext-m',
        labels: kExtLabels,
        selected: _m,
        onSelected: (i) => setState(() => _m = i),
      ),
      FigureNote(kExtNotes[_m]),
    ],
  );
}

class _ExtPainter extends CustomPainter {
  _ExtPainter(this.m, this.t);
  final int m;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w * .5;
    final baseY = h * .86;
    canvas.drawRect(Rect.fromLTWH(cx - w * .3, baseY, w * .6, h * .03), fillP(const Color(0xFFB9A98C)));
    // 蜡烛：清除可燃物时烛身被移走（只剩虚线轮廓）
    final cand = Rect.fromCenter(center: Offset(cx, baseY - h * .17), width: w * .08, height: h * .34);
    if (m == 1) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(cand.translate(w * .22, 0), const Radius.circular(3)),
        fillP(const Color(0xFFF4E9C8)),
      );
      drawLabel(canvas, '蜡烛被移走', Offset(cx + w * .22, baseY - h * .4), size: h * .05, color: kAccent);
      drawLabel(canvas, '没有可燃物', Offset(cx, baseY - h * .15), size: h * .05, color: kInk);
    } else {
      canvas.drawRRect(RRect.fromRectAndRadius(cand, const Radius.circular(3)), fillP(const Color(0xFFF4E9C8)));
      canvas.drawLine(Offset(cx, cand.top), Offset(cx, cand.top - h * .04), strokeP(kInk, 2));
    }
    final flameOn = m == 0;
    if (flameOn) {
      final b = Offset(cx, cand.top - h * .04);
      final k = 1 + .1 * t;
      final sz = h * .075;
      canvas.drawPath(
        Path()
          ..moveTo(b.dx - sz * .5, b.dy)
          ..quadraticBezierTo(b.dx - sz * .6, b.dy - sz, b.dx, b.dy - sz * 1.8 * k)
          ..quadraticBezierTo(b.dx + sz * .6, b.dy - sz, b.dx + sz * .5, b.dy)
          ..close(),
        fillP(const Color(0xFFFFA726)),
      );
    }
    if (m == 2) {
      // 烧杯倒扣罩住
      final jar = Rect.fromLTWH(cx - w * .13, baseY - h * .62, w * .26, h * .62);
      canvas.drawRect(jar, fillP(const Color(0x22A9D8F2)));
      canvas.drawPath(
        Path()
          ..moveTo(jar.left, jar.bottom)
          ..lineTo(jar.left, jar.top)
          ..lineTo(jar.right, jar.top)
          ..lineTo(jar.right, jar.bottom),
        strokeP(kGlass, 2.5),
      );
      drawLabel(canvas, '氧气被耗尽，火焰熄灭', Offset(cx, jar.top - h * .07), size: h * .05, color: kAccent);
    }
    if (m == 3) {
      for (var i = 0; i < 5; i++) {
        final x = cx + (i - 2) * w * .05;
        final y = baseY - h * (.7 - ((t + i * .2) % 1) * .4);
        canvas.drawOval(Rect.fromCenter(center: Offset(x, y), width: 7, height: 11), fillP(kWater));
      }
      drawLabel(canvas, '温度降到着火点以下', Offset(cx, h * .1), size: h * .05, color: kAccent);
    }
    drawLabel(canvas, flameOn ? '燃烧中' : '火已熄灭', Offset(w * .08, h * .08), size: h * .06, bold: true, anchor: -1,
        color: flameOn ? kAccent : kInk);
  }

  @override
  bool shouldRepaint(_ExtPainter o) => o.m != m || o.t != t;
}
