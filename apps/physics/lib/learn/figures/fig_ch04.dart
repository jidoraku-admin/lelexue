// 第 4 章（光现象）学页配图。课本依据见 docs/planning/physics-figures-ch245.md「第 4 章」。
// 每张图的角度、光路都由 fig_geom.dart 算出；这里只负责把算好的点连起来。
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'fig_core.dart';
import 'fig_geom.dart';

// ───────────── 4.1 光的直线传播 ─────────────

/// 影子：点光源 (xs, ys)，物体高度 [objH]（竖直，底在地面），离光源水平 [d]，屏离物体 [gap]。
/// 影子在屏上的高度由相似三角形：shadowH = objH · (d + gap) / d（光源与物体顶等高度时另算）。
/// 这里光源高 [srcH] 离地，物体顶 [objH]，影子顶落在屏上 y = srcH − (srcH − objH)·(d+gap)/d（离地高度）。
double shadowTopHeight({
  required double srcH,
  required double objH,
  required double d,
  required double gap,
}) => srcH - (srcH - objH) * (d + gap) / d;

/// 小孔成像：物高 [h] 距板 [u]，屏距板 [v]，像高（倒立）= h · v / u。
double pinholeImageHeight(double h, double u, double v) => h * v / u;

class StraightLightPainter extends FigurePainter {
  const StraightLightPainter({super.focus = 'shadow'});

  @override
  void draw(Canvas canvas) {
    switch (focus) {
      case 'beam':
        _beam(canvas);
      case 'pinhole':
        _pinhole(canvas);
      case 'ray':
        _rayLine(canvas);
      case 'boards':
        _boards(canvas);
      case 'setup':
        _setup(canvas);
      default:
        _shadow(canvas);
    }
  }

