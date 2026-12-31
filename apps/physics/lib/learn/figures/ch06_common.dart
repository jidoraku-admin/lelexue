// 第 6 章配图共用的小工具：等比画布（设计宽 328，对应 360 宽手机去掉两侧 16 边距）、
// 文字/箭头/虚线、读数文字。整张图只有一个 Semantics（「图：…」），读数走 liveRegion。
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/lx_ui.dart' show LxTheme;

const double kCh06DesignWidth = 328;

const Color kCh06Ink = Color(0xFF263238);
const Color kCh06Line = Color(0xFF455A64);
const Color kCh06Glass = Color(0xFF78909C);
const Color kCh06Water = Color(0xFF90CAF9);
const Color kCh06Accent = Color(0xFFB94E08);
const Color kCh06Metal = Color(0xFFB0BEC5);
const Color kCh06Brass = Color(0xFFE0B84C);
const Color kCh06Stone = Color(0xFF8D8378);
const Color kCh06Iron = Color(0xFF6B7780);
const Color kCh06Wood = Color(0xFFD7A86E);

/// 按设计宽 328 画，随可用宽度等比缩放（最多 1.3 倍，居中），窄屏不溢出。
class Ch06Canvas extends StatelessWidget {
  const Ch06Canvas({
    super.key,
    required this.label,
    required this.height,
    required this.draw,
    this.crop = 0,
  });

  /// 读屏说明，不带「图：」前缀。
  final String label;
  final double height;

  /// 设计坐标里顶部空白不显示的高度（[height] 是裁掉后的高度）。
  final double crop;
  final void Function(Canvas canvas) draw;

  @override
  Widget build(BuildContext context) => Semantics(
    image: true,
    label: '图：$label',
    child: LayoutBuilder(
      builder: (context, c) {
        final k = (c.maxWidth / kCh06DesignWidth).clamp(0.5, 1.3);
        return Center(
          child: CustomPaint(
            size: Size(kCh06DesignWidth * k, height * k),
            painter: _DrawPainter(draw, k, crop),
          ),
        );
      },
    ),
  );
}

class _DrawPainter extends CustomPainter {
  _DrawPainter(this.draw, this.k, this.crop);
  final void Function(Canvas) draw;
  final double k;
  final double crop;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(k);
    canvas.translate(0, -crop);
    draw(canvas);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_DrawPainter old) => true;
}

/// 读数文字：变化时由读屏播报。
class Ch06Readout extends StatelessWidget {
  const Ch06Readout(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 4),
    child: Semantics(
      liveRegion: true,
      child: Text(text, style: const TextStyle(fontSize: 15, height: 1.4)),
    ),
  );
}

/// 一排单选小按钮。
class Ch06Chips extends StatelessWidget {
  const Ch06Chips({
    super.key,
    required this.id,
    required this.labels,
    required this.selected,
    required this.onSelected,
  });
  final String id;
  final List<String> labels;
  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 6,
    children: [
      for (var i = 0; i < labels.length; i++)
        ChoiceChip(
          key: Key('$id-$i'),
          label: Text(labels[i]),
          selected: selected == i,
          onSelected: (_) => onSelected(i),
        ),
    ],
  );
}

Paint fillOf(Color c) => Paint()..color = c;

Paint strokeOf(Color c, [double w = 1.5]) => Paint()
  ..color = c
  ..strokeWidth = w
  ..style = PaintingStyle.stroke
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

/// 以 [at] 为中心写字；align 为 -1 时 [at] 是左端，为 1 时是右端。
void drawLabel(
  Canvas canvas,
  String text,
  Offset at, {
  double size = 12,
  Color color = kCh06Ink,
  bool bold = false,
  int align = 0,
}) {
  final tp = TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(
        fontFamily: LxTheme.fontFamily,
        fontSize: size,
        height: 1.2,
        color: color,
        fontWeight: bold ? FontWeight.bold : FontWeight.normal,
      ),
    ),
    textDirection: TextDirection.ltr,
    textAlign: TextAlign.center,
  )..layout();
  final dx = align == 0
      ? -tp.width / 2
      : align < 0
      ? 0.0
      : -tp.width;
  tp.paint(canvas, at + Offset(dx, -tp.height / 2));
}

void drawDashed(Canvas canvas, Offset a, Offset b, Paint p) {
  final d = b - a;
  final n = (d.distance / 6).floor();
  for (var i = 0; i < n; i += 2) {
    canvas.drawLine(a + d * (i / n), a + d * (math.min(i + 1, n) / n), p);
  }
}

void drawArrow(Canvas canvas, Offset a, Offset b, Color color) {
  final p = strokeOf(color, 2);
  canvas.drawLine(a, b, p);
  final ang = (b - a).direction;
  for (final s in const [2.6, -2.6]) {
    canvas.drawLine(b, b + Offset.fromDirection(ang + s, 7), p);
  }
}

/// 带一点厚度的方块，[front] 是正面。
void drawBlock(Canvas canvas, Rect front, Color color) {
  final d = math.min(6.0, front.width * 0.15);
  final top = Path()
    ..moveTo(front.left, front.top)
    ..lineTo(front.left + d, front.top - d)
    ..lineTo(front.right + d, front.top - d)
    ..lineTo(front.right, front.top)
    ..close();
  final side = Path()
    ..moveTo(front.right, front.top)
    ..lineTo(front.right + d, front.top - d)
    ..lineTo(front.right + d, front.bottom - d)
    ..lineTo(front.right, front.bottom)
    ..close();
  canvas.drawRect(front, fillOf(color));
  canvas.drawPath(top, fillOf(Color.lerp(color, Colors.white, 0.35)!));
  canvas.drawPath(side, fillOf(Color.lerp(color, Colors.black, 0.2)!));
  final line = strokeOf(kCh06Ink, 1);
  canvas.drawRect(front, line);
  canvas.drawPath(top, line);
  canvas.drawPath(side, line);
}

/// 不规则小石块，占满 [r]。
void drawStone(Canvas canvas, Rect r) {
  const pts = [
    (0.30, 0.02),
    (0.72, 0.0),
    (0.98, 0.28),
    (1.0, 0.68),
    (0.74, 1.0),
    (0.24, 0.97),
    (0.0, 0.66),
    (0.04, 0.26),
  ];
  final path = Path();
  for (var i = 0; i < pts.length; i++) {
    final x = r.left + pts[i].$1 * r.width;
    final y = r.top + pts[i].$2 * r.height;
    i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
  }
  path.close();
  canvas.drawPath(path, fillOf(kCh06Stone));
  canvas.drawPath(path, strokeOf(kCh06Ink, 1.2));
}
