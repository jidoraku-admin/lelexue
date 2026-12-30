// 第 2、4、5 章「学」页配图的公共件：统一画布（320×180 逻辑单位）、配色、文字、箭头、虚线。
// 各图只在这块画布里写坐标，缩放由 [FigureCanvas] 负责；高亮部位由 focus 决定。
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/lx_ui.dart' show LxTheme;

/// 逻辑画布尺寸（宽 × 高）。
const double kFigW = 320;
const double kFigH = 180;

/// 配色：同一套用在所有图里，对应关系固定。
class FigColors {
  const FigColors._();
  static const ink = Color(0xFF263238); // 线条、文字
  static const soft = Color(0xFF90A4AE); // 次要线、网格
  static const ray = Color(0xFFF9A825); // 光线（黄）
  static const rayEdge = Color(0xFFE65100);
  static const normal = Color(0xFF546E7A); // 法线、主光轴
  static const mirror = Color(0xFF455A64);
  static const glass = Color(0x553FA9F5); // 透镜、棱镜、水
  static const glassEdge = Color(0xFF1E88E5);
  static const water = Color(0x663FA9F5);
  static const sound = Color(0xFF1E88E5); // 声波
  static const soundSoft = Color(0x551E88E5);
  static const hi = Color(0xFF00897B); // 高亮、结论（约定 0043：不用红色表示错误）
  static const good = Color(0xFF2E7D32);
  static const obj = Color(0xFF8D6E63); // 物体
  static const image = Color(0xFF6A1B9A); // 像
  static const bg = Color(0xFFF7FAFC);
  static const wall = Color(0xFFBCAAA4);
}

/// 把逻辑画布缩放到实际尺寸再画。图按宽度铺满，高度按 16:9 取，最高 [maxHeight]。
class FigureCanvas extends StatelessWidget {
  const FigureCanvas({
    super.key,
    required this.painter,
    this.maxHeight = 220,
    this.semanticLabel,
  });

  final FigurePainter painter;
  final double maxHeight;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final w = c.maxWidth.isFinite ? c.maxWidth : kFigW;
        final h = math.min(w * kFigH / kFigW, maxHeight);
        return Semantics(
          label: semanticLabel,
          image: true,
          child: Center(
            child: SizedBox(
              width: h * kFigW / kFigH,
              height: h,
              child: CustomPaint(painter: painter),
            ),
          ),
        );
      },
    );
  }
}

/// 在 320×180 逻辑画布上画图的基类。子类实现 [draw]。
abstract class FigurePainter extends CustomPainter {
  const FigurePainter({this.focus = '', this.value, this.value2});

  /// 高亮哪个部位（各图自己约定，空串=不特别高亮）。
  final String focus;

  /// 可拖版的数值（入射角、物距、频率等，各图自己约定）；静态版为 null。
  final double? value;
  final double? value2;

  void draw(Canvas canvas);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / kFigW, size.height / kFigH);
    canvas.clipRect(const Rect.fromLTWH(0, 0, kFigW, kFigH));
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, kFigW, kFigH),
      Paint()..color = FigColors.bg,
    );
    draw(canvas);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant FigurePainter old) =>
      old.runtimeType != runtimeType ||
      old.focus != focus ||
      old.value != value ||
      old.value2 != value2;
}

Paint stroke(Color c, [double w = 1.5]) => Paint()
  ..color = c
  ..style = PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

Paint fill(Color c) => Paint()
  ..color = c
  ..style = PaintingStyle.fill;

/// 画文字。[anchor]：左上=(0,0)，居中=(0.5,0.5)，右下=(1,1)。
void drawText(
  Canvas canvas,
  String text,
  Offset at, {
  double size = 12,
  Color color = FigColors.ink,
  bool bold = false,
  Offset anchor = const Offset(0.5, 0.5),
  Color? background,
}) {
  final tp = TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(
        fontFamily: LxTheme.fontFamily,
        fontSize: size < 12 ? 12 : size, // 约定：字号不小于 12
        color: color,
        fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
        height: 1.1,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  final o = Offset(at.dx - tp.width * anchor.dx, at.dy - tp.height * anchor.dy);
  if (background != null) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(o.dx - 2, o.dy - 1, tp.width + 4, tp.height + 2),
        const Radius.circular(3),
      ),
      fill(background),
    );
  }
  tp.paint(canvas, o);
}

/// 画一条线，终点带箭头（[head] 为箭头长度）。
void drawArrow(
  Canvas canvas,
  Offset a,
  Offset b, {
  Color color = FigColors.ink,
  double width = 1.5,
  double head = 6,
  bool dashed = false,
}) {
  if (dashed) {
    drawDashed(canvas, a, b, color: color, width: width);
  } else {
    canvas.drawLine(a, b, stroke(color, width));
  }
  final ang = math.atan2(b.dy - a.dy, b.dx - a.dx);
  final p = Path()
    ..moveTo(b.dx, b.dy)
    ..lineTo(
      b.dx - head * math.cos(ang - 0.45),
      b.dy - head * math.sin(ang - 0.45),
    )
    ..lineTo(
      b.dx - head * math.cos(ang + 0.45),
      b.dy - head * math.sin(ang + 0.45),
    )
    ..close();
  canvas.drawPath(p, fill(color));
}

/// 在线段中点附近画一个小箭头，表示光线传播方向。
void drawMidArrow(
  Canvas canvas,
  Offset a,
  Offset b, {
  Color color = FigColors.rayEdge,
  double t = 0.55,
  double head = 5,
}) {
  final m = Offset.lerp(a, b, t)!;
  final ang = math.atan2(b.dy - a.dy, b.dx - a.dx);
  final p = Path()
    ..moveTo(m.dx + head * math.cos(ang), m.dy + head * math.sin(ang))
    ..lineTo(
      m.dx - head * math.cos(ang - 0.6),
      m.dy - head * math.sin(ang - 0.6),
    )
    ..lineTo(
      m.dx - head * math.cos(ang + 0.6),
      m.dy - head * math.sin(ang + 0.6),
    )
    ..close();
  canvas.drawPath(p, fill(color));
}

void drawDashed(
  Canvas canvas,
  Offset a,
  Offset b, {
  Color color = FigColors.soft,
  double width = 1,
  double dash = 4,
  double gap = 3,
}) {
  final d = b - a;
  final len = d.distance;
  if (len == 0) return;
  final u = d / len;
  var t = 0.0;
  final p = stroke(color, width);
  while (t < len) {
    final e = math.min(t + dash, len);
    canvas.drawLine(a + u * t, a + u * e, p);
    t += dash + gap;
  }
}

/// 以 [c] 为圆心、半径 [r]，从 [a0] 画到 [a1]（弧度，屏幕坐标，顺时针为正）。
void drawArc(
  Canvas canvas,
  Offset c,
  double r,
  double a0,
  double a1, {
  Color color = FigColors.hi,
  double width = 1.5,
}) {
  canvas.drawArc(
    Rect.fromCircle(center: c, radius: r),
    a0,
    a1 - a0,
    false,
    stroke(color, width),
  );
}

/// 度 → 弧度。
double rad(double deg) => deg * math.pi / 180;

/// 角度 [deg]（0=向右，逆时针为正，数学方向）→ 单位向量（屏幕坐标，y 向下）。
Offset dir(double deg) => Offset(math.cos(rad(deg)), -math.sin(rad(deg)));