  // 阳光穿过树叶缝隙：三束笔直的光，地上三个光斑（光斑位置 = 太阳—缝隙连线延长到地面）。
  void _beam(Canvas canvas) {
    // 太阳很远，到达地面的光近似平行：所有光线同一方向（与竖直夹角 a），穿过缝隙落到地面。
    const sun = Offset(34, 22);
    canvas.drawCircle(sun, 14, fill(const Color(0xFFFFD54F)));
    const leafY = 78.0, groundY = 150.0, topY = 6.0;
    final tanA = math.tan(rad(20));
    const gapCenters = [100.0, 122.0, 144.0];
    const gapHalf = 6.0;
    final edges = <double>[66, for (final g in gapCenters) ...[g - gapHalf, g + gapHalf], 206];
    for (var i = 0; i < edges.length; i += 2) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(edges[i], leafY - 7, edges[i + 1], leafY + 7),
          const Radius.circular(6),
        ),
        fill(const Color(0xFF66BB6A)),
      );
    }
    canvas.drawRect(
      const Rect.fromLTWH(0, groundY, kFigW, kFigH - groundY),
      fill(const Color(0xFFD7CCC8)),
    );
    double xAt(double gapX, double y) => gapX + (y - leafY) * tanA;
    for (final g in gapCenters) {
      final end = Offset(xAt(g, groundY), groundY);
      final wedge = Path()
        ..moveTo(xAt(g - gapHalf, topY), topY)
        ..lineTo(xAt(g + gapHalf, topY), topY)
        ..lineTo(xAt(g + gapHalf, groundY), groundY)
        ..lineTo(xAt(g - gapHalf, groundY), groundY)
        ..close();
      canvas.drawPath(wedge, fill(FigColors.ray.withAlpha(70)));
      final top = Offset(xAt(g, topY), topY);
      canvas.drawLine(top, end, stroke(FigColors.rayEdge, 1.4));
      drawMidArrow(canvas, top, end, t: 0.45);
      canvas.drawOval(
        Rect.fromCenter(center: Offset(end.dx, groundY + 8), width: 26, height: 8),
        fill(const Color(0xFFFFE082)),
      );
    }
    drawText(canvas, '太阳', const Offset(34, 46), size: 14);
    drawText(canvas, '太阳离得很远，光近似平行', const Offset(8, 168), anchor: const Offset(0, 0.5), size: 14);
    drawText(canvas, '树叶缝隙', const Offset(214, 76), anchor: const Offset(0, 0.5));
    drawText(canvas, '光斑', const Offset(292, 166), color: FigColors.rayEdge, bold: true);
  }

  // 影子：光沿直线传播，被物体挡住的地方就是影子（影子端点 = 光源—物体顶连线延长到地面）。
  void _shadow(Canvas canvas) {
    const ground = 140.0;
    canvas.drawRect(
      const Rect.fromLTWH(0, ground, kFigW, kFigH - ground),
      fill(const Color(0xFFD7CCC8)),
    );
    const src = Offset(40, 40);
    const objX = 120.0, objTop = 92.0;
    canvas.drawCircle(src, 11, fill(const Color(0xFFFFD54F)));
    canvas.drawRect(
      Rect.fromLTRB(objX - 7, objTop, objX + 7, ground),
      fill(FigColors.obj),
    );
    // 光源 → 物体顶 → 延长到地面：影子的远端
    final slope = (objTop - src.dy) / (objX - src.dx);
    final tipX = src.dx + (ground - src.dy) / slope;
    final tip = Offset(tipX, ground);
    canvas.drawRect(
      Rect.fromLTRB(objX + 7, ground - 1, tipX, ground + 9),
      fill(const Color(0xFF455A64)),
    );
    canvas.drawLine(src, tip, stroke(FigColors.rayEdge, 1.6));
    drawMidArrow(canvas, src, Offset(objX, objTop), t: 0.55);
    // 一条没被挡的光线，远处照亮地面
    final free = Offset(tipX + 70, ground);
    canvas.drawLine(src, free, stroke(FigColors.rayEdge, 1.6));
    drawMidArrow(canvas, src, free, t: 0.55);
    drawText(canvas, '光源', Offset(src.dx, 58), anchor: const Offset(0.5, 0));
    drawText(canvas, '物体', Offset(objX - 12, 118), anchor: const Offset(1, 0.5));
    drawText(canvas, '影子', Offset((objX + tipX) / 2 + 8, ground + 24),
        color: FigColors.hi, bold: true, anchor: const Offset(0.5, 0.5));
  }

  // 小孔成像：蜡烛 → 带小孔的板 → 屏，倒立的像。
  void _pinhole(Canvas canvas) {
    const axisY = 100.0;
    const objX = 50.0, boardX = 140.0, screenX = 250.0;
    const objH = 40.0;
    final imgH = pinholeImageHeight(objH, boardX - objX, screenX - boardX);
    // 蜡烛
    canvas.drawRect(
      Rect.fromLTRB(objX - 5, axisY - objH * 0.55, objX + 5, axisY),
      fill(const Color(0xFFFFF59D)),
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset(objX, axisY - objH * 0.55 - 9), width: 9, height: 16),
      fill(const Color(0xFFFFA726)),
    );
    // 板（中间一个小孔）
    canvas.drawRect(Rect.fromLTRB(boardX - 3, 20, boardX + 3, axisY - 3), fill(FigColors.mirror));
    canvas.drawRect(Rect.fromLTRB(boardX - 3, axisY + 3, boardX + 3, 170), fill(FigColors.mirror));
    // 屏
    canvas.drawRect(Rect.fromLTRB(screenX, 20, screenX + 5, 170), fill(const Color(0xFFE0E0E0)));
    // 烛焰顶、烛底的光线穿过小孔，在屏上交叉成倒像
    final topObj = Offset(objX, axisY - objH);
    final botObj = Offset(objX, axisY);
    const hole = Offset(boardX, axisY);
    Offset extend(Offset a) {
      final s = (hole.dy - a.dy) / (hole.dx - a.dx);
      return Offset(screenX, hole.dy + s * (screenX - hole.dx));
    }

    for (final p in [topObj, botObj]) {
      final e = extend(p);
      canvas.drawLine(p, e, stroke(FigColors.rayEdge, 1.3));
      drawMidArrow(canvas, p, hole, t: 0.5);
    }
    final imgTop = extend(botObj); // 烛底成像在上；这里用物体 0 高度处对应屏上 axisY
    final imgBot = extend(topObj);
    // 倒立的像：烛底在上、烛焰在下（用紫色小蜡烛倒着画）
    final top = math.min(imgTop.dy, imgBot.dy);
    final bot = math.max(imgTop.dy, imgBot.dy);
    canvas.drawRect(Rect.fromLTRB(screenX + 7, top, screenX + 15, bot - 8), fill(FigColors.image));
    canvas.drawOval(Rect.fromLTRB(screenX + 6, bot - 12, screenX + 16, bot), fill(const Color(0xFFFFA726)));
    assert((imgBot.dy - imgTop.dy).abs() - imgH < 1e-6);
    drawText(canvas, '蜡烛', Offset(objX, 126), anchor: const Offset(0.5, 0));
    drawText(canvas, '小孔', const Offset(boardX, 12), anchor: const Offset(0.5, 0.5));
    drawText(
      canvas,
      '倒立的像',
      Offset(screenX - 6, 38),
      color: FigColors.image,
      bold: true,
      anchor: const Offset(1, 0.5),
    );
  }

  // 光线：带箭头的直线，标明传播方向；下面比较光速与声速。
  void _rayLine(Canvas canvas) {
    drawText(canvas, '光线', const Offset(160, 18), bold: true);
    canvas.drawCircle(const Offset(36, 56), 11, fill(const Color(0xFFFFD54F)));
    drawText(canvas, '光源', const Offset(36, 80), anchor: const Offset(0.5, 0));
    drawArrow(canvas, const Offset(52, 56), const Offset(290, 56), color: FigColors.rayEdge, width: 2.4, head: 9);
    drawText(canvas, '带箭头的直线：路径 + 方向', const Offset(170, 70), anchor: const Offset(0.5, 0));
    // 闪电与雷声：光比声快
    drawText(canvas, '闪电（光）', const Offset(70, 112), anchor: const Offset(0.5, 0), bold: true);
    drawText(canvas, '雷声（声）', const Offset(70, 150), anchor: const Offset(0.5, 0), bold: true);
    drawArrow(canvas, const Offset(120, 122), const Offset(300, 122), color: FigColors.rayEdge, width: 2.6, head: 9);
    drawArrow(canvas, const Offset(120, 160), const Offset(170, 160), color: FigColors.sound, width: 2.6, head: 9);
    drawText(canvas, '约 3×10⁸ m/s', const Offset(210, 106), anchor: const Offset(0.5, 1), color: FigColors.rayEdge);
    drawText(canvas, '约 340 m/s', const Offset(235, 160), anchor: const Offset(0, 0.5), color: FigColors.sound);
  }

  // 三块带孔挡板排成一条直线：光能穿过，在屏上留一个亮点；孔稍错开就被挡住。
  void _boards(Canvas canvas) {
    const y = 90.0;
    canvas.drawCircle(const Offset(30, y), 11, fill(const Color(0xFFFFD54F)));
    for (final x in [100.0, 160.0, 220.0]) {
      canvas.drawRect(Rect.fromLTRB(x - 3, 34, x + 3, y - 5), fill(FigColors.mirror));
      canvas.drawRect(Rect.fromLTRB(x - 3, y + 5, x + 3, 170), fill(FigColors.mirror));
    }
    canvas.drawRect(Rect.fromLTRB(284, 34, 290, 170), fill(const Color(0xFFE0E0E0)));
    canvas.drawLine(const Offset(41, y), const Offset(284, y), stroke(FigColors.rayEdge, 1.6));
    drawMidArrow(canvas, const Offset(41, y), const Offset(100, y), t: 0.6);
    drawMidArrow(canvas, const Offset(160, y), const Offset(220, y), t: 0.5);
    canvas.drawCircle(const Offset(287, y), 6, fill(FigColors.ray));
    drawText(canvas, '光源', const Offset(30, 112), anchor: const Offset(0.5, 0));
    drawText(canvas, '三块挡板的孔在一条直线上', const Offset(160, 16), anchor: const Offset(0.5, 0.5));
    drawText(canvas, '光屏', const Offset(287, 22), anchor: const Offset(0.5, 0.5));
  }

  // 小检查：只摆出场景，不透露答案。
  void _setup(Canvas canvas) {
    canvas.drawCircle(const Offset(40, 90), 13, fill(const Color(0xFFFFD54F)));
    drawText(canvas, '光源', const Offset(40, 114), anchor: const Offset(0.5, 0));
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(110, 50, 140, 80), const Radius.circular(8)),
      fill(const Color(0x333FA9F5)),
    );
    drawText(canvas, '一种介质', const Offset(180, 140), anchor: const Offset(0.5, 0));
    drawDashed(canvas, const Offset(54, 90), const Offset(110, 90), color: FigColors.rayEdge, width: 1.6);
    drawText(canvas, '光走哪条路？', const Offset(180, 90), bold: true);
    drawText(canvas, '？', const Offset(284, 90), size: 24, color: FigColors.hi, bold: true);
  }
}

