// 第 5 章（透镜及其应用）学页配图。课本依据见 docs/planning/physics-figures-ch245.md「第 5 章」。
// 光路由 fig_geom.dart 的薄透镜公式（1/u + 1/v = 1/f）与三条特殊光线算出，不手摆像素。
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'fig_core.dart';
import 'fig_geom.dart';

/// 在矩形 [r] 里画一张凸透镜成像光路图（单位：厘米，物高 [h]、焦距 [f]、物距 [u]）。
/// 实像画实线倒立箭头，虚像画虚线正立箭头；三条特殊光线：平行于主光轴的、过光心的、过焦点的。
/// 返回 (透镜位置 x, 图的比例尺 px/cm)，供调用者加标注。
({double lensX, double scale}) drawLensDiagram(
  Canvas canvas,
  Rect r, {
  required double u,
  required double f,
  double h = 3.5,
  bool showImage = true,
  bool showLabels = true,
  bool showMarks = true,
  bool showRays = true,
}) {
  final v = lensImageDistance(u, f);
  // 比例尺：左边要放下物和（虚）像，右边要放下像和 2F。
  final left = math.max(math.max(u, 2 * f), v != null && v < 0 ? -v : 0.0) + 1.2;
  final right = math.max(2 * f, v != null && v > 0 ? v : f) + 1;
  final scale = math.min((r.width - 44) / (left + right), r.height / (4 * h + 2));
  final cy = r.center.dy + 6;
  final lx = r.left + 22 + (r.width - 44 - (left + right) * scale) / 2 + left * scale;
  Offset p(double xCm, double yCm) => Offset(lx + xCm * scale, cy - yCm * scale);

  // 主光轴
  canvas.drawLine(Offset(r.left, cy), Offset(r.right, cy), stroke(FigColors.normal, 1));
  // 透镜（凸：两端尖、中间厚）
  final lh = math.min(r.height / 2 - 4, 3.2 * h * scale);
  final lens = Path()
    ..moveTo(lx, cy - lh)
    ..quadraticBezierTo(lx + 9, cy, lx, cy + lh)
    ..quadraticBezierTo(lx - 9, cy, lx, cy - lh);
  canvas.drawPath(lens, fill(FigColors.glass));
  canvas.drawPath(lens, stroke(FigColors.glassEdge, 1.6));
  // 焦点与二倍焦点
  if (showMarks) {
    for (final k in [-2.0, -1.0, 1.0, 2.0]) {
      final pt = p(k * f, 0);
      canvas.drawCircle(pt, 2.6, fill(FigColors.ink));
      if (showLabels) {
        drawText(canvas, k.abs() == 1 ? 'F' : '2F', pt + const Offset(11, 12), bold: true);
      }
    }
  }
  // 物：向上的箭头
  final o0 = p(-u, 0), o1 = p(-u, h);
  drawArrow(canvas, o0, o1, color: FigColors.obj, width: 3, head: 7);
  if (showLabels) drawText(canvas, '物', o1 + const Offset(-13, 0), bold: true);
  if (!showRays) return (lensX: lx, scale: scale);
  // 三条特殊光线（从物顶出发）：A 平行于主光轴 → 过右焦点；B 过光心不偏折；C 过左焦点 → 平行于主光轴。
  final tip = o1;
  final center = Offset(lx, cy);
  final rayPaint = stroke(FigColors.rayEdge, 1.4);
  final aHit = p(0, h);
  canvas.drawLine(tip, aHit, rayPaint);
  drawMidArrow(canvas, tip, aHit, t: 0.5);
  canvas.drawLine(tip, center, rayPaint);
  drawMidArrow(canvas, tip, center, t: 0.45);
  final img = lensImagePoint(u, h, f);
  if (img == null) {
    // u = f：出射光线互相平行，不成像
    final endA = p(f * 2.2, -h * 2.2 + h * 0); // A 过右焦点
    canvas.drawLine(aHit, p(2 * f, -h), rayPaint);
    canvas.drawLine(center, center + (center - tip) * 1.6, rayPaint);
    assert(endA.dx.isFinite);
    return (lensX: lx, scale: scale);
  }
  final imgPt = p(img.x, img.y);
  if (v != null && v > 0) {
    // 实像：A、B、C 三条光线交于像点
    canvas.drawLine(aHit, imgPt, rayPaint);
    drawMidArrow(canvas, aHit, imgPt, t: 0.5);
    canvas.drawLine(center, imgPt, rayPaint);
    final cy0 = -h * f / (u - f); // C 光线在透镜上的高度
    final cHit = p(0, cy0);
    canvas.drawLine(tip, cHit, rayPaint);
    canvas.drawLine(cHit, imgPt, rayPaint);
    if (showImage) {
      drawArrow(canvas, p(img.x, 0), imgPt, color: FigColors.image, width: 3, head: 7);
      if (showLabels) {
        drawText(canvas, '像', p(img.x, 0) + const Offset(15, -12), bold: true, color: FigColors.image);
      }
    }
  } else {
    // 虚像（u < f）：折射后光线发散；反向延长线交在物这一侧，得到正立放大的虚像
    final dirA = p(f, 0) - aHit;
    canvas.drawLine(aHit, aHit + dirA * 2.6, rayPaint);
    canvas.drawLine(center, center + (center - tip) * 1.8, rayPaint);
    drawDashed(canvas, aHit, imgPt, color: FigColors.image, width: 1.3);
    drawDashed(canvas, tip, imgPt, color: FigColors.image, width: 1.3);
    if (showImage) {
      drawArrow(canvas, p(img.x, 0), imgPt, color: FigColors.image, width: 3, head: 7, dashed: true);
      if (showLabels) {
        drawText(canvas, '虚像', imgPt + const Offset(0, -12), bold: true, color: FigColors.image);
      }
    }
  }
  return (lensX: lx, scale: scale);
}

