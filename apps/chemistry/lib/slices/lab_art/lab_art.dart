import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// 化学仪器的矢量示意画（只用 CustomPaint，无图片资源）。
/// 供安全讲解、查错装置图、附录仪器小游戏共用；画的是教材常见形状的示意，不是比例图。

/// 能画出的仪器。
enum LabInstrument {
  tube,
  beaker,
  cylinder,
  gasJar,
  dropperBottle,
  dropper,
  stand,
  funnel,
  flask,
  lamp,
}

/// 仪器自然宽高比（宽 / 高），用于在给定矩形里居中等比摆放。
const Map<LabInstrument, double> labAspect = {
  LabInstrument.tube: 0.26,
  LabInstrument.beaker: 0.85,
  LabInstrument.cylinder: 0.36,
  LabInstrument.gasJar: 0.58,
  LabInstrument.dropperBottle: 0.62,
  LabInstrument.dropper: 0.24,
  LabInstrument.stand: 0.8,
  LabInstrument.funnel: 0.78,
  LabInstrument.flask: 0.8,
  LabInstrument.lamp: 0.8,
};

const Color labInk = Color(0xFF2E3A59);
const Color labGlass = Color(0x55BFE3FF);
const Color labWater = Color(0xFF6CC6F0);
const Color labMetal = Color(0xFF8A94A8);
const Color labFlame = Color(0xFFFF8A3D);
const Color labGood = Color(0xFF23A055);
const Color labBad = Color(0xFFD64545);

Paint _fill(Color c) => Paint()..color = c;

Paint _line(double w, [Color c = labInk]) => Paint()
  ..color = c
  ..style = PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

/// 把 [r] 按 [aspect] 缩成居中的矩形。
Rect labFit(Rect r, double aspect) {
  var w = r.width;
  var h = w / aspect;
  if (h > r.height) {
    h = r.height;
    w = h * aspect;
  }
  return Rect.fromCenter(center: r.center, width: w, height: h);
}

void _glassBody(
  Canvas c,
  Path body,
  Rect box,
  double sw, {
  Color? liquid,
  double fill = 0.5,
}) {
  c.drawPath(body, _fill(labGlass));
  if (liquid != null && fill > 0) {
    c.save();
    c.clipPath(body);
    final top = box.bottom - box.height * fill;
    c.drawRect(
      Rect.fromLTRB(box.left - 4, top, box.right + 4, box.bottom + 4),
      _fill(liquid.withValues(alpha: 0.85)),
    );
    c.drawLine(Offset(box.left, top), Offset(box.right, top), _line(sw * .8));
    c.restore();
  }
  c.drawPath(body, _line(sw));
}

