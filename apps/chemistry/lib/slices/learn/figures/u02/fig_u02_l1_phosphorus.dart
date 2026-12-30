// u02.l1 第 3 屏：红磷测定空气中氧气的含量（课本 P38，书页 31）。
// 摘要只写了原理：红磷在密闭容器里燃烧，消耗氧气，容器内压强变小，进入容器的水的体积
// 就是氧气的体积，约占原有空气的五分之一。器材按教材通行画法：集气瓶（瓶口塞胶塞）、
// 燃烧匙里的红磷、导管加止水夹连到盛水的烧杯，瓶内空气分五等份。
// 步骤：点燃红磷（火焰、白烟）→ 火灭冷却（止水夹仍夹紧）→ 打开止水夹，水流入瓶中升到 1 格。
import 'package:material_ui/material_ui.dart';

import '../atom_draw.dart';
import '../figure_kit.dart';

/// 反应进度 [t]（0～1）所处的阶段。
enum PhosphorusStage { before, burning, cooling, opening }

PhosphorusStage phosphorusStageOf(double t) {
  if (t <= 0) return PhosphorusStage.before;
  if (t < 0.4) return PhosphorusStage.burning;
  if (t < 0.6) return PhosphorusStage.cooling;
  return PhosphorusStage.opening;
}

/// 进入集气瓶的水占瓶内空气体积的比例：止水夹打开后才上升，最终约 1/5。
double waterRise(double t) => 0.2 * ((t - 0.6) / 0.4).clamp(0.0, 1.0);

class PhosphorusAirFigure extends StatefulWidget {
  const PhosphorusAirFigure({super.key});

  @override
  State<PhosphorusAirFigure> createState() => PhosphorusAirFigureState();
}

class PhosphorusAirFigureState extends State<PhosphorusAirFigure> {
  double t = 0;

  String get caption => switch (phosphorusStageOf(t)) {
    PhosphorusStage.before => '示意图：燃烧匙里放着红磷，瓶口塞紧，止水夹夹紧。拖动「反应」开始',
    PhosphorusStage.burning => '红磷燃烧，放出热量，产生大量白烟，消耗瓶里的氧气',
    PhosphorusStage.cooling => '火焰熄灭，白烟散去，等瓶子冷却到室温（止水夹仍夹紧）',
    PhosphorusStage.opening =>
      t >= 1
          ? '打开止水夹后，烧杯里的水进入瓶中，约占瓶内空气体积的 1/5，就是被消耗的氧气的体积'
          : '打开止水夹：瓶内气压比外面小，水被压入瓶中',
  };

  String get stateName => switch (phosphorusStageOf(t)) {
    PhosphorusStage.before => '未点燃',
    PhosphorusStage.burning => '燃烧中',
    PhosphorusStage.cooling => '冷却',
    PhosphorusStage.opening => t >= 1 ? '水位稳定' : '水流入',
  };

  @override
  Widget build(BuildContext context) {
    return Column(
      key: const Key('fig-phosphorus-air'),
      mainAxisSize: MainAxisSize.min,
      children: [
        FigurePanel(
          ratio: 1.9,
          caption: caption,
          child: CustomPaint(
            painter: _PhosphorusPainter(t),
            child: const SizedBox.expand(),
          ),
        ),
        FigureSlider(
          label: '反应',
          value: t,
          display: stateName,
          onChanged: (v) => setState(() => t = v),
        ),
      ],
    );
  }
}

class _PhosphorusPainter extends CustomPainter {
  _PhosphorusPainter(this.t);
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final stage = phosphorusStageOf(t);
    const edge = Color(0xFF7F9ABF);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..color = edge;
    final waterC = const Color(0xFF9ED8F5).withValues(alpha: .6);
    final dark = Paint()
      ..color = const Color(0xFF6F7C92)
      ..strokeWidth = 2.2;