// ───────────── 5.1 透镜 ─────────────

class LensConceptPainter extends FigurePainter {
  const LensConceptPainter({super.focus = 'concept'});

  @override
  void draw(Canvas canvas) {
    switch (focus) {
      case 'axis':
        _axis(canvas);
      case 'scene':
        _scene(canvas);
      case 'ask':
        _ask(canvas);
      default:
        _concept(canvas);
    }
  }

  // 凸透镜会聚、凹透镜发散：平行光线的出射高度由 y(1 − x/f) 算出（凹透镜 f 为负，发散）。
  void _concept(Canvas canvas) {
    const fPx = 56.0;
    for (var k = 0; k < 2; k++) {
      final lx = 78.0 + k * 164.0;
      const cy = 92.0;
      final f = k == 0 ? fPx : -fPx;
      canvas.drawLine(Offset(lx - 74, cy), Offset(lx + 74, cy), stroke(FigColors.normal, 1));
      // 透镜截面：凸（中间厚）/凹（中间薄）
      const h = 52.0;
      final path = Path();
      if (k == 0) {
        path
          ..moveTo(lx, cy - h)
          ..quadraticBezierTo(lx + 11, cy, lx, cy + h)
          ..quadraticBezierTo(lx - 11, cy, lx, cy - h);
      } else {
        path
          ..moveTo(lx - 7, cy - h)
          ..lineTo(lx + 7, cy - h)
          ..quadraticBezierTo(lx + 1, cy, lx + 7, cy + h)
          ..lineTo(lx - 7, cy + h)
          ..quadraticBezierTo(lx - 1, cy, lx - 7, cy - h);
      }
      canvas.drawPath(path, fill(FigColors.glass));
      canvas.drawPath(path, stroke(FigColors.glassEdge, 1.6));
      for (final y in [-30.0, -15.0, 15.0, 30.0]) {
        final a = Offset(lx - 70, cy - y);
        final b = Offset(lx, cy - y);
        canvas.drawLine(a, b, stroke(FigColors.rayEdge, 1.4));
        drawMidArrow(canvas, a, b, t: 0.5);
        const x1 = 70.0;
        final out = Offset(lx + x1, cy - parallelRayHeightAfter(y, f, x1));
        canvas.drawLine(b, out, stroke(FigColors.rayEdge, 1.4));
        drawMidArrow(canvas, b, out, t: 0.7);
        if (k == 1) {
          // 发散光线的反向延长线（虚线）交于前方的虚焦点
          drawDashed(canvas, b, Offset(lx - fPx, cy), color: FigColors.image, width: 1);
        }
      }
      final focus = Offset(lx + (k == 0 ? fPx : -fPx), cy);
      canvas.drawCircle(focus, 3, fill(FigColors.hi));
      drawText(canvas, k == 0 ? '焦点 F' : '虚焦点 F', focus + Offset(0, k == 0 ? 20 : 46), bold: true, color: FigColors.hi, background: FigColors.bg);
      drawText(canvas, k == 0 ? '凸透镜：会聚' : '凹透镜：发散', Offset(lx, 16), bold: true);
    }
  }