/// 在 [area] 内画一件仪器。[fill] 为液面高度占比（0～1），[flame] 仅酒精灯用。
void paintInstrument(
  Canvas c,
  LabInstrument kind,
  Rect area, {
  Color? liquid,
  double fill = 0.5,
  bool flame = false,
  bool paper = false,
}) {
  final r = labFit(area, labAspect[kind]!);
  final sw = math.max(1.6, r.shortestSide * 0.045);
  switch (kind) {
    case LabInstrument.tube:
      final rad = r.width / 2;
      final body = Path()
        ..moveTo(r.left, r.top)
        ..lineTo(r.left, r.bottom - rad)
        ..arcTo(
          Rect.fromLTWH(r.left, r.bottom - 2 * rad, 2 * rad, 2 * rad),
          math.pi,
          -math.pi,
          false,
        )
        ..lineTo(r.right, r.top);
      _glassBody(c, body, r, sw, liquid: liquid, fill: fill);
      c.drawLine(
        Offset(r.left - sw * 1.5, r.top),
        Offset(r.right + sw * 1.5, r.top),
        _line(sw),
      );
    case LabInstrument.beaker:
      final body = Path()
        ..moveTo(r.left, r.top)
        ..lineTo(r.left + r.width * .04, r.bottom - r.width * .08)
        ..quadraticBezierTo(
          r.left + r.width * .05,
          r.bottom,
          r.left + r.width * .14,
          r.bottom,
        )
        ..lineTo(r.right - r.width * .14, r.bottom)
        ..quadraticBezierTo(
          r.right - r.width * .05,
          r.bottom,
          r.right - r.width * .04,
          r.bottom - r.width * .08,
        )
        ..lineTo(r.right, r.top);
      _glassBody(c, body, r, sw, liquid: liquid, fill: fill);
      c.drawLine(
        Offset(r.left - sw, r.top),
        Offset(r.left + r.width * .12, r.top - sw),
        _line(sw),
      );
      c.drawLine(
        Offset(r.right + sw, r.top),
        Offset(r.right - r.width * .05, r.top),
        _line(sw),
      );
      for (var i = 1; i <= 3; i++) {
        final y = r.top + r.height * (0.25 + 0.2 * i);
        c.drawLine(
          Offset(r.right - r.width * .2, y),
          Offset(r.right - r.width * .05, y),
          _line(sw * .7),
        );
      }
    case LabInstrument.cylinder:
      final foot = r.height * .07;
      final tube = Rect.fromLTRB(
        r.left + r.width * .12,
        r.top,
        r.right - r.width * .12,
        r.bottom - foot,
      );
      final body = Path()
        ..moveTo(tube.left, tube.top)
        ..lineTo(tube.left, tube.bottom)
        ..lineTo(tube.right, tube.bottom)
        ..lineTo(tube.right, tube.top);
      _glassBody(c, body, tube, sw, liquid: liquid, fill: fill);
      c.drawLine(
        Offset(tube.left - sw, tube.top),
        Offset(tube.right + sw, tube.top),
        _line(sw),
      );
      c.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(r.left, r.bottom - foot, r.right, r.bottom),
          Radius.circular(foot / 2),
        ),
        _fill(labMetal),
      );
      for (var i = 1; i <= 6; i++) {
        final y = tube.top + tube.height * (0.12 + 0.13 * i);
        c.drawLine(
          Offset(tube.right - tube.width * (i.isEven ? .5 : .3), y),
          Offset(tube.right, y),
          _line(sw * .7),
        );
      }
    case LabInstrument.gasJar:
      final nk = r.width * .3;
      final neckBottom = r.top + r.height * .16;
      final body = Path()
        ..moveTo(r.center.dx - nk, r.top)
        ..lineTo(r.center.dx - nk, neckBottom)
        ..quadraticBezierTo(r.left, neckBottom, r.left, r.top + r.height * .3)
        ..lineTo(r.left, r.bottom)
        ..lineTo(r.right, r.bottom)
        ..lineTo(r.right, r.top + r.height * .3)
        ..quadraticBezierTo(r.right, neckBottom, r.center.dx + nk, neckBottom)
        ..lineTo(r.center.dx + nk, r.top);
      _glassBody(c, body, r, sw, liquid: liquid, fill: fill);
      c.drawLine(
        Offset(r.center.dx - nk - sw * 1.5, r.top),
        Offset(r.center.dx + nk + sw * 1.5, r.top),
        _line(sw * 1.4),
      );
    case LabInstrument.dropperBottle:
      final bodyTop = r.top + r.height * .36;
      final body = Path()
        ..moveTo(r.center.dx - r.width * .16, bodyTop - r.height * .1)
        ..lineTo(r.center.dx - r.width * .16, bodyTop)
        ..quadraticBezierTo(
          r.left,
          bodyTop + r.height * .04,
          r.left,
          bodyTop + r.height * .2,
        )
        ..lineTo(r.left, r.bottom - r.height * .08)
        ..quadraticBezierTo(r.left, r.bottom, r.left + r.width * .12, r.bottom)
        ..lineTo(r.right - r.width * .12, r.bottom)
        ..quadraticBezierTo(
          r.right,
          r.bottom,
          r.right,
          r.bottom - r.height * .08,
        )
        ..lineTo(r.right, bodyTop + r.height * .2)
        ..quadraticBezierTo(
          r.right,
          bodyTop + r.height * .04,
          r.center.dx + r.width * .16,
          bodyTop,
        )
        ..lineTo(r.center.dx + r.width * .16, bodyTop - r.height * .1);
      final box = Rect.fromLTRB(r.left, bodyTop, r.right, r.bottom);
      _glassBody(
        c,
        body,
        box,
        sw,
        liquid: liquid ?? const Color(0xFFF3C969),
        fill: fill,
      );
      // 橡胶帽
      final cap = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(r.center.dx, r.top + r.height * .17),
          width: r.width * .34,
          height: r.height * .3,
        ),
        Radius.circular(r.width * .15),
      );
      c.drawRRect(cap, _fill(const Color(0xFFC0623B)));
      c.drawRRect(cap, _line(sw));
    case LabInstrument.dropper:
      // 胶头滴管：上端橡胶胶帽，下端细长玻璃管，管口收细。
      final cx = r.center.dx;
      final capH = r.height * .3;
      final tubeW = r.width * .5;
      final capTop = r.top;
      final tubeTop = r.top + capH * .92;
      final body = Path()
        ..moveTo(cx - tubeW / 2, tubeTop)
        ..lineTo(cx - tubeW / 2, r.bottom - r.height * .2)
        ..lineTo(cx - tubeW * .12, r.bottom)
        ..lineTo(cx + tubeW * .12, r.bottom)
        ..lineTo(cx + tubeW / 2, r.bottom - r.height * .2)
        ..lineTo(cx + tubeW / 2, tubeTop)
        ..close();
      _glassBody(
        c,
        body,
        Rect.fromLTRB(cx - tubeW / 2, tubeTop, cx + tubeW / 2, r.bottom),
        sw,
        liquid: liquid,
        fill: fill * .5,
      );
      // 玻璃管上端的卡口
      c.drawLine(
        Offset(cx - tubeW * .7, tubeTop),
        Offset(cx + tubeW * .7, tubeTop),
        _line(sw * 1.4),
      );
      // 胶帽：上圆下窄
      final cap = Path()
        ..moveTo(cx - tubeW * .55, tubeTop)
        ..lineTo(cx - r.width * .5, capTop + capH * .45)
        ..arcTo(
          Rect.fromLTWH(cx - r.width * .5, capTop, r.width, capH * .9),
          math.pi,
          math.pi,
          false,
        )
        ..lineTo(cx + tubeW * .55, tubeTop)
        ..close();
      c.drawPath(cap, _fill(const Color(0xFFC0623B)));
      c.drawPath(cap, _line(sw));
    case LabInstrument.stand:
      final pole = r.left + r.width * .18;
      c.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(r.left, r.bottom - r.height * .06, r.right, r.bottom),
          Radius.circular(sw),
        ),
        _fill(labMetal),
      );
      c.drawLine(
        Offset(pole, r.bottom - r.height * .06),
        Offset(pole, r.top),
        _line(sw * 1.6, labMetal),
      );
      final ringY = r.top + r.height * .38;
      c.drawLine(
        Offset(pole, ringY),
        Offset(r.left + r.width * .38, ringY),
        _line(sw * 1.4, labMetal),
      );
      final ring = Rect.fromLTRB(
        r.left + r.width * .36,
        ringY - r.height * .05,
        r.right,
        ringY + r.height * .05,
      );
      c.drawOval(ring, _line(sw * 1.4, labMetal));
      c.drawCircle(Offset(pole, ringY), sw * 1.8, _fill(labInk));
    case LabInstrument.funnel:
      final stemW = r.width * .12;
      final coneBottom = r.top + r.height * .62;
      final body = Path()
        ..moveTo(r.left, r.top)
        ..lineTo(r.center.dx - stemW, coneBottom)
        ..lineTo(r.center.dx - stemW, r.bottom)
        ..lineTo(r.center.dx + stemW, r.bottom)
        ..lineTo(r.center.dx + stemW, coneBottom)
        ..lineTo(r.right, r.top)
        ..close();
      c.drawPath(body, _fill(labGlass));
      if (paper) {
        final p = Path()
          ..moveTo(r.left + r.width * .08, r.top + r.height * .06)
          ..lineTo(r.center.dx, coneBottom - r.height * .04)
          ..lineTo(r.right - r.width * .08, r.top + r.height * .06)
          ..close();
        c.drawPath(p, _fill(const Color(0xFFFDF6E3)));
        c.drawPath(p, _line(sw * .7, const Color(0xFFB59B6A)));
      }
      c.drawPath(body, _line(sw));
    case LabInstrument.flask:
      final nk = r.width * .15;
      final shoulder = r.top + r.height * .36;
      final body = Path()
        ..moveTo(r.center.dx - nk, r.top)
        ..lineTo(r.center.dx - nk, shoulder)
        ..lineTo(r.left + r.width * .04, r.bottom - r.height * .06)
        ..quadraticBezierTo(r.left, r.bottom, r.left + r.width * .1, r.bottom)
        ..lineTo(r.right - r.width * .1, r.bottom)
        ..quadraticBezierTo(
          r.right,
          r.bottom,
          r.right - r.width * .04,
          r.bottom - r.height * .06,
        )
        ..lineTo(r.center.dx + nk, shoulder)
        ..lineTo(r.center.dx + nk, r.top);
      final box = Rect.fromLTRB(r.left, shoulder, r.right, r.bottom);
      _glassBody(c, body, box, sw, liquid: liquid, fill: fill * .8);
      c.drawLine(
        Offset(r.center.dx - nk - sw * 1.5, r.top),
        Offset(r.center.dx + nk + sw * 1.5, r.top),
        _line(sw * 1.4),
      );
    case LabInstrument.lamp:
      final bodyTop = r.top + r.height * .42;
      final body = Path()
        ..moveTo(r.center.dx - r.width * .14, bodyTop)
        ..quadraticBezierTo(
          r.left,
          bodyTop + r.height * .05,
          r.left + r.width * .02,
          bodyTop + r.height * .35,
        )
        ..quadraticBezierTo(
          r.left + r.width * .03,
          r.bottom,
          r.left + r.width * .2,
          r.bottom,
        )
        ..lineTo(r.right - r.width * .2, r.bottom)
        ..quadraticBezierTo(
          r.right - r.width * .03,
          r.bottom,
          r.right - r.width * .02,
          bodyTop + r.height * .35,
        )
        ..quadraticBezierTo(
          r.right,
          bodyTop + r.height * .05,
          r.center.dx + r.width * .14,
          bodyTop,
        )
        ..close();
      final box = Rect.fromLTRB(r.left, bodyTop, r.right, r.bottom);
      _glassBody(c, body, box, sw, liquid: const Color(0xFFE9D8A6), fill: .6);
      // 灯芯座与灯芯
      final holder = Rect.fromLTRB(
        r.center.dx - r.width * .16,
        bodyTop - r.height * .08,
        r.center.dx + r.width * .16,
        bodyTop + sw,
      );
      c.drawRRect(
        RRect.fromRectAndRadius(holder, Radius.circular(sw)),
        _fill(labMetal),
      );
      c.drawLine(
        Offset(r.center.dx, bodyTop - r.height * .08),
        Offset(r.center.dx, bodyTop - r.height * .15),
        _line(sw * 1.6, const Color(0xFF6B5B3A)),
      );
      if (flame) {
        final fy = bodyTop - r.height * .15;
        final f = Path()
          ..moveTo(r.center.dx, fy)
          ..quadraticBezierTo(
            r.center.dx - r.width * .2,
            fy - r.height * .12,
            r.center.dx,
            fy - r.height * .42,
          )
          ..quadraticBezierTo(
            r.center.dx + r.width * .2,
            fy - r.height * .12,
            r.center.dx,
            fy,
          );
        c.drawPath(f, _fill(labFlame));
        final inner = Path()
          ..moveTo(r.center.dx, fy)
          ..quadraticBezierTo(
            r.center.dx - r.width * .08,
            fy - r.height * .08,
            r.center.dx,
            fy - r.height * .22,
          )
          ..quadraticBezierTo(
            r.center.dx + r.width * .08,
            fy - r.height * .08,
            r.center.dx,
            fy,
          );
        c.drawPath(inner, _fill(const Color(0xFFFFE08A)));
      }
  }
}

