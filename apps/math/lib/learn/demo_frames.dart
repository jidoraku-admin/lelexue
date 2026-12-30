// 学页「动一动」通用分帧演示模板（MA-140）：每点一次换到下一帧，画面和说明一起变，
// 演示内容只在 demo_frames_data.dart 里换数据，不逐课写代码。
import '../layout/math_layout.dart';

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart' show LxColors, LxTheme;

/// 画布逻辑尺寸（所有图形坐标都在这个范围里，按宽度等比缩放）。
const double demoCanvasW = 300;
const double demoCanvasH = 170;

enum DemoShapeKind { rect, circle, line, text, box }

class DemoShape {
  const DemoShape._(
    this.kind, {
    this.x = 0,
    this.y = 0,
    this.w = 0,
    this.h = 0,
    this.x2 = 0,
    this.y2 = 0,
    this.label,
    this.color,
    this.size = 16,
    this.dotStart = false,
    this.dotEnd = false,
    this.arrowStart = false,
    this.arrowEnd = false,
  });

  /// 实心矩形，可带居中文字。
  const DemoShape.rect(
    double x,
    double y,
    double w,
    double h, {
    String? label,
    Color? color,
    double size = 14,
  }) : this._(
         DemoShapeKind.rect,
         x: x,
         y: y,
         w: w,
         h: h,
         label: label,
         color: color,
         size: size,
       );

  /// 圆（x、y 为圆心，r 为半径），可带居中文字。
  const DemoShape.circle(
    double x,
    double y,
    double r, {
    String? label,
    Color? color,
    double size = 14,
  }) : this._(
         DemoShapeKind.circle,
         x: x,
         y: y,
         w: r,
         label: label,
         color: color,
         size: size,
       );

  /// 线：端点画实心点（dot）或箭头（arrow），线段两端点、射线一端点一箭头、直线两端箭头。
  const DemoShape.line(
    double x,
    double y,
    double x2,
    double y2, {
    Color? color,
    bool dotStart = false,
    bool dotEnd = false,
    bool arrowStart = false,
    bool arrowEnd = false,
    String? label,
  }) : this._(
         DemoShapeKind.line,
         x: x,
         y: y,
         x2: x2,
         y2: y2,
         color: color,
         dotStart: dotStart,
         dotEnd: dotEnd,
         arrowStart: arrowStart,
         arrowEnd: arrowEnd,
         label: label,
       );

  /// 文字，x、y 为文字左上角。
  const DemoShape.text(
    double x,
    double y,
    String text, {
    Color? color,
    double size = 20,
  }) : this._(
         DemoShapeKind.text,
         x: x,
         y: y,
         label: text,
         color: color,
         size: size,
       );

  /// 只有描边的框，用来圈出「先算的部分」或「当前这一步」。
  const DemoShape.box(
    double x,
    double y,
    double w,
    double h, {
    Color? color,
    String? label,
  }) : this._(
         DemoShapeKind.box,
         x: x,
         y: y,
         w: w,
         h: h,
         color: color,
         label: label,
       );

  final DemoShapeKind kind;
  final double x, y, w, h, x2, y2;
  final String? label;
  final Color? color;
  final double size;
  final bool dotStart, dotEnd, arrowStart, arrowEnd;
}

class DemoFrame {
  const DemoFrame(this.caption, this.shapes);
  final String caption;
  final List<DemoShape> shapes;
}

/// 当前显示第几帧：步数从 0 起，超过帧数后回到第一帧。
int demoFrameIndex(int total, int step) =>
    total <= 0 ? 0 : (step < 0 ? 0 : step % total);

class DemoFramesDemo extends StatelessWidget {
  const DemoFramesDemo({super.key, required this.frames, required this.step});

  final List<DemoFrame> frames;
  final int step;

  static Widget _caption(bool moved, Widget w) =>
      moved ? MathEnsureVisible(child: w) : w;