  // 主光轴与光心：透镜两个球面球心的连线是主光轴；光心 O 在透镜正中，过光心的光线方向不变。
  void _axis(Canvas canvas) {
    const cx = 160.0, cy = 92.0, r = 80.0, t = 18.0;
    // 两个球面：球心在轴上（凸透镜左面的球心在右边，右面的球心在左边）
    final c1 = Offset(cx - t / 2 + r, cy); // 左面的球心
    final c2 = Offset(cx + t / 2 - r, cy); // 右面的球心
    final halfH = math.sqrt(r * r - (r - t / 2) * (r - t / 2));
    final lens = Path()
      ..moveTo(cx, cy - halfH)
      ..arcToPoint(Offset(cx, cy + halfH), radius: const Radius.circular(r), clockwise: false)
      ..arcToPoint(Offset(cx, cy - halfH), radius: const Radius.circular(r), clockwise: false);
    canvas.drawPath(lens, fill(FigColors.glass));
    canvas.drawPath(lens, stroke(FigColors.glassEdge, 1.8));
    canvas.drawLine(const Offset(14, cy), const Offset(306, cy), stroke(FigColors.normal, 1.4));
    for (final c in [c1, c2]) {
      canvas.drawCircle(c, 3, fill(FigColors.ink));
    }
    // 两个球面的一部分（虚线弧）连到球心，说明「球心」是什么
    drawArc(canvas, c1, r, math.pi - 0.55, math.pi + 0.55, color: FigColors.soft, width: 1);
    drawArc(canvas, c2, r, -0.55, 0.55, color: FigColors.soft, width: 1);
    drawText(canvas, '球心', c1 + const Offset(0, 14), bold: true);
    drawText(canvas, '球心', c2 + const Offset(0, 14), bold: true);
    canvas.drawCircle(const Offset(cx, cy), 4, fill(FigColors.hi));
    drawText(canvas, '光心 O', const Offset(cx, cy - 52), bold: true, color: FigColors.hi);
    drawText(canvas, '主光轴', const Offset(40, cy - 12), bold: true);
    // 过光心的光线：直线通过
    const a = Offset(60, 44), b = Offset(260, 140);
    final m = (b.dy - a.dy) / (b.dx - a.dx);
    final a2 = Offset(60, cy + m * (60 - cx));
    final b2 = Offset(260, cy + m * (260 - cx));
    canvas.drawLine(a2, b2, stroke(FigColors.rayEdge, 1.8));
    drawMidArrow(canvas, a2, const Offset(cx, cy), t: 0.5);
    drawMidArrow(canvas, const Offset(cx, cy), b2, t: 0.5);
    drawText(canvas, '过光心的光线方向不变', const Offset(262, 168), anchor: const Offset(1, 0.5));
  }