/// 在 [center] 画对勾 / 叉的圆章。
void paintMark(Canvas c, Offset center, double radius, {required bool ok}) {
  final color = ok ? labGood : labBad;
  c.drawCircle(center, radius, _fill(color));
  final p = _line(radius * .28, const Color(0xFFFFFFFF));
  if (ok) {
    c.drawPath(
      Path()
        ..moveTo(center.dx - radius * .45, center.dy)
        ..lineTo(center.dx - radius * .1, center.dy + radius * .38)
        ..lineTo(center.dx + radius * .5, center.dy - radius * .35),
      p,
    );
  } else {
    final d = radius * .4;
    c.drawLine(center + Offset(-d, -d), center + Offset(d, d), p);
    c.drawLine(center + Offset(-d, d), center + Offset(d, -d), p);
  }
}

/// 简笔小人头像（圆脸 + 眼睛），[mouthOpen] 为张嘴。
void paintFace(
  Canvas c,
  Offset center,
  double radius, {
  Color skin = const Color(0xFFFFD9B0),
  bool mouthOpen = false,
  double look = 0,
}) {
  c.drawCircle(center, radius, _fill(skin));
  c.drawCircle(center, radius, _line(radius * .06));
  final eye = _fill(labInk);
  c.drawCircle(
    center + Offset(-radius * .35 + look, -radius * .1),
    radius * .08,
    eye,
  );
  c.drawCircle(
    center + Offset(radius * .35 + look, -radius * .1),
    radius * .08,
    eye,
  );
  if (mouthOpen) {
    c.drawOval(
      Rect.fromCenter(
        center: center + Offset(look, radius * .42),
        width: radius * .5,
        height: radius * .36,
      ),
      _fill(const Color(0xFFB8454A)),
    );
  } else {
    c.drawArc(
      Rect.fromCenter(
        center: center + Offset(look, radius * .3),
        width: radius * .6,
        height: radius * .4,
      ),
      .2,
      math.pi - .4,
      false,
      _line(radius * .06),
    );
  }
}

