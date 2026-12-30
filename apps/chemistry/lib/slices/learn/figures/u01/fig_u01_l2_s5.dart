// u01.l2 第 5 屏：量筒读数（课本 P23–P24，书页 16–17）：量筒放平，视线与液体凹液面的
// 最低处保持水平；仰视读数偏小，俯视读数偏大。拖动「眼睛位置」看三种读法。
import 'package:material_ui/material_ui.dart';

import '../atom_draw.dart';
import '../figure_kit.dart';

/// 眼睛位置 [eye]（−1 仰视、0 平视、+1 俯视，对应眼睛在凹液面下方/同高/上方）。
/// 返回 (读法名称, 读数偏差)：偏差 <0 偏小，>0 偏大。
({String name, int bias}) readingOf(double eye) {
  if (eye <= -0.34) return (name: '仰视', bias: -1);
  if (eye >= 0.34) return (name: '俯视', bias: 1);
  return (name: '平视', bias: 0);
}

class CylinderReadingFigure extends StatefulWidget {
  const CylinderReadingFigure({super.key});

  @override
  State<CylinderReadingFigure> createState() => CylinderReadingFigureState();
}

class CylinderReadingFigureState extends State<CylinderReadingFigure> {
  double eye = 0;

  @override
  Widget build(BuildContext context) {
    final r = readingOf(eye);
    final tail = r.bias == 0 ? '读数正确' : (r.bias < 0 ? '读数偏小' : '读数偏大');
    return Column(
      key: const Key('fig-cylinder-reading'),
      mainAxisSize: MainAxisSize.min,
      children: [
        FigurePanel(
          ratio: 1.9,
          caption: '${r.name}：$tail（视线与凹液面最低处保持水平才准确）',
          child: CustomPaint(
            painter: _CylinderPainter(eye),
            child: const SizedBox.expand(),
          ),
        ),
        FigureSlider(
          label: '眼睛',
          value: eye,
          min: -1,
          max: 1,
          display: r.name,
          onChanged: (v) => setState(() => eye = v),
        ),
      ],
    );
  }
}

class _CylinderPainter extends CustomPainter {
  _CylinderPainter(this.eye);
  final double eye;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    const edge = Color(0xFF7F9ABF);
    final cyl = Rect.fromLTRB(0.48 * w, 0.1 * h, 0.62 * w, 0.92 * h);
    final level = 0.51 * h; // 凹液面最低处（正好在一条刻度线上）
    canvas.drawRect(
      Rect.fromLTRB(cyl.left, level, cyl.right, cyl.bottom),
      Paint()..color = const Color(0x889ED8F5),
    );
    // 凹液面：中间低、两边贴壁翘起
    final mp = Path()
      ..moveTo(cyl.left, level - 0.035 * h)
      ..quadraticBezierTo(
        cyl.center.dx,
        level + 0.04 * h,
        cyl.right,
        level - 0.035 * h,
      );
    canvas.drawPath(
      mp,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..color = const Color(0xFF3F8FC4),
    );
    canvas.drawRect(
      cyl,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..color = edge,
    );
    // 刻度
    for (var i = 0; i <= 8; i++) {
      final y = cyl.top + (cyl.bottom - cyl.top) * i / 8;
      canvas.drawLine(
        Offset(cyl.left, y),
        Offset(cyl.left + (i.isEven ? 0.05 : 0.03) * w, y),
        Paint()
          ..color = const Color(0xFF3D4A5C)
          ..strokeWidth = 1.2,
      );
    }
    // 眼睛与视线
    final eyeY = level - eye * 0.3 * h; // eye=-1 仰视：眼睛在凹液面下方
    final eyeC = Offset(0.16 * w, eyeY);
    canvas.drawOval(
      Rect.fromCenter(center: eyeC, width: 0.1 * w, height: 0.07 * h),
      Paint()..color = const Color(0xFFFFFFFF),
    );
    canvas.drawOval(
      Rect.fromCenter(center: eyeC, width: 0.1 * w, height: 0.07 * h),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = const Color(0xFF3D4A5C),
    );
    canvas.drawCircle(
      eyeC.translate(0.012 * w, 0),
      0.016 * w + 1,
      Paint()..color = const Color(0xFF3D4A5C),
    );
    // 视线：从眼睛指向凹液面最低处；刻度在靠近眼睛的这一侧筒壁上，
    // 视线与这侧筒壁相交的位置就是读到的刻度（仰视偏低、俯视偏高）。
    final target = Offset(cyl.center.dx, level + 0.0025 * h);
    final u = (cyl.left - eyeC.dx) / (target.dx - eyeC.dx);
    final hit = Offset(cyl.left, eyeC.dy + u * (target.dy - eyeC.dy));
    canvas.drawLine(
      eyeC.translate(0.05 * w, 0),
      target,
      Paint()
        ..color = const Color(0xFFE5534B)
        ..strokeWidth = 1.8,
    );
    canvas.drawCircle(hit, 4.5, Paint()..color = const Color(0xFFE5534B));
    // 右边两条水平参考线：凹液面最低处（正确位置）和视线读到的位置，高低一目了然
    final ref = Paint()
      ..color = const Color(0xFF3D4A5C)
      ..strokeWidth = 1.2;
    canvas.drawLine(
      Offset(cyl.right, level),
      Offset(cyl.right + 0.06 * w, level),
      ref,
    );
    drawLabel(
      canvas,
      '凹液面最低处',
      Offset(cyl.right + 0.17 * w, level),
      h * .055 + 3,
    );
    if ((hit.dy - level).abs() > 3) {
      canvas.drawLine(
        hit,
        Offset(cyl.right + 0.06 * w, hit.dy),
        Paint()
          ..color = const Color(0xFFE5534B)
          ..strokeWidth = 1.2,
      );
      drawLabel(
        canvas,
        '读到这里',
        Offset(cyl.right + 0.15 * w, hit.dy),
        h * .055 + 3,
        color: const Color(0xFFE5534B),
      );
    }
  }

  @override
  bool shouldRepaint(_CylinderPainter old) => old.eye != eye;
}
