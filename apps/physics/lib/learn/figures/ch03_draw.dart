// 第 3 章配图共用的画布与零件：固定 328 宽的设计坐标（360 宽手机去掉左右边距），宽屏等比放大。
// 刻度位置都由 [scaleY]、[scaleX] 算出，不手摆像素。
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/lx_ui.dart' show LxColors, LxTheme;

const double kFigW = 328;

/// 竖直刻度：读数 v 对应的 y。yMin 是最小刻线、yMax 是最大刻线的 y（yMax < yMin）。
double scaleY(num v, num min, num max, double yMin, double yMax) =>
    yMin + (yMax - yMin) * (v - min) / (max - min);

/// 水平刻度：读数 v 对应的 x。
double scaleX(num v, num min, num max, double xMin, double xMax) =>
    xMin + (xMax - xMin) * (v - min) / (max - min);

const Color cInk = LxColors.text;
const Color cSoft = LxColors.textSecondary;
const Color cGlass = Color(0xFF7C8AA8);
const Color cWater = Color(0xFFBFE0F7);
const Color cWaterEdge = Color(0xFF4A8FC2);
const Color cHotWater = Color(0xFFFFD9B8);
const Color cLiquid = Color(0xFFE53935); // 温度计里染成红色的液体，不表示对错
const Color cHeat = Color(0xFFB94E08); // 吸热
const Color cCool = Color(0xFF1A66C8); // 放热
const Color cIce = Color(0xFFE4F4FD);
const Color cOk = Color(0xFF1B7F43);

Paint fill(Color c) => Paint()..color = c;
Paint line(Color c, [double w = 1.5]) => Paint()
  ..color = c
  ..strokeWidth = w
  ..style = PaintingStyle.stroke
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

/// 画文字；ax、ay 为锚点（0 左/上，0.5 居中，1 右/下）。字号不小于 12。
void label(
  Canvas c,
  String s,
  double x,
  double y, {
  double size = 12,
  Color color = cInk,
  double ax = 0.5,
  double ay = 0.5,
  bool bold = false,
  double maxWidth = kFigW,
}) {
  assert(size >= 12);
  final tp = TextPainter(
    text: TextSpan(
      text: s,
      style: TextStyle(
        fontFamily: LxTheme.fontFamily,
        fontSize: size,
        height: 1.2,
        color: color,
        fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
      ),
    ),
    textAlign: TextAlign.center,
    textDirection: TextDirection.ltr,
  )..layout(maxWidth: maxWidth);
  tp.paint(c, Offset(x - tp.width * ax, y - tp.height * ay));
}

void dashed(Canvas c, Offset a, Offset b, Paint p, [double on = 4]) {
  final d = (b - a).distance;
  final u = (b - a) / d;
  for (double s = 0; s < d; s += on * 2) {
    c.drawLine(a + u * s, a + u * math.min(s + on, d), p);
  }
}

void arrow(Canvas c, Offset a, Offset b, Color color, [double w = 2]) {
  final p = line(color, w);
  final u = (b - a) / (b - a).distance;
  final n = Offset(-u.dy, u.dx);
  final h = 5 + w;
  c.drawLine(a, b - u * (h * 0.6), p);
  c.drawPath(
    Path()
      ..moveTo(b.dx, b.dy)
      ..lineTo((b - u * h + n * h * 0.55).dx, (b - u * h + n * h * 0.55).dy)
      ..lineTo((b - u * h - n * h * 0.55).dx, (b - u * h - n * h * 0.55).dy)
      ..close(),
    fill(color),
  );
}

/// 向上飘的弯曲箭头（表示看不见的蒸气往上跑，只示方向）。
void wavyUp(Canvas c, double x, double y0, double y1, Color color) {
  final p = Path()..moveTo(x, y0);
  final n = 3;
  final h = (y0 - y1) / n;
  for (var i = 0; i < n; i++) {
    final dx = i.isEven ? 5.0 : -5.0;
    p.quadraticBezierTo(x + dx, y0 - h * (i + 0.5), x, y0 - h * (i + 1));
  }
  c.drawPath(p, line(color, 1.6));
  c.drawPath(
    Path()
      ..moveTo(x, y1 - 6)
      ..lineTo(x - 4, y1 + 2)
      ..lineTo(x + 4, y1 + 2)
      ..close(),
    fill(color),
  );
}

/// 上开口的烧杯，水面在 waterY。
void beaker(
  Canvas c,
  Rect r,
  double waterY, {
  Color water = cWater,
  Color edge = cWaterEdge,
}) {
  c.drawRRect(
    RRect.fromRectAndCorners(
      Rect.fromLTRB(r.left + 2, waterY, r.right - 2, r.bottom - 2),
      bottomLeft: const Radius.circular(8),
      bottomRight: const Radius.circular(8),
    ),
    fill(water),
  );
  c.drawLine(
    Offset(r.left + 2, waterY),
    Offset(r.right - 2, waterY),
    line(edge, 1.5),
  );
  c.drawPath(
    Path()
      ..moveTo(r.left - 5, r.top)
      ..lineTo(r.left, r.top + 5)
      ..lineTo(r.left, r.bottom - 9)
      ..quadraticBezierTo(r.left, r.bottom, r.left + 9, r.bottom)
      ..lineTo(r.right - 9, r.bottom)
      ..quadraticBezierTo(r.right, r.bottom, r.right, r.bottom - 9)
      ..lineTo(r.right, r.top),
    line(cGlass, 2),
  );
}

