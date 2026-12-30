// 化学课页「学」第一屏的情境舞台（C-IN-337）：背景是情景图（按 SceneAssets 登记取图，
// 图未到位时先用主题色），实验装置、微观粒子这类要求精确的内容一律由代码画，
// 叠在舞台右侧中下部的空位上（图里不画装置）。没有登记装置的课只出背景。
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// 舞台设计宽高（像素），叠加物按它换算比例，与数学舞台同尺寸。
const double kStageW = 960;
const double kStageH = 400;

/// 装置所在区域占舞台宽高的比例：右侧中下部。
const Rect kApparatusArea = Rect.fromLTRB(0.50, 0.30, 0.97, 0.97);

/// 哪些课要叠装置（课 id 如 u02.l3）。新增课只需在这里加一行并写对应的 painter。
const Map<String, ApparatusKind> kStageApparatus = {
  'u02.l3': ApparatusKind.heatSolidWaterCollect,
};

enum ApparatusKind { heatSolidWaterCollect }

/// 舞台：[background] 为情景图（可空），[lessonId] 如 u02.l3。
class ChemLessonStage extends StatelessWidget {
  const ChemLessonStage({super.key, required this.lessonId, this.background});

  final String lessonId;
  final Widget? background;

  @override
  Widget build(BuildContext context) {
    final kind = kStageApparatus[lessonId];
    return LayoutBuilder(
      builder: (context, box) {
        const ratio = kStageW / kStageH;
        final maxH = box.hasBoundedHeight ? box.maxHeight : double.infinity;
        final sw = math.min(box.maxWidth, maxH * ratio);
        return Align(
          child: SizedBox(
            key: const Key('chem-stage-box'),
            width: sw,
            height: sw / ratio,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  background ??
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(0xFFD9F2E3), Color(0xFFB9E4CF)],
                          ),
                        ),
                      ),
                  if (kind != null)
                    Positioned.fromRelativeRect(
                      rect: RelativeRect.fromLTRB(
                        kApparatusArea.left * sw,
                        kApparatusArea.top * sw / ratio,
                        (1 - kApparatusArea.right) * sw,
                        (1 - kApparatusArea.bottom) * sw / ratio,
                      ),
                      child: CustomPaint(
                        key: Key('chem-stage-apparatus-${kind.name}'),
                        painter: _ApparatusPainter(kind),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ApparatusPainter extends CustomPainter {
  _ApparatusPainter(this.kind);
  final ApparatusKind kind;

  @override
  void paint(Canvas canvas, Size size) {
    switch (kind) {
      case ApparatusKind.heatSolidWaterCollect:
        _heatSolidWater(canvas, size);
    }
  }

  /// 加热高锰酸钾制氧、排水法收集（课本 P44 装置）：铁架台 + 铁夹（夹在离管口约 1/3 处）
  /// 固定略向下倾斜的试管；管底平铺紫黑色高锰酸钾；管口一团棉花、带导管的单孔橡皮塞；
  /// 酒精灯外焰对着药品部位；导管经水槽伸到倒扣集气瓶的瓶口附近，瓶内上气下水。
  /// 线条用柔和的蓝灰细线，加玻璃高光，与五科插画的柔和风格一致。
  void _heatSolidWater(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    Offset p(double x, double y) => Offset(x * w, y * h);
    final lw = math.max(1.2, h * 0.007);
    Paint line(Color c, [double k = 1]) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = lw * k
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    Paint fill(Color c) => Paint()..color = c;
    const edge = Color(0xFF7F9ABF); // 玻璃边线（蓝灰）
    const glass = Color(0x55D6EBFF);
    const metal = Color(0xFF8B98AD);
    const waterC = Color(0xFF8FD0F2);

    // ---- 铁架台：底座 + 立杆 ----
    final poleX = 0.06;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(0, 0.955 * h, 0.30 * w, 0.985 * h),
        Radius.circular(h * .015),
      ),
      fill(metal),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(
          poleX * w - h * .012,
          0.16 * h,
          poleX * w + h * .012,
          0.96 * h,
        ),
        Radius.circular(h * .01),
      ),
      fill(metal),
    );

    // ---- 水槽与水 ----
    final trough = Rect.fromLTRB(0.50 * w, 0.74 * h, 0.98 * w, 0.96 * h);
    final troughRR = RRect.fromRectAndCorners(
      trough,
      bottomLeft: Radius.circular(h * .05),
      bottomRight: Radius.circular(h * .05),
    );
    canvas.drawRRect(troughRR, fill(glass));
    final waterTop = 0.80 * h;
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        Rect.fromLTRB(trough.left, waterTop, trough.right, trough.bottom),
        bottomLeft: Radius.circular(h * .05),
        bottomRight: Radius.circular(h * .05),
      ),
      fill(waterC.withValues(alpha: .55)),
    );
    canvas.drawRRect(troughRR, line(edge));

