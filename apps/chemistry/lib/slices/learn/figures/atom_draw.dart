// 配图共用的画法：原子球、分子、字。颜色和大小来自统一色表（content/atom_palette.dart）。
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/lx_ui.dart';

import '../../../content/atom_palette.dart';
import '../micro_models.dart';

/// 一个原子球：按元素取统一颜色和共价半径比例，带描边和高光。
void drawAtomBall(Canvas canvas, Offset c, String sym, double pmToPx) {
  final r = atomRadiusOf(sym) * pmToPx;
  canvas.drawCircle(c, r, Paint()..color = atomColorOf(sym));
  canvas.drawCircle(
    c,
    r,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.2, r * .07)
      ..color = const Color(0x66506080),
  );
  canvas.drawCircle(
    c.translate(-r * .3, -r * .3),
    r * .22,
    Paint()..color = const Color(0x88FFFFFF),
  );
}

/// 一个分子（原子位置来自 [MolSpec]，单位 pm）。
void drawMolecule(Canvas canvas, Offset center, MolSpec m, double pmToPx) {
  for (var i = 0; i < m.atoms.length; i++) {
    drawAtomBall(canvas, center + m.centers[i] * pmToPx, m.atoms[i], pmToPx);
  }
}

/// 在 [center] 处居中写字（程序写字，指定随包字体）。
void drawLabel(
  Canvas canvas,
  String text,
  Offset center,
  double size, {
  Color color = const Color(0xFF3D4A5C),
  FontWeight weight = FontWeight.w400,
}) {
  final tp = TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(
        fontFamily: LxTheme.fontFamily,
        fontSize: size,
        color: color,
        fontWeight: weight,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
}

/// 圆角面板底（微观图每格的浅底）。
void drawCell(Canvas canvas, Rect r) {
  canvas.drawRRect(
    RRect.fromRectAndRadius(r, const Radius.circular(10)),
    Paint()..color = const Color(0x66FFFFFF),
  );
}
