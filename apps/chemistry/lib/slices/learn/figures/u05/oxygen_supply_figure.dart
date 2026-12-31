// 简易供氧器原理示意（拓展，课本无装置图）：反应仓 → 加湿瓶 → 氧气出口。
import 'package:material_ui/material_ui.dart';

import '../draw_kit_u4_7.dart';
import '../figure_kit.dart';
import 'oxygen_supply_model.dart';

class OxygenSupplyFigure extends StatefulWidget {
  const OxygenSupplyFigure({super.key});

  @override
  State<OxygenSupplyFigure> createState() => _OxygenSupplyFigureState();
}

class _OxygenSupplyFigureState extends State<OxygenSupplyFigure> {
  bool _mno2 = true;
  double _t = 0;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      FigurePanel(
        caption: '拓展、示意：简易供氧器原理（课本没有这张图，不考结构）',
        child: CustomPaint(
          size: Size.infinite,
          painter: _SupplyPainter(_mno2, _t),
        ),
      ),
      const SizedBox(height: 6),
      FigureChips(
        keyPrefix: 'o2s-m',
        labels: const ['不加二氧化锰', '加二氧化锰'],
        selected: _mno2 ? 1 : 0,
        onSelected: (i) => setState(() => _mno2 = i == 1),
      ),
      FigureSlider(
        label: '反应时间',
        value: _t,
        display: '${(_t * 100).round()}%',
        onChanged: (v) => setState(() => _t = v),
      ),
      FigureNote(oxygenSupplyNote(_t, _mno2)),
    ],
  );
}

class _SupplyPainter extends CustomPainter {
  _SupplyPainter(this.mno2, this.t);
  final bool mno2;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final rate = oxygenOut(t, mno2);
    // 反应仓
    final chamber = Rect.fromLTWH(w * .12, h * .38, w * .26, h * .44);
    drawBeaker(
      canvas,
      chamber,
      liquidColor: const Color(0xFFD6EAF4),
      liquid: .55,
    );
    if (mno2) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(chamber.center.dx, chamber.bottom - h * .03),
          width: chamber.width * .5,
          height: h * .04,
        ),
        fillP(const Color(0xFF3B3B3B)),
      );
    }
    drawLabel(
      canvas,
      '反应仓',
      Offset(chamber.center.dx, chamber.bottom + h * .07),
      size: h * .05,
      bold: true,
    );
    drawLabel(
      canvas,
      '过氧化氢溶液${mno2 ? '＋二氧化锰' : ''}',
      Offset(chamber.center.dx, chamber.bottom + h * .14),
      size: h * .04,
    );
    // 瓶口塞子：导管从塞子穿出
    final stopP = fillP(const Color(0xFFB07D4F));
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          chamber.left - 3,
          chamber.top - h * .03,
          chamber.width + 6,
          h * .05,
        ),
        const Radius.circular(3),
      ),
      stopP,
    );
    // 加湿瓶
    final bottle = Rect.fromLTWH(w * .56, h * .45, w * .22, h * .37);
    drawBeaker(canvas, bottle, liquidColor: kWater, liquid: .6);
    drawLabel(
      canvas,
      '加湿瓶（水）',
      Offset(bottle.center.dx, bottle.bottom + h * .07),
      size: h * .05,
      bold: true,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          bottle.left - 3,
          bottle.top - h * .03,
          bottle.width + 6,
          h * .05,
        ),
        const Radius.circular(3),
      ),
      stopP,
    );
    // 管道：反应仓上方 → 加湿瓶水里 → 出口
    final p = strokeP(kGlass, 2.4);
    canvas.drawPath(
      Path()
        ..moveTo(chamber.center.dx, chamber.top + h * .08)
        ..lineTo(chamber.center.dx, h * .22)
        ..lineTo(bottle.center.dx - w * .04, h * .22)
        ..lineTo(bottle.center.dx - w * .04, bottle.bottom - h * .1),
      p,
    );
    canvas.drawPath(
      Path()
        ..moveTo(bottle.center.dx + w * .04, bottle.top + h * .04)
        ..lineTo(bottle.center.dx + w * .04, h * .22)
        ..lineTo(w * .92, h * .22),
      p,
    );
    drawLabel(
      canvas,
      '氧气出口',
      Offset(w * .92, h * .15),
      size: h * .05,
      anchor: 1,
      bold: true,
    );
    // 气泡：反应仓里，其次加湿瓶水里
    final n = (rate * 7).round();
    for (var i = 0; i < n; i++) {
      canvas.drawCircle(
        Offset(
          chamber.center.dx + (i % 3 - 1) * chamber.width * .18,
          chamber.bottom - h * (.1 + .05 * (i ~/ 3 + (i % 3))),
        ),
        3,
        strokeP(Colors.white, 1.4),
      );
    }
    for (var i = 0; i < (rate * 3).round(); i++) {
      canvas.drawCircle(
        Offset(
          bottle.center.dx - w * .04 + (i % 2 == 0 ? -4 : 4),
          bottle.bottom - h * (.14 + .035 * i),
        ),
        2.6,
        strokeP(Colors.white, 1.3),
      );
    }
    if (rate > .3) {
      final ay = h * .22 + 14;
      final ap = strokeP(kAccent, 2.4);
      canvas.drawLine(Offset(w * .8, ay), Offset(w * .86, ay), ap);
      canvas.drawLine(Offset(w * .86, ay), Offset(w * .86 - 7, ay - 6), ap);
      canvas.drawLine(Offset(w * .86, ay), Offset(w * .86 - 7, ay + 6), ap);
    }
  }

  @override
  bool shouldRepaint(_SupplyPainter o) => o.mno2 != mno2 || o.t != t;
}