    // ---- 集气瓶：倒扣，瓶口在水面下；瓶内下方是水、上方是收集到的氧气 ----
    final jar = Rect.fromLTRB(0.66 * w, 0.34 * h, 0.86 * w, 0.87 * h);
    final cr = h * .06;
    final jarPath = Path()
      ..moveTo(jar.left, jar.bottom)
      ..lineTo(jar.left, jar.top + cr)
      ..quadraticBezierTo(jar.left, jar.top, jar.left + cr, jar.top)
      ..lineTo(jar.right - cr, jar.top)
      ..quadraticBezierTo(jar.right, jar.top, jar.right, jar.top + cr)
      ..lineTo(jar.right, jar.bottom);
    final level = 0.56 * h; // 瓶内水面（水面以上是气体）
    canvas.save();
    canvas.clipPath(Path.from(jarPath)..close());
    canvas.drawRect(jar, fill(const Color(0x66EAF6FF)));
    canvas.drawRect(
      Rect.fromLTRB(jar.left, level, jar.right, jar.bottom),
      fill(waterC.withValues(alpha: .8)),
    );
    canvas.drawLine(
      Offset(jar.left, level),
      Offset(jar.right, level),
      line(const Color(0xCCFFFFFF), 1.4),
    );
    canvas.restore();
    canvas.drawPath(jarPath, line(edge));
    // 玻璃高光
    canvas.drawLine(
      Offset(jar.left + w * .018, jar.top + h * .07),
      Offset(jar.left + w * .018, level - h * .05),
      line(const Color(0xCCFFFFFF), 2),
    );

