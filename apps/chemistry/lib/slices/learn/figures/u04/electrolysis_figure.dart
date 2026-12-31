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
        caption: '示意图：电解水器（带刻度玻璃管、铁架台、直流电源）；刻度是格数，不对应具体毫升',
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
    final top = h * .26;
    final bottom = h * .6;
    final xs = [w * .36, w * .64]; // 左：负极，右：正极
    final tubeH = bottom - top;

    // 铁架台：立杆、底座、夹子
    final rodX = w * .12;
    canvas.drawLine(
      Offset(rodX, h * .2),
      Offset(rodX, h * .9),
      strokeP(kInk, 4),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(rodX - w * .06, h * .9, w * .8, h * .035),
        const Radius.circular(3),
      ),
      fillP(const Color(0xFFB8C4D2)),
    );
    // 夹子：横臂接到左管外侧，夹住两根管（不穿过管内）
    final armY = h * .4;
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
    drawLabel(canvas, '铁架台', Offset(rodX, h * .97), size: h * .045);

    // 水：整个装置里先装满，气体把水挤下去
    final vols = [hydrogenVolume(t), oxygenVolume(t)];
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
      if (t > 0) {
        for (var b = 0; b < 3; b++) {
          final by = bottom - tubeH * (.28 + .1 * b);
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
    final box = Rect.fromLTWH(w * .4, h * .72, w * .2, h * .1);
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
      '直流电源',
      Offset(box.center.dx, box.center.dy - h * .02),
      size: h * .045,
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

    // 检验：燃着的木条（负极管口，淡蓝火焰）/ 带火星的木条（正极管，插入后复燃）
    if (t > 0 && test == ElectrolysisTest.negative) {
      final p = Offset(xs[0], top - h * .03);
      canvas.drawLine(
        Offset(p.dx - w * .12, p.dy - h * .06),
        p,
        strokeP(const Color(0xFF8D6E63), 3),
      );
      final flame = Path()
        ..moveTo(p.dx - 5, p.dy)
        ..quadraticBezierTo(p.dx, p.dy - h * .12, p.dx + 5, p.dy)
        ..close();
      canvas.drawPath(flame, fillP(const Color(0xFF64B5F6)));
      drawLabel(
        canvas,
        '淡蓝色火焰',
        Offset(p.dx - w * .02, p.dy - h * .12),
        size: h * .05,
        color: const Color(0xFF1976D2),
        bold: true,
      );
    }
    if (t > 0 && test == ElectrolysisTest.positive) {
      final p = Offset(xs[1], top + tubeH * .32);
      canvas.drawLine(
        Offset(p.dx + w * .14, p.dy - h * .04),
        p,
        strokeP(const Color(0xFF8D6E63), 3),
      );
      canvas.drawCircle(p, 8, fillP(const Color(0x66FF8A3D)));
      canvas.drawCircle(p, 4, fillP(const Color(0xFFFF5722)));
      drawLabel(
        canvas,
        '木条复燃',
        Offset(p.dx + w * .19, p.dy - h * .07),
        size: h * .05,
        color: kAccent,
        bold: true,
      );
    }
  }

  @override
  bool shouldRepaint(_ElectroPainter o) => o.t != t || o.test != test;
}