/// 单件仪器的小组件，供小游戏与卡片使用。
class InstrumentArt extends StatelessWidget {
  const InstrumentArt(
    this.kind, {
    super.key,
    this.size = 72,
    this.liquid,
    this.fill = 0.5,
    this.flame = false,
  });

  final LabInstrument kind;
  final double size;
  final Color? liquid;
  final double fill;
  final bool flame;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: _InstrumentPainter(
      kind,
      liquid ?? (kind == LabInstrument.dropperBottle ? null : labWater),
      fill,
      flame,
    ),
  );
}

class _InstrumentPainter extends CustomPainter {
  _InstrumentPainter(this.kind, this.liquid, this.fill, this.flame);
  final LabInstrument kind;
  final Color? liquid;
  final double fill;
  final bool flame;

  @override
  void paint(Canvas canvas, Size size) {
    final pad = size.shortestSide * .08;
    paintInstrument(
      canvas,
      kind,
      (Offset.zero & size).deflate(pad),
      liquid: liquid,
      fill: kind == LabInstrument.lamp || kind == LabInstrument.stand
          ? .5
          : fill,
      flame: flame,
    );
  }

  @override
  bool shouldRepaint(_InstrumentPainter o) =>
      o.kind != kind ||
      o.liquid != liquid ||
      o.fill != fill ||
      o.flame != flame;
}