// ───────────── 4.2 光的反射 ─────────────

/// 入射角 [thetaDeg] 的反射光路：O 在原点，法线竖直向上；返回入射光线起点、反射光线终点（长度 [len]，
/// 屏幕坐标 y 向下，O 在镜面上）。反射角由 [reflectionAngle] 给出。
({Offset from, Offset to}) reflectionRays(double thetaDeg, double len) {
  final inc = rad(thetaDeg);
  final ref = rad(reflectionAngle(thetaDeg));
  return (
    from: Offset(-len * math.sin(inc), -len * math.cos(inc)),
    to: Offset(len * math.sin(ref), -len * math.cos(ref)),
  );
}

class ReflectionPainter extends FigurePainter {
  const ReflectionPainter({super.focus = 'angle', super.value});

  @override
  void draw(Canvas canvas) {
    switch (focus) {
      case 'scene':
        _scene(canvas);
      case 'diffuse':
        _diffuse(canvas);
      case 'angle30':
        _angle(canvas, 30, showR: false);
      case 'drag':
        _angle(canvas, value ?? 40, showR: true, numeric: true);
      default:
        _angle(canvas, 40, showR: true);
    }
  }

  void _angle(Canvas canvas, double theta, {required bool showR, bool numeric = false}) {
    const o = Offset(160, 130);
    // 镜面（粗线 + 背面斜线）
    canvas.drawLine(const Offset(40, 130), const Offset(280, 130), stroke(FigColors.mirror, 3));
    for (var x = 44.0; x < 280; x += 10) {
      canvas.drawLine(Offset(x, 132), Offset(x - 6, 142), stroke(FigColors.soft, 1));
    }
    // 法线（虚线）
    drawDashed(canvas, o, const Offset(160, 24), color: FigColors.normal, width: 1.2);
    drawText(canvas, '法线', const Offset(166, 14), anchor: const Offset(0, 0.5));
    final r = reflectionRays(theta, 100);
    final a = o + r.from;
    final b = o + r.to;
    canvas.drawLine(a, o, stroke(FigColors.rayEdge, 2));
    drawMidArrow(canvas, a, o, t: 0.5);
    if (showR) {
      canvas.drawLine(o, b, stroke(FigColors.rayEdge, 2));
      drawMidArrow(canvas, o, b, t: 0.5);
    } else {
      drawText(canvas, '反射光线在哪？', const Offset(176, 84), anchor: const Offset(0, 0.5), bold: true, color: FigColors.hi);
    }
    // 角标：入射角（法线到入射光线）
    drawArc(canvas, o, 32, -math.pi / 2 - rad(theta), -math.pi / 2, color: FigColors.hi, width: 2);
    if (numeric) {
      // 拖动版：角标只写字母 i、r，放在弧外侧；数值写在镜面下方两角，不压光线
      drawText(canvas, 'i', o + dir(90 + theta / 2) * 62, color: FigColors.hi, bold: true, background: FigColors.bg);
      drawArc(canvas, o, 32, -math.pi / 2, -math.pi / 2 + rad(theta), color: FigColors.hi, width: 2);
      drawText(canvas, 'r', o + dir(90 - theta / 2) * 62, color: FigColors.hi, bold: true, background: FigColors.bg);
      drawText(canvas, '入射角 i = ${theta.round()}°', const Offset(10, 166), color: FigColors.hi, bold: true, anchor: const Offset(0, 0.5));
      drawText(canvas, '反射角 r = ${reflectionAngle(theta).round()}°', const Offset(310, 166), color: FigColors.hi, bold: true, anchor: const Offset(1, 0.5));
      drawText(canvas, '反射光线', b + const Offset(6, 0), anchor: const Offset(0, 0.5));
    } else {
      drawText(canvas, showR ? '入射角 i' : '入射角 30°',
          o + dir(90 + theta / 2) * 44, color: FigColors.hi, bold: true,
          anchor: const Offset(1, 0.5), background: FigColors.bg);
      if (showR) {
        drawArc(canvas, o, 32, -math.pi / 2, -math.pi / 2 + rad(theta), color: FigColors.hi, width: 2);
        drawText(canvas, '反射角 r', o + dir(90 - theta / 2) * 44, color: FigColors.hi, bold: true,
            anchor: const Offset(0, 0.5), background: FigColors.bg);
        drawText(canvas, 'r = i', const Offset(160, 160), bold: true, color: FigColors.hi, size: 14);
      }
    }
    drawText(canvas, '入射光线', a + const Offset(-6, 0), anchor: const Offset(1, 0.5));
  }

