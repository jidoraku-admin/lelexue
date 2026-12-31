// u02.l3 第 3、4 屏：加热高锰酸钾制取氧气并用排水法收集的装置。
// 依据（课本 P50，书页 43，实验 2-5；通行规范画法，装置细节待对课本图，见 chemistry-learn-figures-verify.md）：
//   试管口略向下倾斜（防止冷凝水倒流使试管炸裂）；铁夹夹在离管口约三分之一处；
//   试管口放一团棉花（防止高锰酸钾粉末进入导管）；导管刚露出橡胶塞；用酒精灯外焰加热；
//   排水法收集，导管口气泡连续均匀冒出时再收集；收工先把导管移出水面，再熄灭酒精灯。
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../atom_draw.dart';
import '../figure_kit.dart';

enum Kmno4Stage { setup, heating, collecting, finish }

String kmno4Caption(Kmno4Stage s) => switch (s) {
  Kmno4Stage.setup => '装置：试管口略向下，铁夹夹在离管口约三分之一处，管口放一团棉花',
  Kmno4Stage.heating => '用酒精灯外焰加热，导管口刚冒的气泡是空气，先不收集',
  Kmno4Stage.collecting => '气泡连续均匀冒出时，把集气瓶口对准导管口收集氧气',
  Kmno4Stage.finish => '收工：先把导管移出水面，再熄灭酒精灯',
};

class Kmno4Figure extends StatefulWidget {
  const Kmno4Figure({super.key});

  @override
  State<Kmno4Figure> createState() => _Kmno4FigureState();
}

class _Kmno4FigureState extends State<Kmno4Figure> {
  Kmno4Stage stage = Kmno4Stage.setup;

  @override
  Widget build(BuildContext context) {
    return Column(
      key: const Key('fig-kmno4'),
      mainAxisSize: MainAxisSize.min,
      children: [
        FigurePanel(
          ratio: 1.9,
          caption: '示意图：${kmno4Caption(stage)}',
          child: CustomPaint(
            painter: Kmno4Painter(stage),
            child: const SizedBox.expand(),
          ),
        ),
        const SizedBox(height: 4),
        Wrap(
          spacing: 8,
          alignment: WrapAlignment.center,
          children: [
            for (final (s, t) in [
              (Kmno4Stage.setup, '装好'),
              (Kmno4Stage.heating, '加热'),
              (Kmno4Stage.collecting, '收集'),
              (Kmno4Stage.finish, '收工'),
            ])
              ChoiceChip(
                label: Text(t),
                selected: stage == s,
                onSelected: (_) => setState(() => stage = s),
              ),
          ],
        ),
      ],
    );
  }
}

class Kmno4Painter extends CustomPainter {
  Kmno4Painter(this.stage);
  final Kmno4Stage stage;

  // 全部坐标按「高度 = 1」的单位画，宽度 1.9。
  static const _mouth = Offset(0.66, 0.60);
  static const _bottom = Offset(1.12, 0.52);
  static const _tubeW = 0.11;

  @override
  void paint(Canvas canvas, Size size) {
    final s = math.min(size.height, size.width / 1.9);
    final ox = (size.width - 1.9 * s) / 2;
    final oy = (size.height - s) / 2;
    canvas.translate(ox, oy);
    canvas.scale(s);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.012
      ..strokeJoin = StrokeJoin.round
      ..color = const Color(0xFF55707F);
    final heating =
        stage == Kmno4Stage.heating || stage == Kmno4Stage.collecting;
    final inWater = stage != Kmno4Stage.finish;

    _stand(canvas);
    _lamp(canvas, heating);
    _trough(canvas, stroke);
    _conduit(canvas, inWater);
    _tube(canvas, stroke);
    _clamp(canvas);
    _bottle(canvas, stroke);
    if (stage == Kmno4Stage.heating || stage == Kmno4Stage.collecting) {
      _bubbles(canvas);
    }
    _labels(canvas);
  }

  double get _angle =>
      math.atan2(_bottom.dy - _mouth.dy, _bottom.dx - _mouth.dx);

  void _stand(Canvas canvas) {
    canvas.drawRect(
      const Rect.fromLTWH(0.0, 0.965, 1.9, 0.012),
      Paint()..color = const Color(0xFF9AA8B0),
    );
    final p = Paint()..color = const Color(0xFF6B6B6B);
    canvas.drawRect(const Rect.fromLTWH(1.3, 0.95, 0.5, 0.03), p);
    canvas.drawRect(const Rect.fromLTWH(1.52, 0.18, 0.025, 0.78), p);
  }

