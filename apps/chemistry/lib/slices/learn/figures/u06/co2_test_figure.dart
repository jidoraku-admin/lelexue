// 实验活动3：把二氧化碳通入澄清石灰水（变浑浊）和紫色石蕊溶液（变红）（课本 P155，书页 148）。
// 石蕊变红是因为二氧化碳与水生成碳酸（P137 起）；碳酸不稳定，受热分解后红色褪去。
import 'package:material_ui/material_ui.dart';

import '../draw_kit_u4_7.dart';
import '../figure_kit.dart';

enum Co2Reagent { limewater, litmus }

const Map<Co2Reagent, String> kReagentName = {
  Co2Reagent.limewater: '澄清石灰水',
  Co2Reagent.litmus: '紫色石蕊溶液',
};

/// 通入量 0..1 → 试管里溶液的颜色（线性混合）。
Color reagentColor(Co2Reagent r, double v) => switch (r) {
  Co2Reagent.limewater => Color.lerp(const Color(0x33DCEBF5), const Color(0xFFF3F3EE), v)!,
  Co2Reagent.litmus => Color.lerp(const Color(0xFF7E57C2), const Color(0xFFE53935), v)!,
};

String reagentResult(Co2Reagent r, double v) {
  if (v <= 0) return '${kReagentName[r]}：还没通入二氧化碳。拖动滑块通入气体。';
  switch (r) {
    case Co2Reagent.limewater:
      return v < .5 ? '石灰水开始变浑浊。' : '石灰水变浑浊：这是检验二氧化碳的方法。';
    case Co2Reagent.litmus:
      return v < .5 ? '紫色石蕊开始变红。' : '紫色石蕊变红：二氧化碳与水反应生成了碳酸，碳酸使石蕊变红。';
  }
}

class Co2TestFigure extends StatefulWidget {
  const Co2TestFigure({super.key});

  @override
  State<Co2TestFigure> createState() => _Co2TestFigureState();
}

class _Co2TestFigureState extends State<Co2TestFigure> {
  Co2Reagent _r = Co2Reagent.limewater;
  double _v = 0;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      FigurePanel(
        caption: '示意图：二氧化碳从导管通入试管，溶液颜色随通入量改变',
        child: CustomPaint(size: Size.infinite, painter: _Co2Painter(_r, _v)),
      ),
      const SizedBox(height: 6),
      FigureChips(
        keyPrefix: 'co2t-r',
        labels: [for (final r in Co2Reagent.values) kReagentName[r]!],
        selected: _r.index,
        onSelected: (i) => setState(() {
          _r = Co2Reagent.values[i];
          _v = 0;
        }),
      ),
      FigureSlider(
        label: '通入',
        value: _v,
        display: '${(_v * 100).round()}%',
        onChanged: (v) => setState(() => _v = v),
      ),
      FigureNote(reagentResult(_r, _v)),
    ],
  );
}

class _Co2Painter extends CustomPainter {
  _Co2Painter(this.r, this.v);
  final Co2Reagent r;
  final double v;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final tube = Rect.fromLTWH(w * .52, h * .38, w * .16, h * .5);
    final liquid = Rect.fromLTRB(tube.left + 2, tube.top + tube.height * .3, tube.right - 2, tube.bottom - 2);
    canvas.drawRRect(
      RRect.fromRectAndCorners(liquid, bottomLeft: Radius.circular(w * .08), bottomRight: Radius.circular(w * .08)),
      fillP(reagentColor(r, v)),
    );
    canvas.drawPath(
      Path()
        ..moveTo(tube.left, tube.top)
        ..lineTo(tube.left, tube.bottom - w * .08)
        ..quadraticBezierTo(tube.left, tube.bottom, tube.center.dx, tube.bottom)
        ..quadraticBezierTo(tube.right, tube.bottom, tube.right, tube.bottom - w * .08)
        ..lineTo(tube.right, tube.top),
      strokeP(kGlass, 2.5),
    );
    // 导管伸入液面以下
    final cx = tube.center.dx;
    canvas.drawLine(Offset(w * .2, h * .3), Offset(cx, h * .3), strokeP(kGlass, 2.2));
    canvas.drawLine(Offset(cx, h * .3), Offset(cx, tube.bottom - tube.height * .2), strokeP(kGlass, 2.2));
    if (v > 0) {
      for (var i = 0; i < 3; i++) {
        canvas.drawCircle(Offset(cx + (i - 1) * 8, tube.bottom - tube.height * (.28 + .06 * i)), 3, strokeP(Colors.white, 1.4));
      }
    }
    drawLabel(canvas, '二氧化碳', Offset(w * .2, h * .22), size: h * .055);
    drawLabel(canvas, kReagentName[r]!, Offset(cx, tube.bottom + h * .07), size: h * .055, bold: true);
    drawLabel(canvas, '实验活动 3', Offset(w * .04, h * .08), size: h * .065, bold: true, anchor: -1);
  }

  @override
  bool shouldRepaint(_Co2Painter o) => o.r != r || o.v != v;
}