  // 放大镜把字放大，近视眼镜（凹透镜）让脸看起来变小。
  void _scene(Canvas canvas) {
    // 左：放大镜（凸）— 圆框里是放大的字，框外是原来的小字
    canvas.drawCircle(const Offset(82, 76), 46, fill(const Color(0x333FA9F5)));
    canvas.drawCircle(const Offset(82, 76), 46, stroke(FigColors.glassEdge, 3));
    canvas.drawLine(const Offset(114, 108), const Offset(146, 140), stroke(FigColors.obj, 7));
    drawText(canvas, '光', const Offset(82, 76), size: 40, bold: true);
    drawText(canvas, '放大镜：字变大', const Offset(82, 14), bold: true);
    // 右：近视眼镜（凹）— 镜片里的脸变小
    canvas.drawCircle(const Offset(236, 76), 46, stroke(FigColors.soft, 1.2));
    // 镜外的脸：大圆；镜内的脸：同一张脸缩小
    canvas.drawCircle(const Offset(236, 76), 46, fill(const Color(0xFFFFE0B2)));
    _face(canvas, const Offset(236, 76), 46);
    canvas.drawCircle(const Offset(236, 76), 28, fill(const Color(0xFFE3F2FD)));
    _face(canvas, const Offset(236, 76), 24);
    canvas.drawCircle(const Offset(236, 76), 28, stroke(FigColors.glassEdge, 3));
    drawText(canvas, '近视眼镜：脸变小', const Offset(236, 14), bold: true);
    drawText(canvas, '凹透镜', const Offset(236, 150), color: FigColors.glassEdge, bold: true);
    drawText(canvas, '凸透镜', const Offset(82, 150), color: FigColors.glassEdge, bold: true);
  }

  void _face(Canvas canvas, Offset c, double r) {
    canvas.drawCircle(c, r, fill(const Color(0xFFFFCC80)));
    canvas.drawCircle(c + Offset(-r * 0.35, -r * 0.2), r * 0.1, fill(FigColors.ink));
    canvas.drawCircle(c + Offset(r * 0.35, -r * 0.2), r * 0.1, fill(FigColors.ink));
    canvas.drawArc(Rect.fromCircle(center: c + Offset(0, r * 0.1), radius: r * 0.45), 0.3, 2.5, false, stroke(FigColors.ink, 1));
  }

  // 小检查：只摆出平行光射向一块「透镜」，不说它是哪种。
  void _ask(Canvas canvas) {
    const lx = 150.0, cy = 90.0;
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromCenter(center: const Offset(lx, cy), width: 34, height: 104), const Radius.circular(10)),
      fill(const Color(0x223FA9F5)),
    );
    drawText(canvas, '透镜', const Offset(lx, cy), bold: true);
    for (final y in [-30.0, -10.0, 10.0, 30.0]) {
      final a = Offset(40, cy - y), b = Offset(lx - 12, cy - y);
      canvas.drawLine(a, b, stroke(FigColors.rayEdge, 1.6));
      drawMidArrow(canvas, a, b, t: 0.5);
    }
    drawText(canvas, '平行光', const Offset(76, 40), bold: true);
    drawText(canvas, '？', const Offset(236, cy), size: 28, bold: true, color: FigColors.hi);
    drawText(canvas, '光线穿过后会怎样', const Offset(236, 128), anchor: const Offset(0.5, 0.5));
  }
}

// ───────────── 5.2 / 5.3 凸透镜成像 ─────────────

/// 凸透镜成像光路。focus：far（u>2f）、mid（f<u<2f）、near（u<f）、equal2（u=2f）；
/// 加后缀 `_ask` 只画物、透镜与焦点，不画光线和像（用于小检查，不泄露答案）。
class LensImagePainter extends FigurePainter {
  const LensImagePainter({super.focus = 'far', super.value});