  // 手电照镜子：镜面放平，光从手电射到镜面再弹到墙上，墙上出现光斑（入射角 = 反射角）。
  void _scene(Canvas canvas) {
    const theta = 45.0;
    const o = Offset(150, 140);
    canvas.drawLine(const Offset(40, 140), const Offset(260, 140), stroke(FigColors.mirror, 3));
    for (var x = 44.0; x < 260; x += 10) {
      canvas.drawLine(Offset(x, 142), Offset(x - 6, 152), stroke(FigColors.soft, 1));
    }
    drawText(canvas, '镜子', const Offset(70, 160), anchor: const Offset(0.5, 0.5));
    // 墙
    canvas.drawRect(const Rect.fromLTRB(268, 10, 276, 140), fill(FigColors.wall));
    drawText(canvas, '墙', const Offset(296, 90));
    final r = reflectionRays(theta, 100);
    final from = o + r.from;
    final t = (268 - o.dx) / r.to.dx;
    final spot = o + r.to * t;
    drawDashed(canvas, o, o + const Offset(0, -110), color: FigColors.normal, width: 1.2);
    canvas.drawLine(from, o, stroke(FigColors.rayEdge, 2));
    drawMidArrow(canvas, from, o, t: 0.5);
    canvas.drawLine(o, spot, stroke(FigColors.rayEdge, 2));
    drawMidArrow(canvas, o, spot, t: 0.5);
    canvas.drawCircle(spot, 7, fill(FigColors.ray));
    drawText(canvas, '光斑', spot + const Offset(-12, 0), anchor: const Offset(1, 0.5), bold: true, color: FigColors.rayEdge);
    // 手电：沿入射方向放在光线起点
    canvas.save();
    canvas.translate(from.dx, from.dy);
    canvas.rotate(math.atan2(o.dy - from.dy, o.dx - from.dx));
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTRB(-30, -7, 0, 7), const Radius.circular(4)),
      fill(const Color(0xFF607D8B)),
    );
    canvas.restore();
    drawText(canvas, '手电', from + const Offset(-28, 4), anchor: const Offset(1, 0.5));
  }

  // 镜面反射与漫反射：入射是平行光。平整面法线都朝同一方向 → 反射光仍平行；
  // 粗糙面各处法线不同（每块小斜面各按反射定律反射）→ 反射光射向四面八方。
  void _diffuse(Canvas canvas) {
    const d = (x: 0.5, y: 0.866); // 平行入射光，向右下，与竖直方向夹 30°
    for (var k = 0; k < 2; k++) {
      final ox = 8.0 + k * 162.0;
      // 表面折线：平整面只有一段；粗糙面是倾斜不同的小斜面（倾角用度，向右上为正）
      final tilts = k == 0 ? const [0.0, 0.0, 0.0] : const [25.0, -10.0, 12.0];
      final pts = <Offset>[Offset(ox, 124)];
      for (final a in tilts) {
        pts.add(pts.last + Offset(math.cos(rad(a)), -math.sin(rad(a))) * 38);
      }
      canvas.drawPath(Path()..addPolygon(pts, false), stroke(FigColors.mirror, 3));
      for (var i = 0; i < 3; i++) {
        final a = rad(tilts[i]);
        final hit = Offset.lerp(pts[i], pts[i + 1], 0.5)!;
        final n = (x: -math.sin(a), y: -math.cos(a)); // 小斜面的法线（朝上）
        final from = hit - Offset(d.x, d.y) * 70;
        canvas.drawLine(from, hit, stroke(FigColors.rayEdge, 1.6));
        drawMidArrow(canvas, from, hit, t: 0.5);
        final r = reflectDir(d, n);
        final to = hit + Offset(r.x, r.y) * 52;
        canvas.drawLine(hit, to, stroke(FigColors.rayEdge, 1.6));
        drawMidArrow(canvas, hit, to, t: 0.6);
      }
      drawText(canvas, k == 0 ? '镜面反射' : '漫反射', Offset(ox + 60, 158),
          bold: true, color: FigColors.hi);
    }
  }
}