  void _clamp(Canvas canvas) {
    // 铁夹夹在离管口约三分之一处
    final c = Offset.lerp(_mouth, _bottom, 1 / 3)!;
    final p = Paint()
      ..color = const Color(0xFF8A8A8A)
      ..strokeWidth = 0.02
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(1.525, 0.40), Offset(c.dx, c.dy - 0.09), p);
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(_angle);
    canvas.drawRect(
      Rect.fromCenter(center: Offset.zero, width: 0.05, height: _tubeW + 0.03),
      Paint()..color = const Color(0xFF8A8A8A),
    );
    canvas.restore();
  }

  void _tube(Canvas canvas, Paint stroke) {
    final len = (_bottom - _mouth).distance;
    canvas.save();
    canvas.translate(_mouth.dx, _mouth.dy);
    canvas.rotate(_angle);
    final body = RRect.fromRectAndCorners(
      Rect.fromLTWH(0, -_tubeW / 2, len, _tubeW),
      topRight: const Radius.circular(_tubeW / 2),
      bottomRight: const Radius.circular(_tubeW / 2),
    );
    canvas.drawRRect(
      body,
      Paint()..color = const Color(0xFFE8F4FA).withValues(alpha: .85),
    );
    // 高锰酸钾（紫黑色粉末）平铺在管底下壁
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        Rect.fromLTWH(len - 0.14, 0.004, 0.13, _tubeW / 2 - 0.014),
        bottomRight: const Radius.circular(_tubeW / 2 - 0.01),
      ),
      Paint()..color = const Color(0xFF4A1F5C),
    );
    // 棉花：靠近管口的一团，蓬松的白色，不带圆圈描边
    final plug = RRect.fromRectAndRadius(
      Rect.fromLTRB(0.045, -_tubeW / 2 + 0.008, 0.15, _tubeW / 2 - 0.008),
      const Radius.circular(0.02),
    );
    canvas.drawRRect(plug, Paint()..color = const Color(0xFFF7F7F7));
    canvas.drawRRect(
      plug,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.004
        ..color = const Color(0xFFB4BEC5),
    );
    // 几道短弯线表示蓬松的纤维
    final fiber = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.003
      ..color = const Color(0xFFB4BEC5);
    for (final dy in [-0.022, 0.0, 0.022]) {
      canvas.drawArc(
        Rect.fromLTWH(0.065, dy - 0.01, 0.06, 0.02),
        0.2,
        2.6,
        false,
        fiber,
      );
    }
    canvas.drawRect(
      const Rect.fromLTWH(0.04, -0.03, 0.09, 0.06),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.0
        ..color = const Color(0x00000000),
    );
    // 导管穿过橡胶塞，管内只伸出一点点
    canvas.drawLine(
      const Offset(-0.05, 0),
      const Offset(0.035, 0),
      Paint()
        ..strokeWidth = 0.018
        ..color = const Color(0xFFB0C4CE),
    );
    canvas.drawRRect(body, stroke);
    // 橡胶塞
    canvas.drawRect(
      Rect.fromLTWH(-0.04, -_tubeW / 2 - 0.006, 0.07, _tubeW + 0.012),
      Paint()..color = const Color(0xFFB8793C),
    );
    canvas.restore();
  }

  void _conduit(Canvas canvas, bool inWater) {
    // 导管刚露出橡胶塞，向左伸出，再向下进入水槽，末端在集气瓶口下方向上弯
    final start = Offset(_mouth.dx - 0.04, _mouth.dy);
    final path = Path()
      ..moveTo(start.dx, start.dy)
      ..lineTo(0.5, start.dy)
      ..lineTo(0.5, inWater ? 0.88 : 0.64);
    if (inWater) {
      path
        ..lineTo(0.3, 0.88)
        ..lineTo(0.3, 0.8);
    }
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.03
        ..strokeJoin = StrokeJoin.round
        ..color = const Color(0xFFB0C4CE),
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.018
        ..strokeJoin = StrokeJoin.round
        ..color = const Color(0xFFF4FAFD),
    );
  }

  void _trough(Canvas canvas, Paint stroke) {
    const waterY = 0.7;
    const box = Rect.fromLTRB(0.08, 0.6, 0.58, 0.95);
    canvas.drawRect(
      const Rect.fromLTRB(0.08, waterY, 0.58, 0.95),
      Paint()..color = const Color(0xFF6FB6E8).withValues(alpha: .5),
    );
    canvas.drawPath(
      Path()
        ..moveTo(box.left, box.top)
        ..lineTo(box.left, box.bottom)
        ..lineTo(box.right, box.bottom)
        ..lineTo(box.right, box.top),
      stroke,
    );
  }

  void _bottle(Canvas canvas, Paint stroke) {
    // 加热初期气泡是空气：集气瓶先放在导管口旁边，不收集
    final dx = stage == Kmno4Stage.heating ? -0.14 : 0.0;
    final l = 0.22 + dx;
    final r = 0.38 + dx;
    final bottle = RRect.fromRectAndCorners(
      Rect.fromLTRB(l, 0.46, r, 0.84),
      topLeft: const Radius.circular(0.04),
      topRight: const Radius.circular(0.04),
    );
    final gasBottom = switch (stage) {
      Kmno4Stage.setup || Kmno4Stage.heating => 0.46,
      Kmno4Stage.collecting => 0.6,
      Kmno4Stage.finish => 0.7,
    };
    canvas.drawRRect(
      bottle,
      Paint()..color = const Color(0xFF6FB6E8).withValues(alpha: .45),
    );
    if (gasBottom > 0.46) {
      canvas.drawRect(
        Rect.fromLTRB(l + 0.005, 0.465, r - 0.005, gasBottom),
        Paint()..color = const Color(0xFFEAF6FC),
      );
    }
    canvas.drawPath(
      Path()
        ..moveTo(l, 0.84)
        ..lineTo(l, 0.5)
        ..quadraticBezierTo(l, 0.46, l + 0.04, 0.46)
        ..lineTo(r - 0.04, 0.46)
        ..quadraticBezierTo(r, 0.46, r, 0.5)
        ..lineTo(r, 0.84),
      stroke,
    );
    if (stage == Kmno4Stage.collecting || stage == Kmno4Stage.finish) {
      drawLabel(
        canvas,
        '氧气',
        Offset((l + r) / 2, 0.52),
        0.05,
        color: const Color(0xFF3C5B6B),
      );
    }
  }

  void _bubbles(Canvas canvas) {
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.007
      ..color = Colors.white;
    final ys = stage == Kmno4Stage.heating
        ? [0.77, 0.74, 0.71]
        : [0.77, 0.72, 0.67];
    for (var i = 0; i < ys.length; i++) {
      canvas.drawCircle(
        Offset(0.3 + (i.isOdd ? 0.008 : 0), ys[i]),
        0.012 + 0.002 * i,
        p,
      );
    }
  }

  void _lamp(Canvas canvas, bool heating) {
    const c = Offset(1.08, 0.84);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: c + const Offset(0, 0.06),
          width: 0.2,
          height: 0.12,
        ),
        const Radius.circular(0.03),
      ),
      Paint()..color = const Color(0xFF8FB7D1),
    );
    canvas.drawRect(
      Rect.fromCenter(
        center: c - const Offset(0, 0.015),
        width: 0.04,
        height: 0.05,
      ),
      Paint()..color = const Color(0xFF8A8A8A),
    );
    if (!heating) return;
    // 火焰：外焰最高处对着试管受热部位
    final flame = Path()
      ..moveTo(c.dx, c.dy - 0.27)
      ..quadraticBezierTo(c.dx + 0.07, c.dy - 0.12, c.dx + 0.03, c.dy - 0.04)
      ..lineTo(c.dx - 0.03, c.dy - 0.04)
      ..quadraticBezierTo(c.dx - 0.07, c.dy - 0.12, c.dx, c.dy - 0.27);
    canvas.drawPath(
      flame,
      Paint()..color = const Color(0xFFFFB02E).withValues(alpha: .85),
    );
    canvas.drawPath(
      Path()
        ..moveTo(c.dx, c.dy - 0.12)
        ..quadraticBezierTo(c.dx + 0.025, c.dy - 0.07, c.dx, c.dy - 0.04)
        ..quadraticBezierTo(c.dx - 0.025, c.dy - 0.07, c.dx, c.dy - 0.12),
      Paint()..color = const Color(0xFFE5502B).withValues(alpha: .8),
    );
  }

  void _labels(Canvas canvas) {
    const color = Color(0xFF3C5B6B);
    void tag(String t, Offset at, Offset to) {
      canvas.drawLine(
        at,
        to,
        Paint()
          ..strokeWidth = 0.005
          ..color = color.withValues(alpha: .6),
      );
    }

    // 文字在 scale 之后用单位坐标画，字号按单位换算。
    void text(String t, Offset c) =>
        drawLabel(canvas, t, c, 0.052, color: color);

    final setup = stage == Kmno4Stage.setup;
    if (setup) {
      text('导管刚露出塞子', const Offset(0.33, 0.36));
      tag('', const Offset(0.45, 0.40), const Offset(0.56, 0.595));
      text('棉花', const Offset(0.70, 0.36));
      tag('', const Offset(0.71, 0.40), const Offset(0.74, 0.585));
      text('试管口略向下', const Offset(0.80, 0.72));
      tag('', const Offset(0.76, 0.69), const Offset(0.70, 0.64));
      text('高锰酸钾', const Offset(1.30, 0.62));
      tag('', const Offset(1.24, 0.60), const Offset(1.12, 0.55));
      text('酒精灯', const Offset(1.34, 0.76));
      tag('', const Offset(1.27, 0.76), const Offset(1.18, 0.86));
    }
    if (setup || stage == Kmno4Stage.heating) {
      text('铁夹', const Offset(1.0, 0.27));
      tag('', const Offset(0.97, 0.31), const Offset(0.85, 0.54));
    }
    if (stage == Kmno4Stage.heating) {
      text('外焰加热', const Offset(1.34, 0.70));
      tag('', const Offset(1.24, 0.70), const Offset(1.13, 0.70));
      text('先冒的是空气，瓶先不对口', const Offset(0.52, 0.40));
    }
    text('水槽', const Offset(0.14, 0.94));
    if (stage == Kmno4Stage.finish) {
      text('①先把导管移出水面', const Offset(0.86, 0.80));
      tag('', const Offset(0.68, 0.78), const Offset(0.52, 0.67));
      text('②再熄灭酒精灯', const Offset(1.40, 0.76));
      tag('', const Offset(1.34, 0.79), const Offset(1.18, 0.88));
    }
  }

  @override
  bool shouldRepaint(Kmno4Painter old) => old.stage != stage;
}
