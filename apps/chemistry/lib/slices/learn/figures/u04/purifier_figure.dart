// 净水器示意图（课本图 4-12，书页 88）：选「课本图」或「自制净水器（拓展）」，拖滑块看水流过滤层。
import 'package:material_ui/material_ui.dart';

import '../draw_kit_u4_7.dart';
import '../figure_kit.dart';
import 'purifier_model.dart';

class PurifierFigure extends StatefulWidget {
  const PurifierFigure({super.key});

  @override
  State<PurifierFigure> createState() => _PurifierFigureState();
}

class _PurifierFigureState extends State<PurifierFigure> {
  PurifierKind _k = PurifierKind.homemade; // 本屏文字讲自制净水器，先看它；再切到课本图 4-12 对照
  double _t = 0;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      FigurePanel(
        caption: _k == PurifierKind.textbook
            ? '示意图（课本图 4-12）：下进上出，中间一层活性炭'
            : '拓展：课本没有这张图，不作考试内容',
        child: CustomPaint(
          size: Size.infinite,
          painter: _PurifierPainter(_k, _t),
        ),
      ),
      const SizedBox(height: 6),
      FigureChips(
        keyPrefix: 'pur-k',
        labels: [for (final k in PurifierKind.values) kPurifierName[k]!],
        selected: _k.index,
        onSelected: (i) => setState(() => _k = PurifierKind.values[i]),
      ),
      FigureSlider(
        label: '水流',
        value: _t,
        display: '${(_t * 100).round()}%',
        onChanged: (v) => setState(() => _t = v),
      ),
      FigureNote(purifierNote(_k, _t)),
    ],
  );
}

class _PurifierPainter extends CustomPainter {
  _PurifierPainter(this.k, this.t);
  final PurifierKind k;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final col = Rect.fromLTWH(w * .4, h * .2, w * .2, h * .62);
    final dirty = outletColor(0);
    final clean = outletColor(t);
    // 圆筒里先全是水；水质由进水（浑）到出水（随 t 变清）渐变
    canvas.drawRect(
      col.deflate(2),
      fillP(Color.lerp(dirty, clean, .5)!.withValues(alpha: .35)),
    );
    final layers = k == PurifierKind.textbook
        ? <(String, Color, double)>[('活性炭', const Color(0xFF3A3F47), .5)]
        : <(String, Color, double)>[
            ('小卵石', const Color(0xFFB9A98F), .17),
            ('石英砂', const Color(0xFFE6D9B8), .17),
            ('活性炭', const Color(0xFF3A3F47), .2),
            ('膨松棉', const Color(0xFFF5F5F0), .14),
          ];
    final total = layers.fold<double>(0, (a, l) => a + l.$3);
    var y = col.top + col.height * (1 - total) / 2;
    for (final l in layers) {
      final r = Rect.fromLTWH(
        col.left + 2,
        y,
        col.width - 4,
        col.height * l.$3,
      );
      canvas.drawRect(r, fillP(l.$2));
      drawLabel(
        canvas,
        l.$1,
        Offset(col.right + w * .03, r.center.dy),
        size: h * .05,
        anchor: -1,
      );
      y += r.height;
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(col, const Radius.circular(8)),
      strokeP(kGlass, 2.5),
    );
    final inColor = dirty;
    final outC = clean;
    if (k == PurifierKind.textbook) {
      // 进水口左下、出水口左上；水从下往上
      canvas.drawLine(
        Offset(w * .22, col.bottom - h * .08),
        Offset(col.left, col.bottom - h * .08),
        strokeP(inColor, 7),
      );
      canvas.drawLine(
        Offset(col.left, col.top + h * .08),
        Offset(w * .22, col.top + h * .08),
        strokeP(outC, 7),
      );
      drawLabel(
        canvas,
        '进水口',
        Offset(w * .2, col.bottom - h * .08),
        size: h * .05,
        anchor: 1,
      );
      drawLabel(
        canvas,
        '出水口',
        Offset(w * .2, col.top + h * .08),
        size: h * .05,
        anchor: 1,
      );
      drawArrowUp(
        canvas,
        Offset(col.left + col.width * .22, col.bottom - h * .12),
        h * .38,
        kAccent,
      );
    } else {
      // 上面倒入浑水，底部流出清水；水从上往下
      canvas.drawLine(
        Offset(col.center.dx, col.top - h * .12),
        Offset(col.center.dx, col.top),
        strokeP(inColor, 7),
      );
      canvas.drawLine(
        Offset(col.center.dx, col.bottom),
        Offset(col.center.dx, col.bottom + h * .1),
        strokeP(outC, 7),
      );
      drawLabel(
        canvas,
        '浑水',
        Offset(col.center.dx - w * .04, col.top - h * .12),
        size: h * .05,
        anchor: 1,
      );
      drawLabel(
        canvas,
        '出水',
        Offset(col.center.dx - w * .04, col.bottom + h * .1),
        size: h * .05,
        anchor: 1,
      );
      drawArrowDown(
        canvas,
        Offset(col.left + col.width * .15, col.top + h * .04),
        h * .5,
        kAccent,
      );
    }
    if (k == PurifierKind.homemade) {
      drawLabel(
        canvas,
        '拓展',
        Offset(w * .06, h * .1),
        size: h * .06,
        color: kAccent,
        bold: true,
        anchor: -1,
      );
    }
  }

  @override
  bool shouldRepaint(_PurifierPainter o) => o.k != k || o.t != t;
}