// ───────────── 4.3 平面镜成像 ─────────────

/// 平面镜成像：像到镜面的距离 = 物到镜面的距离（镜面在 x=0，物在 x=−u，像在 x=+u）。
double mirrorImageX(double objX) => -objX;

/// 眼睛在 [eye] 看物点 [obj]（都在镜前，x<0）经镜面（x=0）反射的光路：
/// 反射点 P 在「像点—眼睛」连线与镜面的交点，物 → P → 眼满足反射定律。返回 P 的 y。
double mirrorReflectionPointY(Offset obj, Offset eye) {
  final img = Offset(mirrorImageX(obj.dx), obj.dy);
  final t = (0 - img.dx) / (eye.dx - img.dx);
  return img.dy + (eye.dy - img.dy) * t;
}

class MirrorImagePainter extends FigurePainter {
  const MirrorImagePainter({super.focus = 'distance', super.value});

  @override
  void draw(Canvas canvas) {
    switch (focus) {
      case 'scene':
        _body(canvas, u: 80, labels: false, unknown: false);
      case 'ask':
        _body(canvas, u: 80, labels: false, unknown: true);
      case 'drag':
        _body(canvas, u: value ?? 80, labels: false, unknown: false);
      default:
        _body(canvas, u: 80, labels: true, unknown: false);
    }
  }

  // 画布坐标：镜面在 x=160，物在镜前（左），像在镜后（右，虚线）；地面 y=150。
  void _body(Canvas canvas, {required double u, required bool labels, required bool unknown}) {
    const mx = 160.0, ground = 150.0;
    canvas.drawLine(const Offset(10, ground), const Offset(310, ground), stroke(FigColors.soft, 1));
    // 镜子
    canvas.drawRect(const Rect.fromLTRB(mx - 3, 25, mx + 3, ground), fill(FigColors.mirror));
    canvas.drawRect(const Rect.fromLTRB(mx + 3, 25, mx + 9, ground), fill(const Color(0xFFCFD8DC)));
    final objX = mx - u, imgX = mx + u;
    const h = 56.0;
    // 物：蜡烛（实线）；像：同样大小，虚线，在镜后
    void candle(double x, {required bool dashed}) {
      final body = Rect.fromLTRB(x - 6, ground - h * 0.6, x + 6, ground);
      final flame = Rect.fromCenter(center: Offset(x, ground - h * 0.6 - 9), width: 10, height: 18);
      if (dashed) {
        final p = stroke(FigColors.image, 1.5);
        drawDashed(canvas, body.topLeft, body.bottomLeft, color: FigColors.image, width: 1.5);
        drawDashed(canvas, body.topRight, body.bottomRight, color: FigColors.image, width: 1.5);
        drawDashed(canvas, body.topLeft, body.topRight, color: FigColors.image, width: 1.5);
        canvas.drawOval(flame, p);
      } else {
        canvas.drawRect(body, fill(const Color(0xFFFFF59D)));
        canvas.drawOval(flame, fill(const Color(0xFFFFA726)));
      }
    }

    candle(objX, dashed: false);
    if (!unknown) candle(imgX, dashed: true);
    // 物点（烛焰顶）与眼睛
    final tip = Offset(objX, ground - h);
    const eye = Offset(30, 64);
    canvas.drawCircle(eye, 5, fill(FigColors.ink));
    drawText(canvas, '眼睛', eye + const Offset(0, 14), anchor: const Offset(0.5, 0));
    if (!unknown) {
      // 反射光路：物顶 → 镜面反射点 P → 眼；反向延长（虚线）过像顶
      final py = mirrorReflectionPointY(
        Offset(objX - mx, tip.dy),
        Offset(eye.dx - mx, eye.dy),
      );
      final p = Offset(mx, py);
      canvas.drawLine(tip, p, stroke(FigColors.rayEdge, 1.5));
      drawMidArrow(canvas, tip, p, t: 0.55);
      canvas.drawLine(p, eye, stroke(FigColors.rayEdge, 1.5));
      drawMidArrow(canvas, p, eye, t: 0.5);
      drawDashed(canvas, p, Offset(imgX, tip.dy), color: FigColors.image, width: 1.2);
    }
    drawText(canvas, '物', Offset(objX, ground + 14), bold: true);
    drawText(canvas, unknown ? '像在哪里？' : '像（虚像）', Offset(imgX, ground + 14),
        bold: true, color: FigColors.image);
    if (labels || unknown) {
      // 物距、像距：贴着地面画两段等长的双向箭头
      final y = ground - 8;
      drawArrow(canvas, Offset(mx - 2, y), Offset(objX + 8, y), color: FigColors.hi, head: 5);
      drawText(canvas, unknown ? '2 米' : '物距 u', Offset((objX + mx) / 2, y - 12),
          color: FigColors.hi, bold: true);
      if (!unknown) {
        drawArrow(canvas, Offset(mx + 2, y), Offset(imgX - 8, y), color: FigColors.hi, head: 5);
        drawText(canvas, '像距 v', Offset((imgX + mx) / 2, y - 12), color: FigColors.hi, bold: true);
        drawText(canvas, 'u = v', const Offset(mx, 16), color: FigColors.hi, bold: true, size: 14);
      } else {
        drawText(canvas, '？', Offset((imgX + mx) / 2, y - 12), color: FigColors.hi, bold: true, size: 18);
      }
    }
  }
}

