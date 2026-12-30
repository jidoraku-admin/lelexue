// 探究燃烧条件（课本 P166，书页 159）：铜片上的白磷、红磷，热水里的白磷。
// 白磷、红磷的实验由老师演示，示意图里学生只拖开关看现象。
import 'package:material_ui/material_ui.dart';

import '../draw_kit_u4_7.dart';
import '../figure_kit.dart';
import 'burn_model.dart';

class BurnFigure extends StatefulWidget {
  const BurnFigure({super.key, this.initialHot = false, this.showOxygen = true});
  final bool initialHot;
  final bool showOxygen;

  @override
  State<BurnFigure> createState() => _BurnFigureState();
}

class _BurnFigureState extends State<BurnFigure> with SingleTickerProviderStateMixin {
  late bool _hot = widget.initialHot;
  bool _o2 = false;
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  String _note(BurnState s) {
    final w = burnOf(Item.whiteP, s);
    final r = burnOf(Item.redP, s);
    final u = burnOf(Item.whitePInWater, s);
    return '铜片上的白磷：${w.burns ? '燃烧' : '不燃烧'}（${w.why}）。'
        '铜片上的红磷：${r.burns ? '燃烧' : '不燃烧'}（${r.why}）。'
        '${widget.showOxygen ? '水中的白磷：${u.burns ? '燃烧' : '不燃烧'}（${u.why}）。' : ''}';
  }

  @override
  Widget build(BuildContext context) {
    final s = BurnState(hot: _hot, oxygen: _o2);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        FigurePanel(
          caption: '示意图：燃烧要同时具备三个条件。白磷有毒，实验由老师演示',
          child: AnimatedBuilder(
            animation: _c,
            builder: (_, _) => CustomPaint(
              size: Size.infinite,
              painter: _BurnPainter(s, _c.value, widget.showOxygen),
            ),
          ),
        ),
        const SizedBox(height: 6),
        FigureChips(
          keyPrefix: 'burn-hot',
          labels: const ['烧杯里是冷水', '烧杯里是热水'],
          selected: _hot ? 1 : 0,
          onSelected: (i) => setState(() => _hot = i == 1),
        ),
        if (widget.showOxygen) ...[
          const SizedBox(height: 4),
          FigureChips(
            keyPrefix: 'burn-o2',
            labels: const ['水下白磷：不通氧气', '水下白磷：通入氧气'],
            selected: _o2 ? 1 : 0,
            onSelected: (i) => setState(() => _o2 = i == 1),
          ),
        ],
        FigureNote(_note(s)),
      ],
    );
  }
}

class _BurnPainter extends CustomPainter {
  _BurnPainter(this.s, this.t, this.showWater);
  final BurnState s;
  final double t;
  final bool showWater;

  void _flame(Canvas canvas, Offset base, double sz) {
    final k = 1 + .12 * t;
    final p = Path()
      ..moveTo(base.dx - sz * .5, base.dy)
      ..quadraticBezierTo(base.dx - sz * .6, base.dy - sz, base.dx, base.dy - sz * 1.7 * k)
      ..quadraticBezierTo(base.dx + sz * .6, base.dy - sz, base.dx + sz * .5, base.dy)
      ..close();
    canvas.drawPath(p, fillP(const Color(0xFFFFA726)));
    canvas.drawPath(
      Path()
        ..moveTo(base.dx - sz * .25, base.dy)
        ..quadraticBezierTo(base.dx - sz * .3, base.dy - sz * .5, base.dx, base.dy - sz * .9 * k)
        ..quadraticBezierTo(base.dx + sz * .3, base.dy - sz * .5, base.dx + sz * .25, base.dy)
        ..close(),
      fillP(const Color(0xFFFFE082)),
    );
  }

