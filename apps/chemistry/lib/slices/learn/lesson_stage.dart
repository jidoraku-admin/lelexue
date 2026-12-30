// 化学课页「学」第一屏的情境舞台（C-IN-337）：背景是情景图（按 SceneAssets 登记取图，
// 图未到位时先用主题色），实验装置、微观粒子这类要求精确的内容一律由代码画，
// 叠在舞台右侧中下部的空位上（图里不画装置）。没有登记装置的课只出背景。
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// 舞台设计宽高（像素），叠加物按它换算比例，与数学舞台同尺寸。
const double kStageW = 960;
const double kStageH = 400;

/// 装置所在区域占舞台宽高的比例：右侧中下部。
/// 手机：装置几乎占满卡片宽度。
const Rect kApparatusAreaNarrow = Rect.fromLTRB(0.03, 0.04, 0.97, 0.97);
const Rect kApparatusArea = Rect.fromLTRB(0.40, 0.14, 0.98, 0.97);

/// 哪些课要叠装置（课 id 如 u02.l3）。新增课只需在这里加一行并写对应的 painter。
const Map<String, ApparatusKind> kStageApparatus = {
  'u02.l3': ApparatusKind.heatSolidWaterCollect,
  'u02.a1': ApparatusKind.heatSolidWaterCollect,
  'u04.l2': ApparatusKind.electrolysis,
  'u04.a2': ApparatusKind.electrolysis,
  'u06.l3': ApparatusKind.co2Prep,
  'u06.a3': ApparatusKind.co2Prep,
  'u04.x3': ApparatusKind.purifier,
  'u05.x4': ApparatusKind.oxyMaker,
  'u07.a4': ApparatusKind.burnBlocks,
  'u07.l1': ApparatusKind.burnCopper,
};