// ───────────── 4.4 光的折射 ─────────────

/// 点 [obj]（水下，y 向下为正）经水面（y=0）折射到眼睛 [eye]（水面上方，y<0）：
/// 求水面上的折射点 x，使 Snell 定律 sinθ水·n = sinθ空 成立（二分法）。
double refractionPointX({
  required Offset obj, // 水下的物（y>0）
  required Offset eye, // 空气里的眼（y<0）
  required double n,
}) {
  double f(double x) {
    final sw = (x - obj.dx) / math.sqrt(math.pow(x - obj.dx, 2) + obj.dy * obj.dy);
    final sa = (eye.dx - x) / math.sqrt(math.pow(eye.dx - x, 2) + eye.dy * eye.dy);
    return n * sw - sa; // 折射定律：n·sinθ水 = sinθ空
  }

  var lo = math.min(obj.dx, eye.dx) - 1e3, hi = math.max(obj.dx, eye.dx) + 1e3;
  for (var i = 0; i < 80; i++) {
    final mid = (lo + hi) / 2;
    if (f(mid) > 0) {
      hi = mid;
    } else {
      lo = mid;
    }
  }
  return (lo + hi) / 2;
}

class RefractionPainter extends FigurePainter {
  const RefractionPainter({super.focus = 'ray', super.value});

  @override
  void draw(Canvas canvas) {
    switch (focus) {
      case 'pool':
        _pool(canvas);
      case 'chopstick':
        _chopstick(canvas);
      case 'ask':
        _ray(canvas, ask: true);
      case 'drag':
        _ray(canvas, ask: false, theta: value ?? 50, numeric: true);
      default:
        _ray(canvas, ask: false);
    }
  }

  // 空气 → 水：斜射时折射光线向法线偏（折射角 < 入射角），垂直入射不偏折。
  void _ray(Canvas canvas, {required bool ask, double theta = 50, bool numeric = false}) {
    const surfaceY = 90.0;
    canvas.drawRect(const Rect.fromLTRB(0, surfaceY, kFigW, kFigH), fill(FigColors.water));
    canvas.drawLine(const Offset(0, surfaceY), const Offset(kFigW, surfaceY), stroke(FigColors.glassEdge, 2));
    drawText(canvas, '空气', const Offset(26, 24), bold: true);
    drawText(canvas, '水', const Offset(26, 160), bold: true, color: FigColors.glassEdge);
    const o = Offset(170, surfaceY);
    drawDashed(canvas, o + const Offset(0, -80), o + const Offset(0, 80), color: FigColors.normal, width: 1.2);
    drawText(canvas, '法线', o + const Offset(6, -74), anchor: const Offset(0, 0.5));
    final ti = rad(theta);
    final from = o + Offset(-math.sin(ti), -math.cos(ti)) * 82;
    canvas.drawLine(from, o, stroke(FigColors.rayEdge, 2));
    drawMidArrow(canvas, from, o, t: 0.5);
    if (!numeric) drawText(canvas, '入射光线', from + const Offset(-6, 0), anchor: const Offset(1, 0.5));
    if (ask) {
      drawText(canvas, '？', o + const Offset(30, 28), size: 24, bold: true, color: FigColors.hi);
      drawText(canvas, '光线进入水里', const Offset(252, 140), anchor: const Offset(0.5, 0.5));
      drawText(canvas, '会怎样？', const Offset(252, 160), anchor: const Offset(0.5, 0.5));
      return;
    }
    final tr = refractAngle(theta, kNAir, kNWater)!;
    final r = rad(tr);
    final to = o + Offset(math.sin(r), math.cos(r)) * 82;
    canvas.drawLine(o, to, stroke(FigColors.rayEdge, 2));
    drawMidArrow(canvas, o, to, t: 0.6);
    // 同时画出「不偏折」的参考线（虚线），看出折射光线更靠近法线
    drawDashed(canvas, o, o + Offset(math.sin(ti), math.cos(ti)) * 82, color: FigColors.soft, width: 1.2);
    drawArc(canvas, o, 30, -math.pi / 2 - ti, -math.pi / 2, color: FigColors.hi, width: 2);
    drawArc(canvas, o, 40, math.pi / 2 - r, math.pi / 2, color: FigColors.hi, width: 2);
    drawText(canvas, numeric ? '入射角 ${theta.round()}°' : '入射角', o + const Offset(-40, -22), anchor: const Offset(1, 0.5), bold: true, color: FigColors.hi, background: FigColors.bg);
    drawText(canvas, numeric ? '折射角 约${tr.round()}°' : '折射角', o + const Offset(-6, 56), anchor: const Offset(1, 0.5), bold: true, color: FigColors.hi);
    drawText(canvas, '折射角 < 入射角', const Offset(40, 124), bold: true, color: FigColors.hi, size: 14, anchor: const Offset(0, 0.5));
    // 垂直入射：方向不变
    drawArrow(canvas, const Offset(268, 20), const Offset(268, 70), color: FigColors.rayEdge, width: 2, head: 7);
    drawArrow(canvas, const Offset(268, 90), const Offset(268, 128), color: FigColors.rayEdge, width: 2, head: 7);
    drawText(canvas, '垂直入射', const Offset(268, 10), anchor: const Offset(0.5, 0.5));
    drawText(canvas, '方向不变', const Offset(268, 138), anchor: const Offset(0.5, 0.5));
  }