/// 酒精灯；(x, y) 是火焰尖端。lit 为假时不画火焰。
void lamp(Canvas c, double x, double y, {bool lit = true}) {
  if (lit) {
    for (final (k, col) in [
      (1.0, const Color(0xFFFF9A3D)),
      (0.55, const Color(0xFFFFE08A)),
    ]) {
      final b = y + 24, t = b - 24 * k, w = 8 * k;
      c.drawPath(
        Path()
          ..moveTo(x, t)
          ..quadraticBezierTo(x + w * 1.6, b - 6 * k, x, b)
          ..quadraticBezierTo(x - w * 1.6, b - 6 * k, x, t),
        fill(col),
      );
    }
  }
  c.drawRect(Rect.fromLTWH(x - 4, y + 23, 8, 8), fill(cSoft));
  final body = Path()
    ..moveTo(x - 8, y + 31)
    ..lineTo(x + 8, y + 31)
    ..lineTo(x + 22, y + 52)
    ..lineTo(x - 22, y + 52)
    ..close();
  c.drawPath(body, fill(const Color(0xFFE3ECF8)));
  c.drawPath(body, line(cGlass, 1.6));
}

/// 带刻度的实验室温度计：竖直放置，液柱上表面由 [scaleY] 算出。
/// [x] 是液柱中线；刻线从液柱右侧画起。[value] 为空时只画玻璃泡里的液体。
void thermometer(
  Canvas c, {
  required double x,
  required double yMin,
  required double yMax,
  required int min,
  required int max,
  required double value,
  bool numbers = true,
  int step = 1,
}) {
  final right = numbers ? 38.0 : 16.0;
  final body = RRect.fromLTRBR(
    x - 9,
    yMax - 14,
    x + right,
    yMin + 12,
    const Radius.circular(8),
  );
  c.drawRRect(body, fill(Colors.white));
  c.drawRRect(body, line(cGlass, 1.4));
  final bulb = RRect.fromLTRBR(
    x - 6,
    yMin + 8,
    x + 6,
    yMin + 34,
    const Radius.circular(6),
  );
  c.drawRRect(bulb, fill(cLiquid));
  c.drawRRect(bulb, line(cGlass, 1.2));
  c.drawLine(
    Offset(x, yMax - 6),
    Offset(x, yMin + 10),
    line(const Color(0xFFDDE3EF), 4)..strokeCap = StrokeCap.butt,
  );
  c.drawLine(
    Offset(x, scaleY(value, min, max, yMin, yMax)),
    Offset(x, yMin + 10),
    line(cLiquid, 4)..strokeCap = StrokeCap.butt,
  );
  for (var v = min; v <= max; v += step) {
    final y = scaleY(v, min, max, yMin, yMax);
    final big = v % 10 == 0, mid = v % 5 == 0;
    c.drawLine(
      Offset(x + 3, y),
      Offset(x + (big ? 13 : (mid ? 10 : 7)), y),
      line(cInk, big ? 1.2 : 0.7)..strokeCap = StrokeCap.butt,
    );
    if (big && numbers) {
      label(c, '$v'.replaceAll('-', '−'), x + 26, y);
    }
  }
}

class FigPainter extends CustomPainter {
  FigPainter(this.draw, this.token);
  final void Function(Canvas c) draw;

  /// 画面依赖的状态；变了才重画。
  final Object token;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / kFigW);
    draw(canvas);
  }

  @override
  bool shouldRepaint(FigPainter old) => old.token != token;
}

/// 一张配图：画布（读屏只读一句「图：……」）＋可选控件＋实时读数。
class FigureFrame extends StatelessWidget {
  const FigureFrame({
    super.key,
    required this.height,
    required this.semantics,
    required this.draw,
    required this.token,
    this.canvasKey,
    this.controls = const [],
    this.readout,
    this.readoutKey,
    this.note,
  });

  final double height;
  final String semantics;
  final void Function(Canvas c) draw;
  final Object token;
  final Key? canvasKey;
  final List<Widget> controls;
  final String? readout;
  final Key? readoutKey;
  final String? note;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              container: true,
              image: true,
              label: '图：$semantics',
              child: ExcludeSemantics(
                child: AspectRatio(
                  aspectRatio: kFigW / height,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: LxColors.outline),
                    ),
                    child: CustomPaint(
                      key: canvasKey,
                      painter: FigPainter(draw, token),
                    ),
                  ),
                ),
              ),
            ),
            ...controls,
            if (readout != null) ...[
              const SizedBox(height: 4),
              Semantics(
                container: true,
                liveRegion: true,
                child: Text(
                  readout!,
                  key: readoutKey,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: cInk,
                  ),
                ),
              ),
            ],
            if (note != null)
              Text(note!, style: const TextStyle(fontSize: 13, color: cSoft)),
          ],
        ),
      ),
    );
  }
}

/// 单选小按钮组。
Widget figChips({
  required String keyPrefix,
  required List<String> labels,
  required int selected,
  required ValueChanged<int> onSelected,
  // 紧凑：不画对勾、去掉多余内边距，竖向更矮，宽屏右栏里六个按钮能排成一行（选中仍用底色区分）。
  bool compact = false,
}) => Padding(
  padding: EdgeInsets.only(top: compact ? 4 : 6),
  child: Wrap(
    spacing: compact ? 4 : 6,
    children: [
      for (var i = 0; i < labels.length; i++)
        ChoiceChip(
          key: Key('$keyPrefix-$i'),
          label: Text(labels[i]),
          selected: selected == i,
          showCheckmark: !compact,
          visualDensity: compact ? VisualDensity.compact : null,
          materialTapTargetSize: compact
              ? MaterialTapTargetSize.shrinkWrap
              : null,
          labelPadding: compact
              ? const EdgeInsets.symmetric(horizontal: 2)
              : null,
          onSelected: (_) => onSelected(i),
        ),
    ],
  ),
);