enum ApparatusKind {
  heatSolidWaterCollect,
  electrolysis,
  co2Prep,
  purifier,
  oxyMaker,
  burnCopper,
  burnBlocks,
}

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
        // 手机（窄屏）：卡片加高，装置占满卡片宽度，场景图只作淡背景
        final narrow = box.maxWidth < 600;
        final ratio = narrow ? 1.25 : kStageW / kStageH;
        final area = narrow ? kApparatusAreaNarrow : kApparatusArea;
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
                  Opacity(
                    opacity: narrow ? 0.45 : 1,
                    child:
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
                  ),
                  if (kind != null)
                    Positioned.fromRelativeRect(
                      rect: RelativeRect.fromLTRB(
                        area.left * sw,
                        area.top * sw / ratio,
                        (1 - area.right) * sw,
                        (1 - area.bottom) * sw / ratio,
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
      case ApparatusKind.electrolysis:
        _electrolysis(canvas, size);
      case ApparatusKind.co2Prep:
        _co2Prep(canvas, size);
      case ApparatusKind.purifier:
        _purifier(canvas, size);
      case ApparatusKind.oxyMaker:
        _oxyMaker(canvas, size);
      case ApparatusKind.burnCopper:
        _burnCopper(canvas, size);
      case ApparatusKind.burnBlocks:
        _burnBlocks(canvas, size);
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
    final lw = math.max(1.6, h * 0.012);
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
    final jar = Rect.fromLTRB(0.64 * w, 0.30 * h, 0.88 * w, 0.87 * h);
    final jarPath = _jarOutline(jar, true);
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
    _jarMouth(canvas, jar, true, h, edge);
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

  /// 集气瓶轮廓：宽身、平肩、短颈、口沿外翻；[inv] 为倒扣（瓶口朝下）。
  /// 返回闭合区域路径（瓶口那一端开口，不封）。
  Path _jarOutline(Rect r, bool inv) {
    double my(double y) => inv ? r.top + r.bottom - y : y;
    final cx = r.center.dx;
    final nw = r.width * .24; // 瓶颈半宽
    final sh = r.height * .20; // 肩高
    final cr = r.height * .05;
    final path = Path()
      ..moveTo(cx - nw, my(r.top))
      ..lineTo(cx - nw, my(r.top + sh * .45))
      ..quadraticBezierTo(
        r.left,
        my(r.top + sh * .45),
        r.left,
        my(r.top + sh * 1.2),
      )
      ..lineTo(r.left, my(r.bottom - cr))
      ..quadraticBezierTo(r.left, my(r.bottom), r.left + cr, my(r.bottom))
      ..lineTo(r.right - cr, my(r.bottom))
      ..quadraticBezierTo(r.right, my(r.bottom), r.right, my(r.bottom - cr))
      ..lineTo(r.right, my(r.top + sh * 1.2))
      ..quadraticBezierTo(
        r.right,
        my(r.top + sh * .45),
        cx + nw,
        my(r.top + sh * .45),
      )
      ..lineTo(cx + nw, my(r.top));
    return path;
  }

  /// 瓶口：外翻的口沿，口沿面是磨砂的（浅灰色加细斜纹）。
  void _jarMouth(Canvas canvas, Rect r, bool inv, double h, Color edge) {
    double my(double y) => inv ? r.top + r.bottom - y : y;
    final cx = r.center.dx;
    final nw = r.width * .24;
    final lip = Rect.fromLTRB(
      cx - nw - r.width * .06,
      math.min(my(r.top), my(r.top + h * .035)),
      cx + nw + r.width * .06,
      math.max(my(r.top), my(r.top + h * .035)),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(lip, Radius.circular(h * .01)),
      _fl(const Color(0xFFE3E9F1)),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(lip, Radius.circular(h * .01)),
      _ln(h, edge),
    );
    final hatch = _ln(h, const Color(0xFFB4BFCF), .5);
    for (
      var x = lip.left + lip.width * .1;
      x < lip.right - lip.width * .05;
      x += lip.width * .12
    ) {
      canvas.drawLine(
        Offset(x, lip.top + lip.height * .2),
        Offset(x + lip.width * .05, lip.bottom - lip.height * .2),
        hatch,
      );
    }
  }

  Paint _ln(double w, Color c, [double k = 1]) => Paint()
    ..color = c
    ..style = PaintingStyle.stroke
    ..strokeWidth = math.max(1.6, w * 0.012) * k
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;
  Paint _fl(Color c) => Paint()..color = c;

  /// 自制简易净水器（课本实践活动）：去底的塑料瓶倒置，瓶口朝下，由铁架台的铁圈托住；
  /// 瓶内自下而上依次是蓬松棉、活性炭、石英砂、小卵石，上面倒入浑浊的水；
  /// 瓶口滴下的清水落进下面的烧杯。
  void _purifier(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    const edge = Color(0xFF7F9ABF);
    const glass = Color(0x55D6EBFF);
    const metal = Color(0xFF8E9BB0);
    final line = _ln(h, edge);

    // 铁架台：底座、立杆、水平铁圈臂
    final poleX = 0.12 * w;
    canvas.drawLine(
      Offset(0.04 * w, 0.96 * h),
      Offset(0.30 * w, 0.96 * h),
      _ln(h, metal, 2.2),
    );
    canvas.drawLine(
      Offset(poleX, 0.96 * h),
      Offset(poleX, 0.06 * h),
      _ln(h, metal, 1.6),
    );

    // 瓶：宽身、倒置、上口敞开，下面是收窄的瓶颈（瓶口朝下）
    final cx = 0.52 * w;
    final bw = 0.30 * w; // 瓶身宽
    final top = 0.10 * h;
    final shoulderY = 0.52 * h;
    final neckW = 0.07 * w;
    final neckBottom = 0.62 * h;
    final bottle = Path()
      ..moveTo(cx - bw / 2, top)
      ..lineTo(cx - bw / 2, shoulderY)
      ..lineTo(cx - neckW / 2, shoulderY + 0.09 * h)
      ..lineTo(cx - neckW / 2, neckBottom)
      ..lineTo(cx + neckW / 2, neckBottom)
      ..lineTo(cx + neckW / 2, shoulderY + 0.09 * h)
      ..lineTo(cx + bw / 2, shoulderY)
      ..lineTo(cx + bw / 2, top);
    // 铁圈：托在瓶肩的锥形部分，圈比此处瓶身略宽；圈臂从立杆水平伸来，接在圈的左端
    final ringY = shoulderY + 0.025 * h;
    final coneW = bw - (bw - neckW) * (0.025 / 0.09);
    final ringL = cx - coneW / 2 - 0.012 * w;
    final ringR = cx + coneW / 2 + 0.012 * w;
    canvas.drawLine(
      Offset(poleX, ringY),
      Offset(ringL, ringY),
      _ln(h, metal, 1.6),
    );
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset(poleX, ringY),
        width: 0.03 * w,
        height: 0.035 * h,
      ),
      _fl(metal),
    );

    // 瓶内各层（先画填充，再画瓶壁）
    canvas.save();
    canvas.clipPath(bottle..close());
    Rect band(double y0, double y1) =>
        Rect.fromLTRB(cx - bw / 2, y0, cx + bw / 2, y1);
    final cotton = band(0.46 * h, 0.64 * h); // 蓬松棉（含瓶肩斜面）
    canvas.drawRect(cotton, _fl(const Color(0xFFF4F1EA)));
    canvas.drawRect(
      band(0.36 * h, 0.46 * h),
      _fl(const Color(0xFF4B4F57)),
    ); // 活性炭
    canvas.drawRect(
      band(0.27 * h, 0.36 * h),
      _fl(const Color(0xFFE8D6A6)),
    ); // 石英砂
    canvas.drawRect(
      band(0.19 * h, 0.27 * h),
      _fl(const Color(0xFFC9CED6)),
    ); // 小卵石底色
    final stones = [
      for (var i = 0; i < 6; i++)
        Offset(
          cx - bw * .42 + i * bw * .165 + (i.isOdd ? bw * .04 : 0),
          (i.isEven ? 0.225 : 0.25) * h,
        ),
    ];
    for (final c in stones) {
      canvas.drawOval(
        Rect.fromCenter(center: c, width: bw * .13, height: h * .05),
        _fl(const Color(0xFF8D8578)),
      );
    }
    canvas.drawRect(band(top, 0.19 * h), _fl(const Color(0xCCB08D4E))); // 浑浊的水
    for (final y in [0.19, 0.27, 0.36, 0.46]) {
      canvas.drawLine(
        Offset(cx - bw / 2, y * h),
        Offset(cx + bw / 2, y * h),
        _ln(h, const Color(0x66FFFFFF), .5),
      );
    }
    canvas.restore();
    canvas.drawPath(bottle, _fl(glass));
    canvas.drawPath(bottle, line);
    // 蓬松棉的绒团
    for (final c in [
      Offset(cx - bw * .28, 0.52 * h),
      Offset(cx + bw * .05, 0.50 * h),
      Offset(cx + bw * .30, 0.53 * h),
      Offset(cx - bw * .05, 0.57 * h),
    ]) {
      canvas.drawCircle(c, h * .035, _fl(const Color(0xFFFFFFFF)));
    }
    // 铁圈（画在瓶前面，一圈细环）
    canvas.drawOval(
      Rect.fromLTRB(ringL, ringY - 0.022 * h, ringR, ringY + 0.022 * h),
      _ln(h, metal, 1.6),
    );
    // 玻璃高光
    canvas.drawLine(
      Offset(cx - bw / 2 + 0.02 * w, top + 0.04 * h),
      Offset(cx - bw / 2 + 0.02 * w, shoulderY - 0.04 * h),
      _ln(h, const Color(0xCCFFFFFF), 1.8),
    );

    // 烧杯：在瓶口下方接清水
    final beaker = Rect.fromLTRB(
      cx - 0.12 * w,
      0.78 * h,
      cx + 0.12 * w,
      0.96 * h,
    );
    final bk = Path()
      ..moveTo(beaker.left, beaker.top)
      ..lineTo(beaker.left, beaker.bottom)
      ..lineTo(beaker.right, beaker.bottom)
      ..lineTo(beaker.right, beaker.top);
    canvas.drawRect(
      Rect.fromLTRB(
        beaker.left,
        beaker.bottom - 0.07 * h,
        beaker.right,
        beaker.bottom,
      ),
      _fl(const Color(0xFFBFE6F7)),
    );
    canvas.drawPath(bk, line);
    // 瓶口的橡皮塞和一根短导管，清水从导管口滴下
    canvas.drawPath(
      Path()
        ..moveTo(cx - neckW / 2 - 0.004 * w, neckBottom - 0.03 * h)
        ..lineTo(cx + neckW / 2 + 0.004 * w, neckBottom - 0.03 * h)
        ..lineTo(cx + neckW / 2 - 0.003 * w, neckBottom + 0.012 * h)
        ..lineTo(cx - neckW / 2 + 0.003 * w, neckBottom + 0.012 * h)
        ..close(),
      _fl(const Color(0xFFC98A5A)),
    );
    final tubeEnd = neckBottom + 0.07 * h;
    canvas.drawLine(
      Offset(cx, neckBottom - 0.01 * h),
      Offset(cx, tubeEnd),
      _ln(h, edge, 3.0),
    );
    canvas.drawLine(
      Offset(cx, neckBottom + 0.012 * h),
      Offset(cx, tubeEnd),
      _ln(h, const Color(0xFFEAF6FF), 1.4),
    );
    for (var i = 0; i < 2; i++) {
      canvas.drawCircle(
        Offset(cx, tubeEnd + 0.035 * h + i * 0.06 * h),
        h * (0.014 - i * .002),
        _fl(const Color(0xFF8FD0F2)),
      );
    }
  }

  /// 简易供氧器（课本实践活动）：左边「反应仓」瓶里装过氧化氢溶液和二氧化锰，产生氧气；
  /// 长导管从反应仓瓶盖伸出，通到右边「加湿仓」瓶底的水里，氧气冒泡通过水；
  /// 加湿仓瓶盖上另一根短导管把氧气导出。
  void _oxyMaker(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    const edge = Color(0xFF7F9ABF);
    const glass = Color(0x55D6EBFF);
    const waterC = Color(0xFF8FD0F2);
    final line = _ln(h, edge);
    Offset p(double x, double y) => Offset(x * w, y * h);

    // 桌面线
    canvas.drawLine(
      p(0.04, 0.95),
      p(0.96, 0.95),
      _ln(h, const Color(0xFF8E9BB0), 1.4),
    );

    Path bottle(double cx, double bw, double top, double bottom) {
      final nw = bw * .36;
      final sh = top + (bottom - top) * .22;
      return Path()
        ..moveTo(cx - nw / 2, top)
        ..lineTo(cx - nw / 2, top + (bottom - top) * .08)
        ..lineTo(cx - bw / 2, sh)
        ..lineTo(cx - bw / 2, bottom)
        ..lineTo(cx + bw / 2, bottom)
        ..lineTo(cx + bw / 2, sh)
        ..lineTo(cx + nw / 2, top + (bottom - top) * .08)
        ..lineTo(cx + nw / 2, top)
        ..close();
    }

    void drawBottle(
      double cx,
      double bw,
      double top,
      double bottom,
      double waterTop,
      Color liquid,
    ) {
      final path = bottle(cx, bw, top, bottom);
      canvas.save();
      canvas.clipPath(path);
      canvas.drawRect(
        Rect.fromLTRB(cx - bw / 2, waterTop, cx + bw / 2, bottom),
        _fl(liquid),
      );
      canvas.restore();
      canvas.drawPath(path, _fl(glass));
      canvas.drawPath(path, line);
      // 橡皮塞：梯形，塞进瓶颈，上端略宽出瓶口
      final nw = bw * .36;
      canvas.drawPath(
        Path()
          ..moveTo(cx - nw / 2 - 0.005 * w, top - 0.035 * h)
          ..lineTo(cx + nw / 2 + 0.005 * w, top - 0.035 * h)
          ..lineTo(cx + nw / 2 - 0.004 * w, top + 0.035 * h)
          ..lineTo(cx - nw / 2 + 0.004 * w, top + 0.035 * h)
          ..close(),
        _fl(const Color(0xFFC98A5A)),
      );
      canvas.drawLine(
        Offset(cx - bw / 2 + 0.012 * w, bottom - (bottom - top) * .1),
        Offset(cx - bw / 2 + 0.012 * w, sh(top, bottom) + 0.03 * h),
        _ln(h, const Color(0xCCFFFFFF), 1.6),
      );
    }

    // 反应仓（左）：液面约半瓶；瓶底有黑色二氧化锰
    final c1 = 0.24 * w;
    final c2 = 0.68 * w;
    const bw1 = 0.30;
    const top = 0.30;
    const bottom = 0.95;
    drawBottle(
      c1,
      bw1 * w,
      top * h,
      bottom * h,
      0.55 * h,
      const Color(0xFFBFE6F7),
    );
    canvas.drawPath(
      Path()
        ..moveTo(c1 - bw1 * w * .30, bottom * h)
        ..quadraticBezierTo(
          c1,
          (bottom - 0.12) * h,
          c1 + bw1 * w * .30,
          bottom * h,
        )
        ..close(),
      _fl(const Color(0xFF3B3F47)),
    );
    // 加湿仓（右）：水约占半瓶
    drawBottle(c2, bw1 * w, top * h, bottom * h, 0.55 * h, waterC);

    // 导管：反应仓瓶盖 → 向上、右行、下插到加湿仓水里（近瓶底）
    final pipe = Path()
      ..moveTo(c1 - 0.02 * w, (top - 0.02) * h)
      ..lineTo(c1 - 0.02 * w, 0.12 * h)
      ..lineTo(c2 - 0.02 * w, 0.12 * h)
      ..lineTo(c2 - 0.02 * w, 0.86 * h);
    canvas.drawPath(pipe, _ln(h, edge, 3.2));
    canvas.drawPath(pipe, _ln(h, const Color(0xFFEAF6FF), 1.6));
    // 出气短导管：从加湿仓瓶盖伸出，向右上
    final out = Path()
      ..moveTo(c2 + 0.03 * w, (top - 0.02) * h)
      ..lineTo(c2 + 0.03 * w, 0.20 * h)
      ..lineTo(0.96 * w, 0.20 * h);
    canvas.drawPath(out, _ln(h, edge, 3.2));
    canvas.drawPath(out, _ln(h, const Color(0xFFEAF6FF), 1.6));
    // 气泡：反应仓液体里、加湿仓水里
    for (var i = 0; i < 4; i++) {
      canvas.drawCircle(
        Offset(c1 + (i - 1.5) * 0.03 * w, (0.80 - i * 0.06) * h),
        h * 0.016,
        _fl(const Color(0xCCFFFFFF)),
      );
    }
    for (var i = 0; i < 4; i++) {
      canvas.drawCircle(
        Offset(
          c2 - 0.02 * w + (i.isEven ? 1 : -1) * 0.012 * w * (i / 2 + .5),
          (0.83 - i * 0.07) * h,
        ),
        h * 0.015,
        _fl(const Color(0xCCFFFFFF)),
      );
    }
  }

  double sh(double top, double bottom) => top + (bottom - top) * .22;

  /// 探究燃烧条件（课本 P159 书页 / P166 正文演示实验，课题 1）：烧杯里盛热水，铜片盖在烧杯口上，
  /// 铜片两端各贴着放一块白磷（左）和红磷（右），热水里另有一块白磷；烧杯由石棉网和三脚架托着，
  /// 下面用酒精灯加热。（学生不动手，是老师演示。）
  void _burnCopper(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    const edge = Color(0xFF7F9ABF);
    const metal = Color(0xFF8E9BB0);
    final line = _ln(h, edge);
    Offset p(double x, double y) => Offset(x * w, y * h);

    canvas.drawLine(p(0.20, 0.97), p(0.80, 0.97), _ln(h, metal, 1.4));
    _lamp(canvas, w, h, 0.50, 0.84, 0.97, line);

    final netY = 0.62 * h;
    canvas.drawLine(
      Offset(0.25 * w, netY + 0.01 * h),
      Offset(0.75 * w, netY + 0.01 * h),
      _ln(h, const Color(0xFFB8BFCB), 3.0),
    );
    for (final x in [0.32, 0.68]) {
      canvas.drawLine(
        Offset(x * w, netY),
        p(x + (x < .5 ? -0.05 : 0.05), 0.97),
        _ln(h, metal, 1.6),
      );
    }

    // 烧杯：热水（水面在杯口下方）
    final bk = Rect.fromLTRB(0.28 * w, 0.30 * h, 0.72 * w, netY);
    canvas.drawRect(
      Rect.fromLTRB(bk.left, 0.40 * h, bk.right, bk.bottom),
      _fl(const Color(0xFF8FD0F2)),
    );
    canvas.drawPath(
      Path()
        ..moveTo(bk.left, bk.top)
        ..lineTo(bk.left, bk.bottom)
        ..lineTo(bk.right, bk.bottom)
        ..lineTo(bk.right, bk.top),
      line,
    );
    canvas.drawLine(
      Offset(bk.left + 0.012 * w, bk.top + 0.04 * h),
      Offset(bk.left + 0.012 * w, bk.bottom - 0.05 * h),
      _ln(h, const Color(0xCCFFFFFF), 1.6),
    );
    // 铜片：横盖在杯口上，两端伸出杯外
    final cu = Rect.fromLTRB(0.25 * w, 0.27 * h, 0.75 * w, 0.30 * h);
    canvas.drawRRect(
      RRect.fromRectAndRadius(cu, Radius.circular(h * .01)),
      _fl(const Color(0xFFC98A5A)),
    );
    // 白磷（左）、红磷（右）贴着铜片放
    canvas.drawOval(
      Rect.fromCenter(
        center: p(0.39, 0.255),
        width: 0.07 * w,
        height: 0.04 * h,
      ),
      _fl(const Color(0xFFF4EBC0)),
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: p(0.61, 0.255),
        width: 0.07 * w,
        height: 0.04 * h,
      ),
      _fl(const Color(0xFFB23A3A)),
    );
    // 水中的白磷（沉在杯底）
    canvas.drawOval(
      Rect.fromCenter(
        center: p(0.50, 0.585),
        width: 0.07 * w,
        height: 0.05 * h,
      ),
      _fl(const Color(0xFFF4EBC0)),
    );
    for (final c in [p(0.36, 0.52), p(0.62, 0.48), p(0.44, 0.45)]) {
      canvas.drawCircle(c, h * 0.014, _fl(const Color(0xCCFFFFFF)));
    }
  }

  /// 酒精灯：灯体、灯芯、火焰（[cx] 中心横坐标比例，[top]/[bottom] 灯体纵向范围比例）。
  void _lamp(
    Canvas canvas,
    double w,
    double h,
    double cx,
    double top,
    double bottom,
    Paint line,
  ) {
    final lamp = Rect.fromLTRB(
      (cx - 0.10) * w,
      top * h,
      (cx + 0.10) * w,
      bottom * h,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(lamp, Radius.circular(h * .04)),
      _fl(const Color(0x55D6EBFF)),
    );
    canvas.drawRect(
      Rect.fromLTRB(
        (cx - 0.10) * w,
        (bottom - 0.05) * h,
        (cx + 0.10) * w,
        bottom * h,
      ),
      _fl(const Color(0xFFE6E2C0)),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(lamp, Radius.circular(h * .04)),
      line,
    );
    canvas.drawRect(
      Rect.fromLTRB(
        (cx - 0.015) * w,
        (top - 0.04) * h,
        (cx + 0.015) * w,
        top * h,
      ),
      _fl(const Color(0xFF8E9BB0)),
    );
    final flame = Path()
      ..moveTo(cx * w, (top - 0.20) * h)
      ..quadraticBezierTo(
        (cx + 0.045) * w,
        (top - 0.10) * h,
        (cx + 0.02) * w,
        (top - 0.04) * h,
      )
      ..lineTo((cx - 0.02) * w, (top - 0.04) * h)
      ..quadraticBezierTo(
        (cx - 0.045) * w,
        (top - 0.10) * h,
        cx * w,
        (top - 0.20) * h,
      );
    canvas.drawPath(flame, _fl(const Color(0xFFF7BE72)));
  }

  /// 实验活动 4 燃烧条件的探究（课本 P188 书页 181）：取大小相同的小木块和小煤块，分别用坩埚钳夹住，
  /// 同时放到酒精灯火焰上加热；另用蜡烛和烧杯：点燃的蜡烛罩上烧杯，说明燃烧需要氧气。
  void _burnBlocks(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    const edge = Color(0xFF7F9ABF);
    const metal = Color(0xFF8E9BB0);
    final line = _ln(h, edge);
    Offset p(double x, double y) => Offset(x * w, y * h);

    canvas.drawLine(p(0.04, 0.95), p(0.96, 0.95), _ln(h, metal, 1.4));
    // 左：酒精灯 + 两把坩埚钳各夹一块（小木块、小煤块）停在火焰上方
    _lamp(canvas, w, h, 0.26, 0.78, 0.95, line);
    final blockY = 0.57 * h;
    final wood = Rect.fromCenter(
      center: Offset(0.215 * w, blockY),
      width: 0.07 * w,
      height: 0.07 * h,
    );
    final coal = Rect.fromCenter(
      center: Offset(0.305 * w, blockY),
      width: 0.07 * w,
      height: 0.07 * h,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(wood, Radius.circular(h * .008)),
      _fl(const Color(0xFFD9B27A)),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(coal, Radius.circular(h * .012)),
      _fl(const Color(0xFF3A3D44)),
    );
    final tongs = _ln(h, metal, 1.6);
    canvas.drawLine(
      Offset(0.20 * w, blockY - 0.035 * h),
      Offset(0.15 * w, 0.30 * h),
      tongs,
    );
    canvas.drawLine(
      Offset(0.23 * w, blockY - 0.035 * h),
      Offset(0.185 * w, 0.30 * h),
      tongs,
    );
    canvas.drawLine(
      Offset(0.29 * w, blockY - 0.035 * h),
      Offset(0.335 * w, 0.30 * h),
      tongs,
    );
    canvas.drawLine(
      Offset(0.32 * w, blockY - 0.035 * h),
      Offset(0.37 * w, 0.30 * h),
      tongs,
    );

    // 右：蜡烛（点燃）和罩在上面的烧杯
    final cx = 0.72 * w;
    canvas.drawRect(
      Rect.fromLTRB(cx - 0.03 * w, 0.76 * h, cx + 0.03 * w, 0.95 * h),
      _fl(const Color(0xFFF6F1E4)),
    );
    canvas.drawRect(
      Rect.fromLTRB(cx - 0.03 * w, 0.76 * h, cx + 0.03 * w, 0.95 * h),
      _ln(h, const Color(0xFFD8D1BE), .7)..style = PaintingStyle.stroke,
    );
    canvas.drawLine(
      Offset(cx, 0.76 * h),
      Offset(cx, 0.72 * h),
      _ln(h, const Color(0xFF55627A), .7),
    );
    final fl = Path()
      ..moveTo(cx, 0.60 * h)
      ..quadraticBezierTo(cx + 0.03 * w, 0.67 * h, cx + 0.012 * w, 0.72 * h)
      ..lineTo(cx - 0.012 * w, 0.72 * h)
      ..quadraticBezierTo(cx - 0.03 * w, 0.67 * h, cx, 0.60 * h);
    canvas.drawPath(fl, _fl(const Color(0xFFF7BE72)));
    // 倒扣的烧杯：杯口朝下，罩住蜡烛，杯口落在桌面上
    final bk = Rect.fromLTRB(cx - 0.11 * w, 0.40 * h, cx + 0.11 * w, 0.95 * h);
    canvas.drawRect(bk, _fl(const Color(0x33D6EBFF)));
    canvas.drawPath(
      Path()
        ..moveTo(bk.left, bk.bottom)
        ..lineTo(bk.left, bk.top)
        ..lineTo(bk.right, bk.top)
        ..lineTo(bk.right, bk.bottom),
      line,
    );
    canvas.drawLine(
      Offset(bk.left + 0.012 * w, bk.top + 0.05 * h),
      Offset(bk.left + 0.012 * w, bk.bottom - 0.1 * h),
      _ln(h, const Color(0xCCFFFFFF), 1.6),
    );
  }

  /// 电解水（课本 P78 装置）：水槽里两支倒立的玻璃管（各套一根电极），通直流电；
  /// 与电源负极相连的一管气体约是另一管的 2 倍。电源只画结构和正负记号，不写字。
  void _electrolysis(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    Offset p(double x, double y) => Offset(x * w, y * h);
    const edge = Color(0xFF7F9ABF);
    const glass = Color(0x55D6EBFF);
    const waterC = Color(0xFF8FD0F2);
    const metal = Color(0xFF6F7C92);
    final line = _ln(h, edge);

    // 水槽
    final tr = Rect.fromLTRB(0.06 * w, 0.58 * h, 0.64 * w, 0.84 * h);
    final trRR = RRect.fromRectAndCorners(
      tr,
      bottomLeft: Radius.circular(h * .05),
      bottomRight: Radius.circular(h * .05),
    );
    canvas.drawRRect(trRR, _fl(glass));
    final surf = 0.64 * h;
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        Rect.fromLTRB(tr.left, surf, tr.right, tr.bottom),
        bottomLeft: Radius.circular(h * .05),
        bottomRight: Radius.circular(h * .05),
      ),
      _fl(waterC.withValues(alpha: .6)),
    );
    canvas.drawRRect(trRR, line);

    // 两支倒立管：负极管气体多（约 2 份），正极管气体少（约 1 份）
    void tube(double cx, double gasBottom, {required bool neg}) {
      final left = (cx - 0.055) * w;
      final right = (cx + 0.055) * w;
      final top = 0.10 * h;
      final bottom = 0.80 * h;
      final r = (right - left) / 2;
      final body = Path()
        ..moveTo(left, bottom)
        ..lineTo(left, top + r)
        ..arcToPoint(Offset(right, top + r), radius: Radius.circular(r))
        ..lineTo(right, bottom);
      canvas.save();
      canvas.clipPath(Path.from(body)..close());
      canvas.drawRect(
        Rect.fromLTRB(left, top, right, bottom),
        _fl(const Color(0x66EAF6FF)),
      );
      canvas.drawRect(
        Rect.fromLTRB(left, gasBottom * h, right, bottom),
        _fl(waterC.withValues(alpha: .8)),
      );
      canvas.drawLine(
        Offset(left, gasBottom * h),
        Offset(right, gasBottom * h),
        _ln(h, const Color(0xCCFFFFFF), 1.4),
      );
      canvas.restore();
      canvas.drawPath(body, line);
      canvas.drawLine(
        Offset(left + r * .45, top + r * 1.2),
        Offset(left + r * .45, gasBottom * h - h * .04),
        _ln(h, const Color(0xCCFFFFFF), 2),
      );
      // 电极：从槽底伸进管里
      final ex = cx * w;
      canvas.drawRect(
        Rect.fromLTRB(ex - w * .006, 0.64 * h, ex + w * .006, 0.84 * h),
        _fl(const Color(0xFF3F4756)),
      );
      // 电极上冒出的气泡
      for (var i = 0; i < 3; i++) {
        canvas.drawCircle(
          Offset(ex + (i - 1) * w * .012, 0.62 * h - i * h * .045),
          h * .014,
          _fl(const Color(0xCCFFFFFF)),
        );
      }
    }

    tube(0.20, 0.10 + 0.52 * 0.64, neg: true); // 气体约 2 份
    tube(0.44, 0.10 + 0.26 * 0.64, neg: false); // 气体约 1 份（上半管比下面更满）

    // 电源（右侧）：小方盒，接线柱在盒底边，导线从下方接上来，不穿过盒面；加减记号在盒面上
    final box = Rect.fromLTRB(0.68 * w, 0.46 * h, 0.96 * w, 0.76 * h);
    canvas.drawRRect(
      RRect.fromRectAndRadius(box, Radius.circular(h * .03)),
      _fl(const Color(0xFFDCE4EE)),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(box, Radius.circular(h * .03)),
      line,
    );
    final posT = Offset(0.74 * w, box.bottom); // 靠近的接线柱：正极
    final negT = Offset(0.90 * w, box.bottom); // 较远的接线柱：负极
    for (final t in [negT, posT]) {
      canvas.drawCircle(t, h * .02, _fl(metal));
    }
    final mk = _ln(h, const Color(0xFF3F4756), 1.6);
    final my = box.bottom - h * .09;
    canvas.drawLine(
      Offset(negT.dx - w * .014, my),
      Offset(negT.dx + w * .014, my),
      mk,
    );
    canvas.drawLine(
      Offset(posT.dx - w * .014, my),
      Offset(posT.dx + w * .014, my),
      mk,
    );
    canvas.drawLine(
      Offset(posT.dx, my - w * .014),
      Offset(posT.dx, my + w * .014),
      mk,
    );

    // 导线：负极管电极 → 电源负极；正极管电极 → 电源正极；两根线互不相交
    final wire = _ln(h, const Color(0xFF55627A), 1.6);
    final wA = Path()
      ..moveTo(p(0.20, 0.84).dx, p(0.20, 0.84).dy)
      ..lineTo(p(0.20, 0.96).dx, p(0.20, 0.96).dy)
      ..lineTo(negT.dx, 0.96 * h)
      ..lineTo(negT.dx, negT.dy + h * .02);
    final wB = Path()
      ..moveTo(p(0.44, 0.84).dx, p(0.44, 0.84).dy)
      ..lineTo(p(0.44, 0.90).dx, p(0.44, 0.90).dy)
      ..lineTo(posT.dx, 0.90 * h)
      ..lineTo(posT.dx, posT.dy + h * .02);
    canvas.drawPath(wA, wire);
    canvas.drawPath(wB, wire);
  }

  /// 实验室制二氧化碳（课本 P113 装置）：锥形瓶里放大理石，经双孔橡皮塞插长颈漏斗
  /// （下端浸在液面以下）和导管（刚伸出塞子），导管通到集气瓶底，向上排空气法，瓶口盖玻璃片。
  void _co2Prep(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    const edge = Color(0xFF7F9ABF);
    const glass = Color(0x55D6EBFF);
    final line = _ln(h, edge);
    final cx = 0.22 * w;

    // 锥形瓶
    final neckL = cx - 0.035 * w, neckR = cx + 0.035 * w;
    final neckTop = 0.38 * h, shoulder = 0.54 * h, base = 0.94 * h;
    final halfBase = 0.15 * w;
    final flask = Path()
      ..moveTo(neckL, neckTop)
      ..lineTo(neckL, shoulder)
      ..lineTo(cx - halfBase, base - h * .04)
      ..quadraticBezierTo(cx - halfBase, base, cx - halfBase + h * .04, base)
      ..lineTo(cx + halfBase - h * .04, base)
      ..quadraticBezierTo(cx + halfBase, base, cx + halfBase, base - h * .04)
      ..lineTo(neckR, shoulder)
      ..lineTo(neckR, neckTop);
    canvas.save();
    canvas.clipPath(Path.from(flask)..close());
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), _fl(const Color(0x33EAF6FF)));
    final liquidTop = 0.76 * h;
    canvas.drawRect(
      Rect.fromLTRB(0, liquidTop, w, h),
      _fl(const Color(0xAAB9DDF2)),
    );
    canvas.restore();
    // 大理石块（灰白色，沉在底部）
    for (final o in [
      Offset(-0.07, 0.0),
      Offset(0.0, -0.02),
      Offset(0.07, 0.01),
      Offset(-0.03, -0.07),
    ]) {
      final c = Offset(cx + o.dx * w, 0.89 * h + o.dy * h);
      final lump = Path()
        ..moveTo(c.dx - w * .026, c.dy + h * .03)
        ..lineTo(c.dx - w * .03, c.dy - h * .01)
        ..lineTo(c.dx, c.dy - h * .04)
        ..lineTo(c.dx + w * .03, c.dy - h * .005)
        ..lineTo(c.dx + w * .024, c.dy + h * .03)
        ..close();
      canvas.drawPath(lump, _fl(const Color(0xFFEFEDE6)));
      canvas.drawPath(lump, _ln(h, const Color(0xFFB7B4AB), .8));
    }
    // 气泡
    for (var i = 0; i < 4; i++) {
      canvas.drawCircle(
        Offset(cx + (i - 1.5) * w * .02, 0.80 * h - i * h * .035),
        h * .014,
        _fl(const Color(0xCCFFFFFF)),
      );
    }
    canvas.drawPath(flask, line);
    canvas.drawLine(
      Offset(neckL + w * .008, shoulder + h * .05),
      Offset(cx - halfBase + w * .02, base - h * .1),
      _ln(h, const Color(0xCCFFFFFF), 2),
    );

    // 双孔橡皮塞
    final stop = Path()
      ..moveTo(neckL - w * .014, 0.33 * h)
      ..lineTo(neckR + w * .014, 0.33 * h)
      ..lineTo(neckR - w * .004, 0.415 * h)
      ..lineTo(neckL + w * .004, 0.415 * h)
      ..close();
    canvas.drawPath(stop, _fl(const Color(0xFFC98A5E)));

    // 长颈漏斗：漏斗口在上，长管穿过塞子，下端在液面以下
    final fx = cx - 0.018 * w;
    final bowl = Path()
      ..moveTo(fx - w * .05, 0.10 * h)
      ..lineTo(fx + w * .05, 0.10 * h)
      ..lineTo(fx + w * .008, 0.22 * h)
      ..lineTo(fx - w * .008, 0.22 * h)
      ..close();
    canvas.drawPath(bowl, _fl(glass));
    canvas.drawPath(bowl, line);
    final stem = _ln(h, edge, 3.2);
    canvas.drawLine(Offset(fx, 0.22 * h), Offset(fx, 0.88 * h), stem);
    canvas.drawLine(
      Offset(fx, 0.22 * h),
      Offset(fx, 0.88 * h),
      _ln(h, const Color(0xFFEAF6FF), 1.6),
    );

    // 导管：刚伸出塞子 → 向上、向右 → 向下伸到集气瓶底
    final tx = cx + 0.018 * w;
    final jar = Rect.fromLTRB(0.58 * w, 0.44 * h, 0.88 * w, 0.94 * h);
    final jcx = jar.center.dx;
    final jnw = jar.width * .24;
    final jx = jcx - jnw * .55; // 导管从瓶口左边的缝进去
    final pipe = Path()
      ..moveTo(tx, 0.43 * h)
      ..lineTo(tx, 0.28 * h)
      ..lineTo(jx, 0.28 * h)
      ..lineTo(jx, jar.bottom - h * .07);
    canvas.drawPath(pipe, _ln(h, edge, 3.2));
    canvas.drawPath(pipe, _ln(h, const Color(0xFFEAF6FF), 1.6));

    // 集气瓶：口朝上，宽身短颈、磨砂口沿；玻璃片盖住瓶口一部分，导管从留出的缝里进去
    final jarPath = _jarOutline(jar, false);
    canvas.save();
    canvas.clipPath(Path.from(jarPath)..close());
    canvas.drawRect(jar, _fl(const Color(0x33EAF6FF)));
    canvas.restore();
    canvas.drawPath(jarPath, line);
    _jarMouth(canvas, jar, false, h, edge);
    final plate = Rect.fromLTRB(
      jx + w * .02,
      jar.top - h * .035,
      jcx + jnw + w * .05,
      jar.top - h * .005,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(plate, Radius.circular(h * .01)),
      _fl(const Color(0x99D6EBFF)),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(plate, Radius.circular(h * .01)),
      line,
    );
    canvas.drawLine(
      Offset(jar.left + w * .014, jar.top + h * .20),
      Offset(jar.left + w * .014, jar.bottom - h * .1),
      _ln(h, const Color(0xCCFFFFFF), 2),
    );
  }

  @override
  bool shouldRepaint(_ApparatusPainter o) => o.kind != kind;
}
