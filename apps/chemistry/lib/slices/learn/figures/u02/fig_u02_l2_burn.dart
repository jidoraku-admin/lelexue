// u02.l2 第 3、5 屏：木炭、硫、铁丝在空气和氧气中燃烧的对比。
// 课本依据（P45–P47，书页 38–40；P60 书页 53）：氧气浓度越高燃烧越剧烈。
//   木炭：空气里红热，氧气里发出白光；硫：空气里微弱的淡蓝色火焰，氧气里明亮的蓝紫色火焰，
//   生成有刺激性气味的二氧化硫；铁丝：空气里只红热不燃烧，氧气里火星四射，生成黑色固体，瓶底放少量水。
// 对照课本（2026-12-31，图 2-19、2-20）：木炭用坩埚钳夹着从瓶口慢慢插入，瓶里不放水，燃烧后倒澄清石灰水检验；
//   铁丝绕成螺旋，下端系一根火柴，瓶底留少量水；硫瓶底的水课本没有写明，这里画少量水，不写成碱液。
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../atom_draw.dart';
import '../figure_kit.dart';

enum BurnSubstance { charcoal, sulfur, iron }

/// 一种物质在某种环境里的现象（文字与画面共用）。
String burnPhenomenon(BurnSubstance s, bool oxygen) => switch ((s, oxygen)) {
  (BurnSubstance.charcoal, false) => '红热，没有火焰',
  (BurnSubstance.charcoal, true) => '发出白光，放出热量',
  (BurnSubstance.sulfur, false) => '微弱的淡蓝色火焰',
  (BurnSubstance.sulfur, true) => '明亮的蓝紫色火焰，有刺激性气味',
  (BurnSubstance.iron, false) => '只红热，不能燃烧',
  (BurnSubstance.iron, true) => '火星四射，生成黑色固体',
};

String burnName(BurnSubstance s) => switch (s) {
  BurnSubstance.charcoal => '木炭',
  BurnSubstance.sulfur => '硫',
  BurnSubstance.iron => '铁丝',
};

class BurnCompareFigure extends StatefulWidget {
  const BurnCompareFigure({super.key, this.initial = BurnSubstance.sulfur});
  final BurnSubstance initial;

  @override
  State<BurnCompareFigure> createState() => _BurnCompareFigureState();
}

class _BurnCompareFigureState extends State<BurnCompareFigure> {
  late BurnSubstance sub = widget.initial;
  bool oxygen = false;
  bool lime = false; // 木炭燃烧后倒入澄清石灰水

  bool get limeShown => lime && sub == BurnSubstance.charcoal && oxygen;

  @override
  Widget build(BuildContext context) {
    return Column(
      key: const Key('fig-burn-compare'),
      mainAxisSize: MainAxisSize.min,
      children: [
        FigurePanel(
          ratio: 1.9,
          caption: limeShown
              ? '示意图：木炭燃烧后，向瓶里倒入澄清石灰水，振荡，石灰水变浑浊，说明生成了二氧化碳'
              : '示意图：${burnName(sub)}在${oxygen ? '氧气' : '空气'}里：'
                    '${burnPhenomenon(sub, oxygen)}',
          child: CustomPaint(
            painter: BurnPainter(sub, oxygen, lime: limeShown),
            child: const SizedBox.expand(),
          ),
        ),
        const SizedBox(height: 4),
        Wrap(
          spacing: 8,
          alignment: WrapAlignment.center,
          children: [
            for (final s in BurnSubstance.values)
              ChoiceChip(
                label: Text(burnName(s)),
                selected: sub == s,
                onSelected: (_) => setState(() {
                  sub = s;
                  lime = false;
                }),
              ),
            for (final o in [false, true])
              ChoiceChip(
                label: Text(o ? '氧气' : '空气'),
                selected: oxygen == o,
                onSelected: (_) => setState(() {
                  oxygen = o;
                  lime = false;
                }),
              ),
            if (sub == BurnSubstance.charcoal && oxygen)
              ChoiceChip(
                label: const Text('倒石灰水'),
                selected: lime,
                onSelected: (v) => setState(() => lime = v),
              ),
          ],
        ),
      ],
    );
  }
}