  // 水池变浅：从上往下看池底的石子，感觉比实际浅（视深 = 实深 ÷ n）。
  void _pool(Canvas canvas) {
    const surfaceY = 70.0;
    canvas.drawRect(const Rect.fromLTRB(40, surfaceY, 280, 170), fill(FigColors.water));
    canvas.drawLine(const Offset(40, surfaceY), const Offset(280, surfaceY), stroke(FigColors.glassEdge, 2));
    const realDepth = 90.0;
    final stone = Offset(150, surfaceY + realDepth);
    const eye = Offset(172, 12);
    // 折射点：用 Snell 定律求出
    final px = refractionPointX(
      obj: Offset(stone.dx, realDepth),
      eye: Offset(eye.dx, eye.dy - surfaceY),
      n: kNWater,
    );
    final p = Offset(px, surfaceY);
    // 眼睛反向追溯折射光线：延长到石子正上方的竖线，交点就是「看到的位置」
    final t = (stone.dx - p.dx) / (p.dx - eye.dx);
    final fake = Offset(stone.dx, p.dy + (p.dy - eye.dy) * t);
    canvas.drawLine(stone, p, stroke(FigColors.rayEdge, 1.8));
    drawMidArrow(canvas, stone, p, t: 0.5);
    canvas.drawLine(p, eye, stroke(FigColors.rayEdge, 1.8));
    drawMidArrow(canvas, p, eye, t: 0.5);
    drawDashed(canvas, p, fake, color: FigColors.image, width: 1.4);
    canvas.drawCircle(stone, 6, fill(FigColors.obj));
    canvas.drawCircle(fake, 6, stroke(FigColors.image, 1.5));
    canvas.drawCircle(eye, 5, fill(FigColors.ink));
    drawText(canvas, '眼睛', eye + const Offset(12, 0), anchor: const Offset(0, 0.5));
    drawText(canvas, '石子实际位置', stone + const Offset(12, 6), anchor: const Offset(0, 0.5));
    drawText(canvas, '看起来更浅', fake + const Offset(-12, -2), anchor: const Offset(1, 0.5), color: FigColors.image, bold: true);
  }

  // 筷子斜插入水：水下部分看起来向上弯折。水下每个点的视位置 = 同一竖线上、深度 ÷ n。
  void _chopstick(Canvas canvas) {
    const surfaceY = 80.0;
    canvas.drawRect(const Rect.fromLTRB(70, surfaceY, 250, 168), fill(FigColors.water));
    canvas.drawRect(const Rect.fromLTRB(70, 20, 250, 168), stroke(FigColors.glassEdge, 1.4)..style = PaintingStyle.stroke);
    canvas.drawLine(const Offset(70, surfaceY), const Offset(250, surfaceY), stroke(FigColors.glassEdge, 2));
    // 筷子：从空气 (110, 24) 斜插到水下 (200, 150)
    const top = Offset(110, 24);
    const bottom = Offset(200, 150);
    final slope = (bottom.dx - top.dx) / (bottom.dy - top.dy);
    final enter = Offset(top.dx + slope * (surfaceY - top.dy), surfaceY);
    canvas.drawLine(top, enter, stroke(FigColors.obj, 5));
    // 水下实际位置（虚线）与看起来的位置（实线，深度缩为 1/n）
    drawDashed(canvas, enter, bottom, color: FigColors.soft, width: 2);
    final apparentBottom = Offset(bottom.dx, surfaceY + apparentDepth(bottom.dy - surfaceY, kNWater));
    canvas.drawLine(enter, apparentBottom, stroke(FigColors.obj, 5));
    drawText(canvas, '看起来折断了', const Offset(146, 34), anchor: const Offset(0, 0.5), color: FigColors.hi, bold: true);
    drawText(canvas, '真实位置', bottom + const Offset(-6, 10), anchor: const Offset(1, 0.5), color: FigColors.normal);
    drawText(canvas, '水', const Offset(86, 152), bold: true, color: FigColors.glassEdge);
  }
}

// ───────────── 4.5 光的色散 ─────────────

const List<Color> kRainbowColors = [
  Color(0xFFE53935), // 红
  Color(0xFFFB8C00), // 橙
  Color(0xFFFDD835), // 黄
  Color(0xFF43A047), // 绿
  Color(0xFF1E88E5), // 蓝
  Color(0xFF3949AB), // 靛
  Color(0xFF8E24AA), // 紫
];

/// 一条白光以 [incDeg] 射入顶角 60° 的三棱镜，七种色光的出射角（相对第二面法线）与偏折角。
/// 偏折角随折射率增大而增大：紫光偏折最多，红光最少。
List<({double outDeg, double deviationDeg})> prismSpectrum({
  double incDeg = 50,
  double apexDeg = 60,
}) => [
  for (final w in kRainbowWavelengthUm)
    prismPath(incDeg, apexDeg, glassIndex(w))!,
];