  @override
  void draw(Canvas canvas) {
    const f = 10.0;
    final ask = focus.endsWith('_ask');
    final kind = focus.replaceAll('_ask', '');
    final u = switch (kind) {
      'far' => 30.0,
      'mid' => 15.0,
      'near' => 6.0,
      'equal2' => 20.0,
      'drag' => value ?? 30.0,
      _ => 30.0,
    };
    if (ask) {
      _askFigure(canvas, u, f);
      return;
    }
    drawLensDiagram(canvas, const Rect.fromLTWH(8, 30, 304, 140), u: u, f: f);
    final k = lensImageKind(u, f);
    final text = switch (k) {
      LensImageKind.realReduced => '物距 u > 2f：倒立、缩小的实像',
      LensImageKind.realSame => '物距 u = 2f：倒立、等大的实像',
      LensImageKind.realEnlarged => 'f < u < 2f：倒立、放大的实像',
      LensImageKind.none => '物距 u = f：不成像',
      LensImageKind.virtualEnlarged => 'u < f：正立、放大的虚像',
    };
    drawText(canvas, text, const Offset(160, 14), bold: true);
  }

  void _askFigure(Canvas canvas, double u, double f) {
    drawLensDiagram(canvas, const Rect.fromLTWH(8, 30, 304, 140), u: u, f: f, showImage: false, showRays: false);
    drawText(canvas, '像会成在哪里？', const Offset(160, 14), bold: true, color: FigColors.hi);
  }
}

// ───────────── 5.2 三种成像 / 5.3 物距与像 ─────────────

/// 多行成像光路。focus：trio（照相机、投影仪、放大镜）、move（物距由近到远）、move_ask（只摆物距）。
class LensRowsPainter extends FigurePainter {
  const LensRowsPainter({super.focus = 'trio'});

  @override
  void draw(Canvas canvas) {
    const f = 10.0;
    final rows = switch (focus) {
      'trio' => [
          (30.0, '照相机', '倒立缩小实像'),
          (15.0, '投影仪', '倒立放大实像'),
          (6.0, '放大镜', '正立放大虚像'),
        ],
      'move_ask' => [
          (15.0, '物距小', ''),
          (30.0, '物距大', ''),
        ],
      _ => [
          (6.0, '物在焦点内', '虚像'),
          (15.0, '物距小', '像大'),
          (30.0, '物距大', '像小'),
        ],
    };
    final ask = focus.endsWith('_ask');
    final n = rows.length;
    final rh = 176.0 / n;
    for (var i = 0; i < n; i++) {
      final (u, a, b) = rows[i];
      final top = 2 + i * rh;
      drawLensDiagram(
        canvas,
        Rect.fromLTWH(112, top, 206, rh),
        u: u,
        f: f,
        h: 3,
        showLabels: false,
        showMarks: false,
        showImage: !ask,
        showRays: !ask,
      );
      drawText(canvas, a, Offset(54, top + rh / 2 - 9), bold: true);
      if (b.isNotEmpty) drawText(canvas, b, Offset(54, top + rh / 2 + 10), size: 14, color: FigColors.image, bold: true);
      if (i < n - 1) canvas.drawLine(Offset(6, top + rh), Offset(314, top + rh), stroke(FigColors.soft, 0.6));
    }
  }
}

// ───────────── 5.4 眼睛与眼镜 ─────────────

/// 眼睛光路。focus：normal / myopia / hyperopia（未矫正）；myopia_fix / hyper_fix（戴眼镜）；both（左近视戴凹、右远视戴凸）；
/// accommodate（看远处与看近处，晶状体厚薄不同）；ask（近视眼看远处，不画眼镜）。
class EyePainter extends FigurePainter {
  const EyePainter({super.focus = 'normal'});

  static const double _retina = 130; // 晶状体到视网膜的距离（图上单位）
  static const double _lensX = 110;
  static const double _glassX = 30;