    // 桌面
    canvas.drawLine(
      Offset(0.04 * w, 0.88 * h),
      Offset(0.96 * w, 0.88 * h),
      Paint()
        ..color = const Color(0xFFB7C4D8)
        ..strokeWidth = 3,
    );
    // 集气瓶
    final bottle = Rect.fromLTRB(0.14 * w, 0.30 * h, 0.40 * w, 0.88 * h);
    final airTop = bottle.top + 0.02 * h; // 胶塞下缘
    final airH = bottle.bottom - airTop;
    final rise = airH * waterRise(t);
    canvas.drawRect(
      Rect.fromLTRB(
        bottle.left,
        bottle.bottom - rise,
        bottle.right,
        bottle.bottom,
      ),
      Paint()..color = waterC,
    );
    // 瓶身（上口窄一点的瓶肩）
    canvas.drawPath(
      Path()
        ..moveTo(bottle.left + 0.03 * w, bottle.top - 0.02 * h)
        ..lineTo(bottle.left + 0.03 * w, bottle.top + 0.03 * h)
        ..lineTo(bottle.left, bottle.top + 0.08 * h)
        ..lineTo(bottle.left, bottle.bottom)
        ..lineTo(bottle.right, bottle.bottom)
        ..lineTo(bottle.right, bottle.top + 0.08 * h)
        ..lineTo(bottle.right - 0.03 * w, bottle.top + 0.03 * h)
        ..lineTo(bottle.right - 0.03 * w, bottle.top - 0.02 * h),
      line,
    );
    // 胶塞
    final stopper = Path()
      ..moveTo(bottle.left + 0.025 * w, bottle.top - 0.045 * h)
      ..lineTo(bottle.right - 0.025 * w, bottle.top - 0.045 * h)
      ..lineTo(bottle.right - 0.04 * w, bottle.top + 0.02 * h)
      ..lineTo(bottle.left + 0.04 * w, bottle.top + 0.02 * h)
      ..close();
    canvas.drawPath(stopper, Paint()..color = const Color(0xFFC9A27A));
    canvas.drawPath(
      stopper,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = const Color(0xFF8A6A48),
    );
    // 五等份刻度：从瓶底向上数，水最终升到第 1 格
    for (var i = 1; i <= 5; i++) {
      final y = bottle.bottom - airH * i / 5;
      canvas.drawLine(
        Offset(bottle.right, y),
        Offset(bottle.right - 0.035 * w, y),
        Paint()
          ..color = const Color(0xFF3D4A5C)
          ..strokeWidth = 1.6,
      );
      drawLabel(canvas, '$i', Offset(bottle.right + 0.02 * w, y), h * .05 + 2);
    }
    // 燃烧匙：从胶塞垂下，匙高出最终水面（第 1 格）
    final cx = bottle.center.dx;
    final spoonY = bottle.bottom - airH * 0.52;
    canvas.drawLine(
      Offset(cx, bottle.top + 0.02 * h),
      Offset(cx, spoonY),
      dark,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(cx, spoonY),
          width: 0.08 * w,
          height: 0.03 * h,
        ),
        const Radius.circular(3),
      ),
      Paint()..color = const Color(0xFF6F7C92),
    );
    // 红磷（暗红的一小堆）
    canvas.drawCircle(
      Offset(cx, spoonY - 0.018 * h),
      0.016 * w + 2,
      Paint()..color = const Color(0xFFC0392B),
    );
    if (stage == PhosphorusStage.burning) {
      // 白烟：弥漫在瓶的上半部
      for (var i = 0; i < 9; i++) {
        canvas.drawCircle(
          Offset(
            bottle.left + 0.05 * w + (i % 3) * 0.075 * w,
            airTop + 0.07 * h + (i ~/ 3) * 0.12 * h,
          ),
          0.03 * w + (i % 2) * 3,
          Paint()..color = const Color(0x99FFFFFF),
        );
      }
      // 火焰
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(cx, spoonY - 0.07 * h),
          width: 0.04 * w,
          height: 0.1 * h,
        ),
        Paint()..color = const Color(0xFFFFB347),
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(cx, spoonY - 0.055 * h),
          width: 0.022 * w,
          height: 0.06 * h,
        ),
        Paint()..color = const Color(0xFFFFE08A),
      );
    }
    // 导管：从胶塞出来向上、向右，再下到烧杯里；中间一段橡胶管上装止水夹
    final beaker = Rect.fromLTRB(0.62 * w, 0.50 * h, 0.90 * w, 0.88 * h);
    final tubeY = 0.2 * h;
    final tube = Path()
      ..moveTo(cx, bottle.top - 0.045 * h)
      ..lineTo(cx, tubeY)
      ..lineTo(0.76 * w, tubeY)
      ..lineTo(0.76 * w, beaker.bottom - 0.12 * h);
    canvas.drawPath(
      tube,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..color = const Color(0xFFD9E3F1),
    );
    canvas.drawPath(tube, line..strokeWidth = 1.6);
    // 瓶内导管只到胶塞下面，不画
    // 烧杯与水：水位随水被压入瓶中而略降
    final beakerWater = 0.62 * h + (0.04 * h) * (waterRise(t) / 0.2);
    canvas.drawRect(
      Rect.fromLTRB(beaker.left, beakerWater, beaker.right, beaker.bottom),
      Paint()..color = waterC,
    );
    canvas.drawPath(
      Path()
        ..moveTo(beaker.left, beaker.top)
        ..lineTo(beaker.left, beaker.bottom)
        ..lineTo(beaker.right, beaker.bottom)
        ..lineTo(beaker.right, beaker.top),
      line..strokeWidth = 2.4,
    );
    // 水沿导管流入瓶中时，管里有水
    if (stage == PhosphorusStage.opening) {
      canvas.drawLine(
        Offset(0.76 * w, tubeY),
        Offset(0.76 * w, beaker.bottom - 0.12 * h),
        Paint()
          ..color = waterC
          ..strokeWidth = 3,
      );
    }
    // 止水夹：夹紧时压住导管（深色块），打开时离开管（浅色、移开）
    final clampX = 0.58 * w;
    final open = stage == PhosphorusStage.opening;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(clampX, tubeY + (open ? -0.06 * h : 0)),
          width: 0.04 * w,
          height: 0.08 * h,
        ),
        const Radius.circular(3),
      ),
      Paint()..color = open ? const Color(0xFFA9B2BD) : const Color(0xFF3D4A5C),
    );
    drawLabel(
      canvas,
      open ? '止水夹（已打开）' : '止水夹（夹紧）',
      Offset(clampX, tubeY - 0.1 * h),
      h * .05 + 3,
    );
    drawLabel(
      canvas,
      '集气瓶',
      Offset(bottle.center.dx, bottle.bottom + 0.06 * h),
      h * .05 + 3,
    );
    drawLabel(
      canvas,
      '水',
      Offset(beaker.center.dx, beaker.bottom + 0.06 * h),
      h * .05 + 3,
    );
    drawLabel(
      canvas,
      '红磷',
      Offset(bottle.left - 0.06 * w, spoonY),
      h * .05 + 3,
    );
  }

  @override
  bool shouldRepaint(_PhosphorusPainter old) => old.t != t;
}
