// 电解水装置（课本图 4-17，书页 92；实验活动「水的组成」同装置）：
// 两根带刻度的玻璃管、铁架台、直流电源。拖滑块通电，看两管气体体积变化，再分别检验。
import 'package:material_ui/material_ui.dart';

import '../draw_kit_u4_7.dart';
import '../figure_kit.dart';
import 'electrolysis_model.dart';

class ElectrolysisFigure extends StatefulWidget {
  const ElectrolysisFigure({super.key});

  @override
  State<ElectrolysisFigure> createState() => _ElectrolysisFigureState();
}

class _ElectrolysisFigureState extends State<ElectrolysisFigure> {
  double _t = 0;
  ElectrolysisTest _test = ElectrolysisTest.none;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      FigurePanel(
        caption: '示意图：水里加少量硫酸钠或氢氧化钠，增强导电性；刻度是格数，不对应具体毫升',
        child: CustomPaint(
          size: Size.infinite,
          painter: _ElectroPainter(_t, _test),
        ),
      ),
      const SizedBox(height: 6),
      FigureChips(
        keyPrefix: 'elec-test',
        labels: kElectrolysisTestLabels,
        selected: _test.index,
        onSelected: (i) => setState(() => _test = ElectrolysisTest.values[i]),
      ),
      FigureSlider(
        label: '通电时间',
        value: _t,
        display: '${(_t * 100).round()}%',
        onChanged: (v) => setState(() {
          _t = v;
          if (v <= 0) _test = ElectrolysisTest.none;
        }),
      ),
      FigureNote(electrolysisNote(_t, _test)),
    ],
  );
}

class _ElectroPainter extends CustomPainter {
  _ElectroPainter(this.t, this.test);
  final double t;
  final ElectrolysisTest test;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final tubeW = w * .13;
    final top = h * .32;
    final bottom = h * .62;
    final xs = [w * .36, w * .64]; // 左：负极，右：正极
    final tubeH = bottom - top;