  @override
  Widget build(BuildContext context) {
    final i = demoFrameIndex(frames.length, step);
    final f = frames[i];
    // MA-300：宽屏上演示画布限宽 560（原来铺满 1040 宽、490 高，把文字和「动一动」顶出第一屏）。
    return Align(
      alignment: Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: _frames(i, f),
      ),
    );
  }

  Widget _frames(int i, DemoFrame f) {
    return Column(
      key: const Key('frames-demo'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AspectRatio(
          aspectRatio: demoCanvasW / demoCanvasH,
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: LxColors.text, width: 2),
            ),
            child: CustomPaint(
              key: Key('frames-demo-canvas-$i'),
              painter: DemoFramesPainter(f.shapes),
            ),
          ),
        ),
        const SizedBox(height: 8),
        // MA-200：每点一次「动一动」，新一步的文字滚进可见区，不被底栏盖住。
        // 还没点过（step==0）不滚，否则一进屏幕就把上面的文字顶出屏幕。
        _caption(
          step > 0,
          Text(
            '第 ${i + 1}/${frames.length} 步：${f.caption}',
            key: const Key('frames-demo-caption'),
            style: const TextStyle(fontSize: 16),
          ),
        ),
      ],
    );
  }
}

class DemoFramesPainter extends CustomPainter {
  DemoFramesPainter(this.shapes);
  final List<DemoShape> shapes;

  static const _fills = [
    Color(0xFFFFE3A8),
    Color(0xFFCFE3FF),
    Color(0xFFD5F0DC),
  ];

  void _text(
    Canvas c,
    String t,
    Offset center,
    double size,
    Color color, {
    bool topLeft = false,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: t,
        style: TextStyle(
          fontFamily: LxTheme.fontFamily,
          fontSize: size,
          color: color,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(
      c,
      topLeft ? center : center - Offset(tp.width / 2, tp.height / 2),
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.width / demoCanvasW;
    canvas.save();
    canvas.scale(k, k);
    for (final s in shapes) {
      final col = s.color ?? LxColors.text;
      final stroke = Paint()
        ..color = col
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2;
      switch (s.kind) {
        case DemoShapeKind.rect:
          final r = Rect.fromLTWH(s.x, s.y, s.w, s.h);
          canvas.drawRect(r, Paint()..color = s.color ?? _fills[0]);
          canvas.drawRect(
            r,
            Paint()
              ..color = LxColors.text
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2,
          );
          if (s.label != null) {
            _text(canvas, s.label!, r.center, s.size, LxColors.text);
          }
        case DemoShapeKind.circle:
          canvas.drawCircle(
            Offset(s.x, s.y),
            s.w,
            Paint()..color = s.color ?? _fills[1],
          );
          canvas.drawCircle(
            Offset(s.x, s.y),
            s.w,
            Paint()
              ..color = LxColors.text
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2,
          );
          if (s.label != null) {
            _text(canvas, s.label!, Offset(s.x, s.y), s.size, LxColors.text);
          }
        case DemoShapeKind.line:
          final a = Offset(s.x, s.y), b = Offset(s.x2, s.y2);
          canvas.drawLine(a, b, stroke..strokeWidth = 3);
          void head(Offset tip, Offset from) {
            final d = (tip - from) / (tip - from).distance;
            final n = Offset(-d.dy, d.dx);
            final p = Path()
              ..moveTo(tip.dx, tip.dy)
              ..lineTo(
                tip.dx - d.dx * 10 + n.dx * 5,
                tip.dy - d.dy * 10 + n.dy * 5,
              )
              ..lineTo(
                tip.dx - d.dx * 10 - n.dx * 5,
                tip.dy - d.dy * 10 - n.dy * 5,
              )
              ..close();
            canvas.drawPath(p, Paint()..color = col);
          }
          final dot = Paint()..color = col;
          if (s.dotStart) canvas.drawCircle(a, 5, dot);
          if (s.dotEnd) canvas.drawCircle(b, 5, dot);
          if (s.arrowStart) head(a, b);
          if (s.arrowEnd) head(b, a);
          if (s.label != null) {
            _text(
              canvas,
              s.label!,
              (a + b) / 2 + const Offset(0, -14),
              14,
              col,
            );
          }
        case DemoShapeKind.text:
          _text(
            canvas,
            s.label ?? '',
            Offset(s.x, s.y),
            s.size,
            col,
            topLeft: true,
          );
        case DemoShapeKind.box:
          canvas.drawRect(
            Rect.fromLTWH(s.x, s.y, s.w, s.h),
            stroke
              ..color = s.color ?? LxColors.brandStart
              ..strokeWidth = 3,
          );
          if (s.label != null) {
            _text(
              canvas,
              s.label!,
              Offset(s.x + s.w / 2, s.y + s.h + 12),
              13,
              s.color ?? LxColors.brandStart,
            );
          }
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(DemoFramesPainter old) => old.shapes != shapes;
}