class BurnPainter extends CustomPainter {
  BurnPainter(this.sub, this.oxygen, {this.lime = false});
  final BurnSubstance sub;
  final bool oxygen;
  final bool lime;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w * .5;
    final jarW = h * .62;
    final jarTop = h * .1;
    final jarBottom = h * .9;
    final jar = Rect.fromLTRB(cx - jarW / 2, jarTop, cx + jarW / 2, jarBottom);
    // 瓶内气体：氧气略带淡蓝，空气更淡
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        jar,
        bottomLeft: const Radius.circular(14),
        bottomRight: const Radius.circular(14),
      ),
      Paint()
        ..color = (oxygen ? const Color(0xFFBFE3F5) : const Color(0xFFE8F4FA))
            .withValues(alpha: .6),
    );
    // 硫、铁丝实验：瓶底放少量水
    if (sub != BurnSubstance.charcoal) {
      canvas.drawRect(
        Rect.fromLTRB(
          jar.left + 2,
          jarBottom - h * .09,
          jar.right - 2,
          jarBottom - 2,
        ),
        Paint()..color = const Color(0xFF6FB6E8).withValues(alpha: .7),
      );
    }
    if (lime) {
      // 澄清石灰水倒入后变浑浊（乳白色），木炭瓶里原本没有水
      canvas.drawRect(
        Rect.fromLTRB(
          jar.left + 2,
          jarBottom - h * .16,
          jar.right - 2,
          jarBottom - 2,
        ),
        Paint()..color = const Color(0xFFF1EEE6).withValues(alpha: .92),
      );
      drawLabel(
        canvas,
        '石灰水变浑浊',
        Offset(jar.right + h * .3, jarBottom - h * .1),
        13,
        color: const Color(0xFF6B5B3A),
      );
    }
    if (sub != BurnSubstance.charcoal) {
      drawLabel(
        canvas,
        '少量水',
        Offset(jar.right + h * .2, jarBottom - h * .05),
        13,
        color: const Color(0xFF2870B0),
      );
    }
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        jar,
        bottomLeft: const Radius.circular(14),
        bottomRight: const Radius.circular(14),
      ),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..color = const Color(0xFF55707F),
    );
    drawLabel(
      canvas,
      oxygen ? '氧气' : '空气',
      Offset(jar.left - h * .16, jarTop + 14),
      15,
      weight: FontWeight.w700,
      color: const Color(0xFF3C5B6B),
    );
    // 燃烧匙（木炭、硫）或铁丝，从瓶口伸入
    final holdY = h * .56;
    final stick = Paint()
      ..color = const Color(0xFF6B6B6B)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    final top = Offset(cx, 0);
    if (sub == BurnSubstance.iron) {
      final wire = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFF555555);
      // 铁丝：上端一段直丝，下面绕成螺旋，下端系一根火柴
      canvas.drawLine(Offset(cx, 2), Offset(cx, h * .3), wire);
      for (var i = 0; i < 5; i++) {
        final y = h * .3 + i * h * .045;
        canvas.drawArc(
          Rect.fromCenter(
            center: Offset(cx, y),
            width: h * .09,
            height: h * .05,
          ),
          0,
          math.pi * 2,
          false,
          wire,
        );
      }
      final matchTop = h * .3 + 4 * h * .045 + h * .025;
      final matchBottom = matchTop + h * .1;
      canvas.drawLine(
        Offset(cx, matchTop),
        Offset(cx, matchBottom),
        Paint()
          ..color = const Color(0xFFC89A5A)
          ..strokeWidth = 4
          ..strokeCap = StrokeCap.round,
      );
      // 火柴头（深红）；快燃尽的火柴留一小朵火苗
      canvas.drawCircle(
        Offset(cx, matchBottom),
        4,
        Paint()..color = const Color(0xFFB02A1E),
      );
      canvas.drawCircle(
        Offset(cx, matchBottom + 5),
        3.5,
        Paint()..color = const Color(0xFFFFA52E),
      );
      canvas.drawLine(
        Offset(cx + 8, matchBottom - 2),
        Offset(cx + h * .38, matchBottom - 2),
        Paint()
          ..color = const Color(0x88607080)
          ..strokeWidth = 1,
      );
      drawLabel(
        canvas,
        '火柴',
        Offset(cx + h * .45, matchBottom - 2),
        12,
        color: const Color(0xFF6B4A1E),
      );
      _ironEffect(canvas, Offset(cx, matchBottom + 4), h);
    } else if (sub == BurnSubstance.charcoal) {
      // 坩埚钳夹着木炭，从瓶口往下伸入
      final item = Offset(cx, holdY - 4);
      canvas.drawLine(Offset(cx - 9, 0), Offset(cx - 3, item.dy - 6), stick);
      canvas.drawLine(Offset(cx + 9, 0), Offset(cx + 3, item.dy - 6), stick);
      canvas.drawLine(
        Offset(cx + 8, h * .06),
        Offset(cx + h * .38, h * .06),
        Paint()
          ..color = const Color(0x88607080)
          ..strokeWidth = 1,
      );
      drawLabel(
        canvas,
        '坩埚钳',
        Offset(cx + h * .45, h * .06),
        12,
        color: const Color(0xFF4A4A4A),
      );
      _charcoal(canvas, item, h);
    } else {
      canvas.drawLine(top, Offset(cx, holdY), stick);
      canvas.drawLine(Offset(cx - 14, holdY), Offset(cx + 14, holdY), stick);
      canvas.drawArc(
        Rect.fromCenter(center: Offset(cx, holdY), width: 30, height: 20),
        0,
        math.pi,
        true,
        Paint()..color = const Color(0xFF8A8A8A),
      );
      _sulfur(canvas, Offset(cx, holdY - 4), h);
    }
  }

  void _charcoal(Canvas canvas, Offset p, double h) {
    final glow = oxygen ? const Color(0xFFFFFBE0) : const Color(0xFFE5502B);
    if (oxygen) {
      for (var i = 0; i < 12; i++) {
        final a = i * math.pi / 6;
        canvas.drawLine(
          p + Offset(math.cos(a), math.sin(a)) * (h * .06),
          p + Offset(math.cos(a), math.sin(a)) * (h * .16),
          Paint()
            ..color = const Color(0xFFFFF3A0)
            ..strokeWidth = 3
            ..strokeCap = StrokeCap.round,
        );
      }
      canvas.drawCircle(
        p,
        h * .09,
        Paint()..color = glow.withValues(alpha: .9),
      );
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: p, width: h * .09, height: h * .06),
        const Radius.circular(4),
      ),
      Paint()
        ..color = oxygen ? const Color(0xFFFF8A1E) : const Color(0xFFD9381E),
    );
  }

  void _sulfur(Canvas canvas, Offset p, double h) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: p + const Offset(0, 2),
          width: h * .08,
          height: h * .04,
        ),
        const Radius.circular(3),
      ),
      Paint()..color = const Color(0xFFF2D43B),
    );
    final big = oxygen;
    final fh = big ? h * .3 : h * .1;
    final fw = big ? h * .14 : h * .05;
    final color = big ? const Color(0xFF3F4FE0) : const Color(0xFF7FC3F0);
    final path = Path()
      ..moveTo(p.dx, p.dy - fh)
      ..quadraticBezierTo(p.dx + fw, p.dy - fh * .35, p.dx + fw * .6, p.dy)
      ..lineTo(p.dx - fw * .6, p.dy)
      ..quadraticBezierTo(p.dx - fw, p.dy - fh * .35, p.dx, p.dy - fh);
    canvas.drawPath(path, Paint()..color = color.withValues(alpha: .85));
    if (big) {
      final inner = Path()
        ..moveTo(p.dx, p.dy - fh * .6)
        ..quadraticBezierTo(p.dx + fw * .5, p.dy - fh * .2, p.dx, p.dy)
        ..quadraticBezierTo(
          p.dx - fw * .5,
          p.dy - fh * .2,
          p.dx,
          p.dy - fh * .6,
        );
      canvas.drawPath(
        inner,
        Paint()..color = const Color(0xFFB9A2FF).withValues(alpha: .9),
      );
    }
  }

  void _ironEffect(Canvas canvas, Offset p, double h) {
    if (!oxygen) {
      // 空气里：铁丝下端红热
      canvas.drawCircle(
        p + Offset(0, h * .02),
        6,
        Paint()..color = const Color(0xFFE5502B),
      );
      return;
    }
    final rnd = math.Random(7);
    for (var i = 0; i < 14; i++) {
      final a = rnd.nextDouble() * 2 * math.pi;
      final r1 = h * (.04 + rnd.nextDouble() * .03);
      final r2 = r1 + h * (.07 + rnd.nextDouble() * .06);
      canvas.drawLine(
        p + Offset(math.cos(a), math.sin(a)) * r1,
        p + Offset(math.cos(a), math.sin(a)) * r2,
        Paint()
          ..color = const Color(0xFFFFB02E)
          ..strokeWidth = 2.5
          ..strokeCap = StrokeCap.round,
      );
    }
    canvas.drawCircle(p, h * .05, Paint()..color = const Color(0xFFFFE08A));
    // 掉在瓶底的黑色固体
    for (var i = 0; i < 3; i++) {
      canvas.drawCircle(
        Offset(p.dx + (i - 1) * 14, h * .86),
        5,
        Paint()..color = const Color(0xFF222222),
      );
    }
    drawLabel(
      canvas,
      '黑色固体',
      Offset(p.dx + h * .5, h * .72),
      13,
      color: const Color(0xFF222222),
    );
  }

  @override
  bool shouldRepaint(BurnPainter old) =>
      old.sub != sub || old.oxygen != oxygen || old.lime != lime;
}