  void _lump(Canvas canvas, Offset c, Color col, double r) {
    canvas.drawOval(Rect.fromCenter(center: c, width: r * 2, height: r * 1.2), fillP(col));
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final beaker = Rect.fromLTWH(w * .1, h * .36, w * .8, h * .5);
    // 烧杯与水
    final water = Rect.fromLTRB(beaker.left + 3, beaker.top + beaker.height * .3, beaker.right - 3, beaker.bottom - 2);
    canvas.drawRect(water, fillP(s.hot ? const Color(0xFFF6C6B0) : kWater));
    canvas.drawPath(
      Path()
        ..moveTo(beaker.left, beaker.top)
        ..lineTo(beaker.left, beaker.bottom)
        ..lineTo(beaker.right, beaker.bottom)
        ..lineTo(beaker.right, beaker.top),
      strokeP(kGlass, 2.5),
    );
    // 铜片（盖在水面上）
    final plate = Rect.fromLTWH(beaker.left + w * .04, beaker.top + beaker.height * .2, w * .72, h * .045);
    canvas.drawRRect(RRect.fromRectAndRadius(plate, const Radius.circular(3)), fillP(const Color(0xFFC8783C)));
    drawLabel(canvas, '铜片', Offset(plate.left + w * .05, plate.top - h * .045), size: h * .05, anchor: -1);
    // 热水：温度标
    drawLabel(
      canvas,
      s.hot ? '热水（温度够高）' : '冷水',
      Offset(beaker.left + w * .05, beaker.bottom - h * .05),
      size: h * .052,
      color: s.hot ? kAccent : kInk,
      anchor: -1,
    );
    final wp = Offset(plate.left + plate.width * .22, plate.top);
    final rp = Offset(plate.left + plate.width * .72, plate.top);
    _lump(canvas, wp.translate(0, -h * .015), const Color(0xFFF5EBC8), h * .035);
    _lump(canvas, rp.translate(0, -h * .015), const Color(0xFFB03030), h * .035);
    if (burnOf(Item.whiteP, s).burns) _flame(canvas, wp.translate(0, -h * .03), h * .075);
    if (burnOf(Item.redP, s).burns) _flame(canvas, rp.translate(0, -h * .03), h * .075);
    drawLabel(canvas, '白磷', wp.translate(0, -h * .30), size: h * .055, bold: true);
    drawLabel(canvas, '红磷', rp.translate(0, -h * .30), size: h * .055, bold: true);
    final wMark = burnOf(Item.whiteP, s).burns;
    drawLabel(canvas, wMark ? '燃烧' : '不燃烧', wp.translate(0, -h * .23), size: h * .05, color: wMark ? kAccent : kInk);
    drawLabel(canvas, '不燃烧', rp.translate(0, -h * .23), size: h * .05);
    if (showWater) {
      final u = Offset(beaker.right - w * .13, beaker.bottom - beaker.height * .42);
      _lump(canvas, u, const Color(0xFFF5EBC8), h * .035);
      final b = burnOf(Item.whitePInWater, s);
      if (b.burns) _flame(canvas, u.translate(0, -h * .02), h * .07);
      if (_o2Visible) {
        for (var i = 0; i < 4; i++) {
          canvas.drawCircle(
            u.translate((i - 1.5) * 7, h * .05 + 9 * i - t * 12),
            3,
            strokeP(Colors.white, 1.5),
          );
        }
      }
      drawLabel(canvas, '水下白磷', u.translate(0, h * .085), size: h * .05, bold: true);
      drawLabel(canvas, b.burns ? '燃烧' : '不燃烧', u.translate(-h * .11, -h * .04), size: h * .05, color: b.burns ? kAccent : kInk);
    }
    drawLabel(canvas, '三个条件缺一不可：可燃物、氧气、温度达到着火点', Offset(w * .5, h * .055), size: h * .05, bold: true);
  }

  bool get _o2Visible => s.oxygen;

  @override
  bool shouldRepaint(_BurnPainter o) => o.s.hot != s.hot || o.s.oxygen != s.oxygen || o.t != t;
}
