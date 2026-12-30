// 二氧化碳的性质演示（课本 P136，书页 129 起）：
// 实验 6-3 把二氧化碳沿杯壁倒入有高低两支燃着蜡烛的烧杯，低处的蜡烛先熄灭，说明密度比空气大、不燃烧也不支持燃烧。
// 实验 6-4 塑料瓶里装满二氧化碳，倒入水、旋紧瓶盖振荡，瓶子变瘪，说明二氧化碳能溶于水。
import 'package:material_ui/material_ui.dart';

import '../draw_kit_u4_7.dart';
import '../figure_kit.dart';

/// 倒入的二氧化碳占烧杯高度的比例 → 哪支蜡烛还亮着（低蜡烛 0.3 高度，高蜡烛 0.7 高度）。
({bool low, bool high}) candlesLit(double level) =>
    (low: level < .3, high: level < .7);

class PourCo2Figure extends StatefulWidget {
  const PourCo2Figure({super.key});

  @override
  State<PourCo2Figure> createState() => _PourCo2FigureState();
}

class _PourCo2FigureState extends State<PourCo2Figure> {
  double _level = 0;

  String _note() {
    final c = candlesLit(_level);
    if (_level <= 0) return '两支蜡烛都在燃烧。拖动滑块，把二氧化碳沿杯壁慢慢倒进烧杯。';
    if (c.low) return '二氧化碳沉在杯底，还没到低处蜡烛的高度，两支蜡烛仍在燃烧。';
    if (c.high) return '低处的蜡烛先熄灭：二氧化碳的密度比空气大，沉在底部；它不燃烧，也不支持燃烧。';
    return '高处的蜡烛也熄灭了：二氧化碳越积越多，淹没了两支蜡烛。';
  }

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      FigurePanel(
        caption: '示意图：把二氧化碳像倒水一样倒入烧杯（看不见的气体用淡蓝色表示）',
        child: CustomPaint(size: Size.infinite, painter: _PourPainter(_level)),
      ),
      FigureSlider(
        label: '倒入',
        value: _level,
        display: '${(_level * 100).round()}%',
        onChanged: (v) => setState(() => _level = v),
      ),
      FigureNote(_note()),
    ],
  );
}

class _PourPainter extends CustomPainter {
  _PourPainter(this.level);
  final double level;

  void _candle(Canvas canvas, Offset base, double h, bool lit) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(base.dx - 7, base.dy - h, 14, h), const Radius.circular(2)),
      fillP(const Color(0xFFF4E9C8)),
    );
    canvas.drawLine(Offset(base.dx, base.dy - h), Offset(base.dx, base.dy - h - 5), strokeP(kInk, 1.6));
    if (lit) {
      canvas.drawOval(
        Rect.fromCenter(center: Offset(base.dx, base.dy - h - 14), width: 11, height: 20),
        fillP(const Color(0xFFFFA726)),
      );
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final bk = Rect.fromLTWH(w * .3, h * .3, w * .4, h * .58);
    // 二氧化碳气层（从底向上）
    final gas = bk.height * level;
    canvas.drawRect(
      Rect.fromLTRB(bk.left + 2, bk.bottom - gas, bk.right - 2, bk.bottom - 2),
      fillP(const Color(0x667FB8E8)),
    );
    canvas.drawPath(
      Path()
        ..moveTo(bk.left, bk.top)
        ..lineTo(bk.left, bk.bottom)
        ..lineTo(bk.right, bk.bottom)
        ..lineTo(bk.right, bk.top),
      strokeP(kGlass, 2.5),
    );
    final lit = candlesLit(level);
    final lowH = bk.height * .3;
    final highH = bk.height * .7;
    // 低蜡烛立在杯底，高蜡烛放在杯底的支架（画成细柱）上。
    _candle(canvas, Offset(bk.left + bk.width * .3, bk.bottom - 2), lowH * .55, lit.low);
    canvas.drawRect(Rect.fromLTWH(bk.left + bk.width * .7 - 3, bk.bottom - highH * .7 + 2, 6, highH * .7 - 4), fillP(const Color(0xFFB9A98C)));
    _candle(canvas, Offset(bk.left + bk.width * .7, bk.bottom - highH * .7), lowH * .55, lit.high);
    drawLabel(canvas, '低处蜡烛', Offset(bk.left + bk.width * .3, bk.bottom + h * .05), size: h * .05);
    drawLabel(canvas, '高处蜡烛', Offset(bk.left + bk.width * .7, bk.bottom + h * .05), size: h * .05);
    // 倾倒的集气瓶
    if (level > 0 && level < 1) {
      canvas.save();
      canvas.translate(bk.left - w * .02, bk.top - h * .06);
      canvas.rotate(-.9);
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(-w * .04, -h * .2, w * .08, h * .2), const Radius.circular(4)),
        fillP(const Color(0x667FB8E8)),
      );
      canvas.restore();
      drawLabel(canvas, '二氧化碳', Offset(bk.left - w * .1, bk.top - h * .18), size: h * .05);
    }
    drawLabel(canvas, '实验 6-3', Offset(w * .04, h * .08), size: h * .065, bold: true, anchor: -1);
  }

  @override
  bool shouldRepaint(_PourPainter o) => o.level != level;
}