  @override
  void draw(Canvas canvas) {
    switch (focus) {
      case 'both':
        _eye(canvas, const Offset(14, 100), 0.58, fEye: 100, withGlass: true, title: '近视眼：凹透镜');
        _eye(canvas, const Offset(168, 100), 0.58, fEye: 170, withGlass: true, title: '远视眼：凸透镜');
      case 'myopia_fix':
        _eye(canvas, const Offset(30, 96), 1.0, fEye: 100, withGlass: true, title: '近视眼戴凹透镜后，像成在视网膜上');
      case 'hyper_fix':
        _eye(canvas, const Offset(30, 96), 1.0, fEye: 170, withGlass: true, title: '远视眼戴凸透镜后，像成在视网膜上');
      case 'hyperopia':
        _eye(canvas, const Offset(30, 96), 1.0, fEye: 170, title: '远视眼：像成在视网膜后');
      case 'normal':
        _eye(canvas, const Offset(30, 96), 1.0, fEye: _retina, title: '正常眼：像成在视网膜上');
      case 'accommodate':
        _accommodate(canvas);
      case 'ask':
        _eye(canvas, const Offset(30, 96), 1.0, fEye: 100, title: '近视眼看远处', ask: true);
      default:
        _eye(canvas, const Offset(30, 96), 1.0, fEye: 100, title: '近视眼：像成在视网膜前');
    }
  }