    // 铁架台：立杆、底座、夹子
    final rodX = w * .12;
    canvas.drawLine(
      Offset(rodX, h * .12),
      Offset(rodX, h * .88),
      strokeP(kInk, 4),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(rodX - w * .06, h * .88, w * .8, h * .032),
        const Radius.circular(3),
      ),
      fillP(const Color(0xFFB8C4D2)),
    );
    // 夹子：横臂接到左管外侧，夹住两根管（不穿过管内）
    final armY = h * .46;
    canvas.drawLine(
      Offset(rodX, armY),
      Offset(xs[0] - tubeW / 2, armY),
      strokeP(kInk, 3),
    );
    for (final x in xs) {
      canvas.drawRect(
        Rect.fromLTRB(x - tubeW / 2 - 3, armY - 4, x + tubeW / 2 + 3, armY + 4),
        fillP(const Color(0xFF8FA0B3)),
      );
    }
    drawLabel(canvas, '铁架台', Offset(rodX, h * .955), size: h * .04);

    // 水：整个装置里先装满，气体把水挤下去
    final ventNeg = test == ElectrolysisTest.negative;
    final ventPos = test == ElectrolysisTest.positive;
    // 打开活塞放气后，该管气体减少、水面回升
    final vols = [
      ventedVolume(hydrogenVolume(t), ventNeg),
      ventedVolume(oxygenVolume(t), ventPos),
    ];
    _drawReservoir(canvas, w, h, bottom, vols[0] + vols[1]);
    final levelTop = [
      top + tubeH * vols[0] / kTubeCapacity,
      top + tubeH * vols[1] / kTubeCapacity,
    ];
    for (var i = 0; i < 2; i++) {
      final x = xs[i];
      final tube = Rect.fromLTWH(x - tubeW / 2, top, tubeW, tubeH);
      // 水
      canvas.drawRect(
        Rect.fromLTRB(
          tube.left + 1.5,
          levelTop[i],
          tube.right - 1.5,
          tube.bottom,
        ),
        fillP(kWater.withValues(alpha: .75)),
      );
      // 气体
      if (vols[i] > 0) {
        canvas.drawRect(
          Rect.fromLTRB(tube.left + 1.5, top, tube.right - 1.5, levelTop[i]),
          fillP(const Color(0x22FFFFFF)),
        );
        canvas.drawLine(
          Offset(tube.left + 1.5, levelTop[i]),
          Offset(tube.right - 1.5, levelTop[i]),
          strokeP(const Color(0xFF5B9BC4), 1.5),
        );
        drawLabel(
          canvas,
          switch ((i, test)) {
            (0, ElectrolysisTest.negative) => '氢气',
            (1, ElectrolysisTest.positive) => '氧气',
            _ => '气体',
          },
          Offset(x, top + h * .05),
          size: h * .045,
          color: kInk,
        );
      }
      // 管壁与刻度（刻度只画在一侧）
      canvas.drawLine(
        Offset(tube.left, tube.top),
        Offset(tube.left, tube.bottom),
        strokeP(kGlass, 2.5),
      );
      canvas.drawLine(
        Offset(tube.right, tube.top),
        Offset(tube.right, tube.bottom),
        strokeP(kGlass, 2.5),
      );
      canvas.drawLine(
        Offset(tube.left, tube.top),
        Offset(tube.right, tube.top),
        strokeP(kGlass, 2.5),
      );
      for (var k = 0; k <= kTubeCapacity; k++) {
        final y = top + tubeH * k / kTubeCapacity;
        final len = k % 5 == 0 ? tubeW * .45 : tubeW * .25;
        final fromRight = i == 1;
        final x0 = fromRight ? tube.right : tube.left;
        canvas.drawLine(
          Offset(x0, y),
          Offset(x0 + (fromRight ? -len : len), y),
          strokeP(kGlass, 1.2),
        );
      }
      // 电极
      canvas.drawLine(
        Offset(x, bottom - tubeH * .22),
        Offset(x, bottom + h * .075),
        strokeP(kInk, 3),
      );
      // 气泡
      if (t > 0 && test == ElectrolysisTest.none) {
        for (var b = 0; b < 3; b++) {
          final by = bottom - tubeH * (.24 + .03 * b);
          if (by < levelTop[i] + 6) continue; // 气泡只在水里，升到液面就并入上面的气体
          canvas.drawCircle(
            Offset(x + (b - 1) * tubeW * .22, by),
            2.4,
            strokeP(Colors.white, 1.3),
          );
        }
      }
    }
    // 底部连通的水槽
    final base = Path()
      ..moveTo(xs[0] - tubeW / 2, bottom)
      ..lineTo(xs[0] - tubeW / 2, bottom + h * .09)
      ..lineTo(xs[1] + tubeW / 2, bottom + h * .09)
      ..lineTo(xs[1] + tubeW / 2, bottom);
    canvas.drawPath(base, strokeP(kGlass, 2.5));
    canvas.drawRect(
      Rect.fromLTRB(
        xs[0] - tubeW / 2 + 1.5,
        bottom,
        xs[1] + tubeW / 2 - 1.5,
        bottom + h * .09 - 1.5,
      ),
      fillP(kWater.withValues(alpha: .75)),
    );
    // 直流电源与导线：左管接负极，右管接正极
    final box = Rect.fromLTWH(w * .4, h * .76, w * .2, h * .09);
    final wireY = box.center.dy;
    canvas.drawPath(
      Path()
        ..moveTo(xs[0], bottom + h * .075)
        ..lineTo(xs[0], wireY)
        ..lineTo(box.left, wireY),
      strokeP(kInk, 2),
    );
    canvas.drawPath(
      Path()
        ..moveTo(xs[1], bottom + h * .075)
        ..lineTo(xs[1], wireY)
        ..lineTo(box.right, wireY),
      strokeP(kInk, 2),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(box, const Radius.circular(6)),
      fillP(const Color(0xFFE9EEF4)),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(box, const Radius.circular(6)),
      strokeP(kInk, 1.5),
    );
    drawLabel(
      canvas,
      test == ElectrolysisTest.none ? '直流电源' : '电源已断开',
      Offset(box.center.dx, box.center.dy - h * .02),
      size: h * .042,
      bold: true,
    );
    drawLabel(
      canvas,
      '−　　+',
      Offset(box.center.dx, box.center.dy + h * .025),
      size: h * .05,
      bold: true,
    );
    drawLabel(
      canvas,
      '负极',
      Offset(xs[0] - w * .03, bottom + h * .13),
      size: h * .05,
      color: kAccent,
      bold: true,
      anchor: 1,
    );
    drawLabel(
      canvas,
      '正极',
      Offset(xs[1] + w * .03, bottom + h * .13),
      size: h * .05,
      color: kAccent,
      bold: true,
      anchor: -1,
    );

    // 管顶：颈部、活塞和尖嘴。收集气体时活塞关闭；检验时打开，气体从尖嘴出来。
    final spout = <Offset>[];
    for (var i = 0; i < 2; i++) {
      final open =
          (i == 0 && test == ElectrolysisTest.negative) ||
          (i == 1 && test == ElectrolysisTest.positive);
      final x = xs[i];
      final neckTop = top - h * .07;
      canvas.drawLine(Offset(x, top), Offset(x, neckTop), strokeP(kGlass, 3));
      // 活塞：关闭时手柄横放（挡住通路），打开时手柄竖直（顺着通路）
      final valve = Offset(x, top - h * .035);
      canvas.drawCircle(valve, h * .017, fillP(const Color(0xFFB8C4D2)));
      canvas.drawLine(
        open ? valve.translate(0, -h * .03) : valve.translate(-h * .035, 0),
        open ? valve.translate(0, h * .03) : valve.translate(h * .035, 0),
        strokeP(kInk, 3),
      );
      // 尖嘴：从颈部顶端向右伸出一小段
      final tip = Offset(x + w * .035, neckTop);
      canvas.drawLine(Offset(x, neckTop), tip, strokeP(kGlass, 3));
      spout.add(tip);
      drawLabel(
        canvas,
        open ? '活塞打开' : '活塞关闭',
        Offset(x - w * .035, top - h * .115),
        size: h * .04,
        color: open ? kAccent : kInk,
        bold: open,
      );
    }

    // 检验：燃着的木条在负极管尖嘴口（淡蓝火焰）；带火星的木条在正极管尖嘴口（复燃）
    if (t > 0 && test == ElectrolysisTest.negative) {
      final p = spout[0].translate(w * .008, -h * .01);
      canvas.drawLine(
        Offset(p.dx + w * .1, p.dy - h * .05),
        p,
        strokeP(const Color(0xFF8D6E63), 3),
      );
      final flame = Path()
        ..moveTo(p.dx - 5, p.dy)
        ..quadraticBezierTo(p.dx, p.dy - h * .1, p.dx + 5, p.dy)
        ..close();
      canvas.drawPath(flame, fillP(const Color(0xFF64B5F6)));
    }
    if (t > 0 && test == ElectrolysisTest.positive) {
      final p = spout[1].translate(w * .008, -h * .01);
      canvas.drawLine(
        Offset(p.dx + w * .1, p.dy - h * .05),
        p,
        strokeP(const Color(0xFF8D6E63), 3),
      );
      final flame = Path()
        ..moveTo(p.dx - 7, p.dy)
        ..quadraticBezierTo(p.dx, p.dy - h * .14, p.dx + 7, p.dy)
        ..close();
      canvas.drawPath(flame, fillP(const Color(0xFFFF8A3D)));
      canvas.drawCircle(p, 5, fillP(const Color(0xFFFFE082)));
    }
  }

  // 中间的储水球和细长管：向下通到底部横管，通电产气时水面随之上升。
  void _drawReservoir(
    Canvas canvas,
    double w,
    double h,
    double bottom,
    double gas,
  ) {
    final cx = w * .5;
    final c = Offset(cx, h * .14);
    final r = h * .065;
    final frac = (.4 + .45 * (gas / (12.0))).clamp(0.0, 1.0);
    canvas.drawRect(
      Rect.fromLTRB(cx - w * .012, c.dy + r, cx + w * .012, bottom),
      fillP(kWater.withValues(alpha: .75)),
    );
    canvas.drawLine(
      Offset(cx - w * .012, c.dy + r),
      Offset(cx - w * .012, bottom),
      strokeP(kGlass, 2.2),
    );
    canvas.drawLine(
      Offset(cx + w * .012, c.dy + r),
      Offset(cx + w * .012, bottom),
      strokeP(kGlass, 2.2),
    );
    canvas.save();
    canvas.clipPath(Path()..addOval(Rect.fromCircle(center: c, radius: r - 1)));
    canvas.drawRect(
      Rect.fromLTRB(c.dx - r, c.dy + r - 2 * r * frac, c.dx + r, c.dy + r),
      fillP(kWater.withValues(alpha: .75)),
    );
    canvas.restore();
    canvas.drawCircle(c, r, strokeP(kGlass, 2.5));
    // 铁圈托住储水球，接在立杆上
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r + 4),
      0.2,
      2.7,
      false,
      strokeP(kInk, 2.5),
    );
    canvas.drawLine(
      Offset(w * .12, c.dy + r * .3),
      Offset(cx - r - 4, c.dy + r * .3),
      strokeP(kInk, 2.5),
    );
    drawLabel(canvas, '储水球', Offset(cx + r + w * .045, c.dy), size: h * .04);
  }

  @override
  bool shouldRepaint(_ElectroPainter o) => o.t != t || o.test != test;
}