class DispersionPainter extends FigurePainter {
  const DispersionPainter({super.focus = 'prism'});

  @override
  void draw(Canvas canvas) {
    if (focus == 'rainbow') {
      _rainbow(canvas);
    } else {
      _prism(canvas);
    }
  }

  // 三棱镜：白光 → 棱镜 → 红橙黄绿蓝靛紫；右下角三个色圈叠出白色（色光三原色：红、绿、蓝）。
  // 色散角很小，图上按固定倍数放大（同一倍数，顺序和大小关系不变），课本也是这样示意。
  void _prism(Canvas canvas) {
    const apex = Offset(120, 28);
    const baseL = Offset(84, 118), baseR = Offset(156, 118);
    canvas.drawPath(
      Path()..addPolygon([apex, baseL, baseR], true),
      fill(FigColors.glass),
    );
    canvas.drawPath(Path()..addPolygon([apex, baseL, baseR], true), stroke(FigColors.glassEdge, 1.8));
    // 入射白光：从左射到左边面中点
    final hit1 = Offset.lerp(apex, baseL, 0.55)!;
    final from = hit1 + const Offset(-70, 6);
    canvas.drawLine(from, hit1, stroke(const Color(0xFF90A4AE), 3.5));
    drawMidArrow(canvas, from, hit1, t: 0.55);
    drawText(canvas, '白光', from + const Offset(-2, 12), anchor: const Offset(0.5, 0.5), bold: true);
    // 出射点：右边面上
    final hit2 = Offset.lerp(apex, baseR, 0.55)!;
    final spec = prismSpectrum();
    final mean = spec.map((e) => e.deviationDeg).reduce((a, b) => a + b) / spec.length;
    const spread = 14.0; // 色散角放大倍数（示意）
    // 出射方向：以平均偏折方向为基准，各色相对平均的差放大 spread 倍
    final baseAngle = math.atan2(36.0, 150.0); // 向棱镜底边偏折（红光偏折最少，也略向下）
    canvas.drawLine(hit1, hit2, stroke(const Color(0xFF90A4AE), 3.5));
    for (var i = 0; i < 7; i++) {
      final delta = rad((spec[i].deviationDeg - mean) * spread);
      // 偏折大的（紫）更向下偏折（朝底边方向）
      final a = baseAngle + delta;
      final end = hit2 + Offset(math.cos(a), math.sin(a)) * 150;
      canvas.drawLine(hit2, end, stroke(kRainbowColors[i], 2.2));
    }
    for (final i in [0, 6]) {
      final ang = baseAngle + rad((spec[i].deviationDeg - mean) * spread);
      final end = hit2 + Offset(math.cos(ang), math.sin(ang)) * 150;
      drawText(canvas, kRainbowNames[i], end + Offset(-8, i == 0 ? -12 : 12), color: kRainbowColors[i], bold: true);
    }
    drawText(canvas, '三棱镜', const Offset(60, 140), anchor: const Offset(0.5, 0.5));
    // 色光三原色：红、绿、蓝光叠加（加色法）：红+绿=黄，红+蓝=品红，绿+蓝=青，三色叠加=白
    const c = Offset(44, 36);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: c, width: 62, height: 52), const Radius.circular(6)), fill(const Color(0xFF111111)));
    canvas.saveLayer(Rect.fromCenter(center: c, width: 62, height: 52), Paint());
    for (final (off, col) in [
      (const Offset(-8, 6), const Color(0xFFFF0000)),
      (const Offset(8, 6), const Color(0xFF00FF00)),
      (const Offset(0, -8), const Color(0xFF0000FF)),
    ]) {
      canvas.drawCircle(c + off, 15, Paint()..color = col..blendMode = BlendMode.plus);
    }
    canvas.restore();
    drawText(canvas, '三原色', Offset(c.dx, c.dy + 36), size: 14, bold: true);
  }

  // 彩虹：太阳光穿过雨滴形成七色圆弧；旁边是电视屏幕的红绿蓝小点（三原色混出各种颜色）。
  void _rainbow(Canvas canvas) {
    const c = Offset(110, 150);
    for (var i = 0; i < 7; i++) {
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: 100 - i * 9.0),
        math.pi,
        math.pi,
        false,
        stroke(kRainbowColors[i], 8),
      );
    }
    drawText(canvas, '背对太阳，面对雨幕', const Offset(110, 16), size: 14, bold: true);
    drawText(canvas, '彩虹', const Offset(110, 128), bold: true);
    // 电视屏幕：放大看是红绿蓝三色小点
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(222, 60, 86, 60), const Radius.circular(6)),
      fill(const Color(0xFF263238)),
    );
    for (var row = 0; row < 3; row++) {
      for (var col = 0; col < 5; col++) {
        final cx = 234 + col * 16.0, cy = 76 + row * 16.0;
        for (var k = 0; k < 3; k++) {
          canvas.drawRect(
            Rect.fromLTWH(cx + k * 3.5, cy, 3, 10),
            fill([const Color(0xFFE53935), const Color(0xFF43A047), const Color(0xFF1E88E5)][k]),
          );
        }
      }
    }
    drawText(canvas, '电视屏幕放大', const Offset(258, 134), anchor: const Offset(0.5, 0.5));
    drawText(canvas, '红绿蓝小点', const Offset(262, 152), anchor: const Offset(0.5, 0.5), bold: true);
  }
}