    // ---- 酒精灯：外焰对着药品部位 ----
    final cx = 0.19 * w;
    final lampBody = RRect.fromRectAndRadius(
      Rect.fromLTRB(cx - 0.07 * w, 0.80 * h, cx + 0.07 * w, 0.95 * h),
      Radius.circular(h * .05),
    );
    canvas.drawRRect(lampBody, fill(const Color(0x66D6EBFF)));
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(
          cx - 0.07 * w + 2,
          0.87 * h,
          cx + 0.07 * w - 2,
          0.95 * h - 2,
        ),
        Radius.circular(h * .04),
      ),
      fill(const Color(0x55FFE08A)),
    );
    canvas.drawRRect(lampBody, line(edge));
    final neck = Path()
      ..moveTo(cx - 0.03 * w, 0.80 * h)
      ..lineTo(cx - 0.02 * w, 0.75 * h)
      ..lineTo(cx + 0.02 * w, 0.75 * h)
      ..lineTo(cx + 0.03 * w, 0.80 * h);
    canvas.drawPath(neck, fill(const Color(0x66D6EBFF)));
    canvas.drawPath(neck, line(edge));
    canvas.drawRect(
      Rect.fromLTRB(cx - 0.012 * w, 0.715 * h, cx + 0.012 * w, 0.75 * h),
      fill(const Color(0xFF6B7A90)),
    );
    final flame = Path()
      ..moveTo(cx, 0.715 * h)
      ..cubicTo(
        cx - 0.032 * w,
        0.68 * h,
        cx - 0.018 * w,
        0.62 * h,
        cx,
        0.49 * h,
      )
      ..cubicTo(
        cx + 0.018 * w,
        0.62 * h,
        cx + 0.032 * w,
        0.68 * h,
        cx,
        0.715 * h,
      );
    canvas.drawPath(flame, fill(const Color(0xCCFFB357)));
    canvas.drawPath(
      Path()
        ..moveTo(cx, 0.715 * h)
        ..cubicTo(
          cx - 0.014 * w,
          0.69 * h,
          cx - 0.008 * w,
          0.66 * h,
          cx,
          0.60 * h,
        )
        ..cubicTo(
          cx + 0.008 * w,
          0.66 * h,
          cx + 0.014 * w,
          0.69 * h,
          cx,
          0.715 * h,
        ),
      fill(const Color(0xCCFFE9A8)),
    );

    // ---- 试管（局部坐标：x 轴沿管，原点在封闭端中心）----
    final c0 = p(0.12, 0.40);
    const ang = 0.20; // 管口朝右下，略向下倾斜
    final tl = w * 0.40; // 试管长
    final r = h * 0.065; // 半径
    Offset toWorld(double lx, double ly) =>
        c0 +
        Offset(
          lx * math.cos(ang) - ly * math.sin(ang),
          lx * math.sin(ang) + ly * math.cos(ang),
        );
    canvas.save();
    canvas.translate(c0.dx, c0.dy);
    canvas.rotate(ang);
    final tube = Path()
      ..moveTo(tl, -r)
      ..lineTo(0, -r)
      ..arcToPoint(Offset(0, r), radius: Radius.circular(r), clockwise: false)
      ..lineTo(tl, r);
    canvas.drawPath(
      Path.from(tube)
        ..lineTo(tl, -r)
        ..close(),
      fill(glass),
    );
    // 高锰酸钾：紫黑色，平铺在试管底部（靠封闭端、贴下壁）
    final drug = Path()
      ..moveTo(r * .25, r * .45)
      ..lineTo(tl * .42, r * .45)
      ..lineTo(tl * .42, r - lw)
      ..lineTo(r * .05, r - lw)
      ..arcToPoint(
        Offset(r * .25, r * .15),
        radius: Radius.circular(r),
        clockwise: true,
      )
      ..close();
    canvas.drawPath(drug, fill(const Color(0xFF4A2760)));
    // 棉花：塞在管口内、橡皮塞前
    for (final o in [
      Offset(tl * .77, -r * .35),
      Offset(tl * .81, r * .35),
      Offset(tl * .85, -r * .1),
      Offset(tl * .79, r * .1),
    ]) {
      canvas.drawCircle(o, r * .5, fill(const Color(0xFFFFFFFF)));
    }
    // 导管穿过橡皮塞，管内只露出一点
    final tubeW = math.max(3.0, h * .02);
    canvas.drawLine(
      Offset(tl * .90, 0),
      Offset(tl * 1.06, 0),
      Paint()
        ..color = edge
        ..strokeWidth = tubeW
        ..strokeCap = StrokeCap.butt,
    );
    canvas.drawLine(
      Offset(tl * .90, 0),
      Offset(tl * 1.06, 0),
      Paint()
        ..color = const Color(0xFFEAF6FF)
        ..strokeWidth = tubeW - lw * 1.6
        ..strokeCap = StrokeCap.butt,
    );
    // 单孔橡皮塞（梯形，外大内小）
    final stopper = Path()
      ..moveTo(tl * .96, -r * .78)
      ..lineTo(tl * 1.04, -r * 1.05)
      ..lineTo(tl * 1.04, r * 1.05)
      ..lineTo(tl * .96, r * .78)
      ..close();
    canvas.drawPath(stopper, fill(const Color(0xFFC98A5E)));
    canvas.drawLine(
      Offset(tl * 1.04, -tubeW / 2),
      Offset(tl * 1.07, -tubeW / 2),
      line(const Color(0xFF9C6A44), 1),
    );
    // 试管线和高光
    canvas.drawPath(tube, line(edge));
    canvas.drawLine(
      Offset(r * .8, -r * .55),
      Offset(tl * .74, -r * .55),
      line(const Color(0xCCFFFFFF), 2),
    );
    // 铁夹：夹在离管口约 1/3 处
    final cl = tl * (1 - 1 / 3);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(cl - tl * .028, -r - 3, cl + tl * .028, r + 3),
        const Radius.circular(3),
      ),
      fill(const Color(0xFF6F7C92)),
    );
    canvas.restore();
    // 铁夹：夹子上方一根短杆向上，再水平连到立杆中段的固定夹（杆在试管上方，不穿过管）
    final clampTop = toWorld(cl, -r - 3);
    final yArm = c0.dy - r - h * .07;
    final arm = Path()
      ..moveTo(clampTop.dx, clampTop.dy)
      ..lineTo(clampTop.dx, yArm)
      ..lineTo(poleX * w, yArm);
    canvas.drawPath(arm, line(metal, 2.6));
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(poleX * w, yArm),
          width: h * .07,
          height: h * .05,
        ),
        Radius.circular(h * .012),
      ),
      fill(const Color(0xFF6F7C92)),
    );

    // ---- 导管：出塞后向右，越过水槽壁，沿水下绕到集气瓶口，伸进瓶口附近 ----
    final out = toWorld(tl * 1.07, 0);
    final down = Offset(0.57 * w, out.dy + h * .03);
    final bottomY = 0.915 * h;
    final inX = (jar.left + jar.right) / 2;
    final endY = jar.bottom - h * .09; // 只伸进瓶口一点
    final pipe = Path()
      ..moveTo(out.dx, out.dy)
      ..lineTo(down.dx, down.dy)
      ..lineTo(down.dx, bottomY)
      ..lineTo(inX, bottomY)
      ..lineTo(inX, endY);
    canvas.drawPath(pipe, line(edge, 3.4));
    canvas.drawPath(pipe, line(const Color(0xFFEAF6FF), 1.8));
    // 气泡：从导管口升进瓶内
    for (var i = 0; i < 3; i++) {
      canvas.drawCircle(
        Offset(inX + (i - 1) * w * .012, endY - h * (.05 + i * .06)),
        h * (.016 - i * .002),
        fill(const Color(0xCCFFFFFF)),
      );
    }
  }

  @override
  bool shouldRepaint(_ApparatusPainter o) => o.kind != kind;
}