class BottleFigure extends StatefulWidget {
  const BottleFigure({super.key});

  @override
  State<BottleFigure> createState() => _BottleFigureState();
}

class _BottleFigureState extends State<BottleFigure> {
  double _shake = 0;

  String _note() {
    if (_shake <= 0) return '塑料瓶里装满二氧化碳，倒入约三分之一的水，旋紧瓶盖。拖动滑块表示振荡。';
    if (_shake < .6) return '振荡中：二氧化碳在慢慢溶进水里，瓶内气体减少，瓶子开始变瘪。';
    return '瓶子变瘪了：说明二氧化碳能溶于水。（溶于水生成的碳酸不稳定，受热又会分解放出二氧化碳。）';
  }

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      FigurePanel(
        caption: '示意图：瓶子的形变用来表示瓶内气体变少',
        child: CustomPaint(size: Size.infinite, painter: _BottlePainter(_shake)),
      ),
      FigureSlider(
        label: '振荡',
        value: _shake,
        display: '${(_shake * 100).round()}%',
        onChanged: (v) => setState(() => _shake = v),
      ),
      FigureNote(_note()),
    ],
  );
}

class _BottlePainter extends CustomPainter {
  _BottlePainter(this.shake);
  final double shake;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final bw = w * .24;
    final cx = w * .5;
    final top = h * .25;
    final bot = h * .88;
    final dent = bw * .16 * shake; // 振荡越久，两侧凹得越深
    final l = cx - bw / 2;
    final r = cx + bw / 2;
    final midY = (top + bot) / 2;
    final body = Path()
      ..moveTo(l, top)
      ..quadraticBezierTo(l + 2 * dent, midY, l, bot)
      ..lineTo(r, bot)
      ..quadraticBezierTo(r - 2 * dent, midY, r, top)
      ..close();
    canvas.drawPath(body, fillP(const Color(0x337FB8E8)));
    canvas.save();
    canvas.clipPath(body);
    canvas.drawRect(Rect.fromLTRB(l, bot - (bot - top) * .35, r, bot), fillP(kWater));
    canvas.restore();
    canvas.drawPath(body, strokeP(kGlass, 2.5));
    canvas.drawRect(Rect.fromCenter(center: Offset(cx, top - h * .03), width: w * .08, height: h * .05), fillP(const Color(0xFFD9641E)));
    // 瓶内气体粒子：随振荡减少（最多 6 个）
    final n = (6 * (1 - shake)).ceil();
    for (var i = 0; i < n; i++) {
      final x = cx + (i % 2 == 0 ? -1 : 1) * bw * .15;
      canvas.drawCircle(Offset(x, top + (bot - top) * (.08 + .09 * i)), 5, fillP(const Color(0xFF6A8FB5)));
    }
    drawLabel(canvas, '实验 6-4', Offset(w * .04, h * .08), size: h * .065, bold: true, anchor: -1);
    drawLabel(canvas, '气体：二氧化碳', Offset(cx + bw / 2 + 14, h * .4), size: h * .05, anchor: -1);
    drawLabel(canvas, '水', Offset(cx + bw / 2 + 14, h * .75), size: h * .05, anchor: -1);
  }

  @override
  bool shouldRepaint(_BottlePainter o) => o.shake != shake;
}