  void _eyeball(Canvas canvas, Offset Function(double, double) w, double s) {
    final path = Path();
    for (var i = 0; i <= 72; i++) {
      final a = i / 72 * math.pi * 2;
      final p = w(155 + 85 * math.cos(a), 62 * math.sin(a));
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(path, fill(const Color(0xFFFFF3E0)));
    canvas.drawPath(path, stroke(FigColors.ink, 1.4));
    // 视网膜：眼球后壁一段粗弧
    final ret = Path();
    for (var i = 0; i <= 20; i++) {
      final a = -0.9 + 1.8 * i / 20;
      final p = w(155 + 85 * math.cos(a), 62 * math.sin(a));
      i == 0 ? ret.moveTo(p.dx, p.dy) : ret.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(ret, stroke(FigColors.image, 4));
  }

  void _lens(Canvas canvas, Offset c, double halfH, double halfW, {bool concave = false}) {
    final path = Path();
    if (!concave) {
      path
        ..moveTo(c.dx, c.dy - halfH)
        ..quadraticBezierTo(c.dx + halfW * 2, c.dy, c.dx, c.dy + halfH)
        ..quadraticBezierTo(c.dx - halfW * 2, c.dy, c.dx, c.dy - halfH);
    } else {
      path
        ..moveTo(c.dx - halfW, c.dy - halfH)
        ..lineTo(c.dx + halfW, c.dy - halfH)
        ..quadraticBezierTo(c.dx, c.dy, c.dx + halfW, c.dy + halfH)
        ..lineTo(c.dx - halfW, c.dy + halfH)
        ..quadraticBezierTo(c.dx, c.dy, c.dx - halfW, c.dy - halfH);
    }
    canvas.drawPath(path, fill(FigColors.glass));
    canvas.drawPath(path, stroke(FigColors.glassEdge, 1.6));
  }

  void _eye(
    Canvas canvas,
    Offset o,
    double s, {
    required double fEye,
    bool withGlass = false,
    required String title,
    bool ask = false,
  }) {
    Offset w(double x, double y) => o + Offset(x * s, -y * s);
    _eyeball(canvas, w, s);
    // 晶状体：越凸（焦距越短）越厚
    _lens(canvas, w(_lensX, 0), 30 * s, (300 / fEye + 2) * s);
    double? glassF;
    if (withGlass) {
      final gf = correctionLensFocal(fEye: fEye, retina: _retina, gap: _lensX - _glassX);
      glassF = gf;
      _lens(canvas, w(_glassX, 0), 36 * s, 5 * s, concave: gf < 0);
    }
    canvas.drawLine(w(-20, 0), w(240, 0), stroke(FigColors.normal, 0.8));
    // 远处物体来的平行光
    for (final y0 in [-22.0, 22.0]) {
      var r = RayState(-20, y0, 0);
      final pts = <Offset>[w(-20, y0)];
      if (glassF != null) {
        r = r.throughLens(_glassX, glassF);
        pts.add(w(_glassX, r.y));
      }
      r = r.throughLens(_lensX, fEye);
      pts.add(w(_lensX, r.y));
      final end = r.advance(240);
      if (!ask) pts.add(w(240, end.y)); // 提问图只画到晶状体
      for (var i = 0; i < pts.length - 1; i++) {
        canvas.drawLine(pts[i], pts[i + 1], stroke(FigColors.rayEdge, 1.4));
      }
      drawMidArrow(canvas, pts[0], pts[1], t: 0.5);
      if (!ask) {
        final cross = r.axisCrossing();
        if (cross != null && cross > 240) {
          drawDashed(canvas, pts.last, w(cross, 0), color: FigColors.soft, width: 1);
        }
      }
    }
    if (ask) {
      // 提问图：光线只画到晶状体，后面留问号，让学生自己判断像成在哪
      drawText(canvas, '？', w(_lensX + 70, 0), size: 22, bold: true, color: FigColors.hi);
    }
    if (!ask) {
      final cond = withGlass ? EyeCondition.normal : eyeCondition(fEye, _retina);
      final eff = withGlass
          ? _retina
          : fEye;
      final spot = _lensX + (withGlass ? _retina : eff);
      canvas.drawCircle(w(spot, 0), 3.5 * math.max(s, 0.8), fill(FigColors.hi));
      if (s >= 1) {
        final tag = switch (cond) {
          EyeCondition.myopia => '像落在视网膜前',
          EyeCondition.hyperopia => '像落在视网膜后（虚线）',
          EyeCondition.normal => '像落在视网膜上',
        };
        drawText(canvas, tag, const Offset(160, 172), bold: true, color: FigColors.hi);
      }
    }
    if (s >= 1) {
      drawText(canvas, '晶状体', w(_lensX + 14, -42), size: 14);
      drawText(canvas, '视网膜', w(246, -30), size: 14, bold: true, color: FigColors.image, anchor: const Offset(0, 0.5));
      if (withGlass) drawText(canvas, '眼镜', w(_glassX, -48), size: 14);
      drawText(canvas, '远处来的平行光', w(-14, 46), size: 14, anchor: const Offset(0, 0.5));
    }
    drawText(canvas, title, Offset(o.dx + 120 * s, o.dy - 74 * s - (s < 1 ? 8 : 4)), bold: true, size: s < 1 ? 15 : 16);
  }

  void _accommodate(Canvas canvas) {
    for (var k = 0; k < 2; k++) {
      final near = k == 1;
      final ox = 10.0 + k * 160;
      const s = 0.5;
      Offset w(double x, double y) => Offset(ox, 100) + Offset(x * s, -y * s);
      _eyeball(canvas, w, s);
      final f = near ? eyeFocalForObject(110, _retina) : _retina;
      _lens(canvas, w(_lensX, 0), 30 * s, (1200 / f - 4) * s);
      canvas.drawLine(w(-20, 0), w(240, 0), stroke(FigColors.normal, 0.8));
      for (final y in [-18.0, 18.0]) {
        // 近处物点在晶状体前 180 处，光线发散；远处物点光线平行
        final r0 = near ? RayState(_lensX - 110, 0, y / 110) : RayState(-20, y, 0);
        final r = r0.advance(_lensX).throughLens(_lensX, f);
        final start = near ? w(0, 0) : w(-20, y);
        final mid = w(_lensX, r0.advance(_lensX).y);
        final end = w(240, r.advance(240).y);
        canvas.drawLine(start, mid, stroke(FigColors.rayEdge, 1.3));
        canvas.drawLine(mid, end, stroke(FigColors.rayEdge, 1.3));
      }
      canvas.drawCircle(w(240, 0), 3, fill(FigColors.hi));
      if (near) canvas.drawCircle(w(0, 0), 3, fill(FigColors.obj));
      drawText(canvas, near ? '看近处：晶状体变厚' : '看远处：晶状体变薄', Offset(ox + 78, 24), bold: true);
      drawText(canvas, near ? '近处物点发出的光发散' : '远处来的光近似平行', Offset(ox + 78, 150), size: 14);
    }
  }
}

// ───────────── 5.5 望远镜 ─────────────

/// 开普勒望远镜光路：物镜焦距 [fObj]，目镜焦距 [fEye]；来自远处、与光轴夹角 θ 的平行光。
class TelescopePainter extends FigurePainter {
  const TelescopePainter({super.focus = 'path'});

  static const double fObj = 110;
  static const double fEyepiece = 40;
  static const double thetaDeg = 5;
  static const double objX = 60;

  @override
  void draw(Canvas canvas) {
    const cy = 92.0;
    const eyeX = objX + fObj + fEyepiece;
    Offset w(double x, double y) => Offset(x, cy - y);
    canvas.drawLine(w(10, 0), w(300, 0), stroke(FigColors.normal, 1));
    for (final x in [objX, eyeX]) {
      final big = x == objX;
      final h = big ? 52.0 : 30.0;
      final path = Path()
        ..moveTo(x, cy - h)
        ..quadraticBezierTo(x + (big ? 6 : 8), cy, x, cy + h)
        ..quadraticBezierTo(x - (big ? 6 : 8), cy, x, cy - h);
      canvas.drawPath(path, fill(FigColors.glass));
      canvas.drawPath(path, stroke(FigColors.glassEdge, 1.6));
    }
    drawText(canvas, '物镜', w(objX, -62), bold: true);
    drawText(canvas, '目镜', w(eyeX, -44), bold: true);
    // 平行光（来自远处、向下偏斜 θ）：三条，经物镜后会聚在焦平面，再被目镜变成平行光
    final slope0 = -math.tan(thetaDeg * math.pi / 180);
    for (final y0 in [30.0, 6.0, -18.0]) {
      var r = RayState(14, y0 + 0, slope0);
      final atObj = r.advance(objX);
      r = atObj.throughLens(objX, fObj);
      final atEye = r.advance(eyeX);
      final out = atEye.throughLens(eyeX, fEyepiece);
      final endX = 296.0;
      final end = out.advance(endX);
      canvas.drawLine(w(14, y0), w(objX, atObj.y), stroke(FigColors.rayEdge, 1.3));
      drawMidArrow(canvas, w(14, y0), w(objX, atObj.y), t: 0.5);
      canvas.drawLine(w(objX, atObj.y), w(eyeX, atEye.y), stroke(FigColors.rayEdge, 1.3));
      canvas.drawLine(w(eyeX, atEye.y), w(endX, end.y), stroke(FigColors.rayEdge, 1.3));
    }
    // 中间像：物镜焦平面上，高度 f·tanθ（倒立、缩小）
    final hMid = telescopeIntermediateHeight(fObj, thetaDeg);
    const imgX = objX + fObj;
    drawArrow(canvas, w(imgX, 0), w(imgX, -hMid), color: FigColors.image, width: 3, head: 6);
    drawText(canvas, '物镜成的像（倒立、缩小）', w(imgX, -58), size: 14, bold: true, color: FigColors.image);
    // 视角：入射夹角与出射夹角
    final exit = telescopeExitAngleDeg(fObj, fEyepiece, thetaDeg);
    final exitSlope = math.tan(exit * math.pi / 180);
    drawText(canvas, '远处来的平行光', const Offset(8, 28), size: 14, anchor: const Offset(0, 0.5));
    drawText(canvas, '出目镜后夹角变大', const Offset(312, 28), size: 14, anchor: const Offset(1, 0.5));
    assert(exitSlope > 0);
    drawText(canvas, '望远镜光路', const Offset(160, 12), bold: true);
    drawText(canvas, '物镜成缩小的实像，目镜放大它，视角变大', const Offset(160, 170), size: 14);
  }
}
