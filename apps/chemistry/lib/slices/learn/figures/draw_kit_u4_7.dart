// 第四到七单元学页配图共用的画笔件（原子球、分子、玻璃仪器、天平、酒精灯、字）。
// 只在本单元段的图里使用；颜色与原子大小取自 content/atom_palette.dart。
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/lx_ui.dart';

import '../../../content/atom_palette.dart';
import '../micro_models.dart';

Paint fillP(Color c) => Paint()..color = c;

Paint strokeP(Color c, double w) => Paint()
  ..color = c
  ..style = PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeJoin = StrokeJoin.round
  ..strokeCap = StrokeCap.round;

const Color kInk = Color(0xFF3D4A5C);
const Color kGlass = Color(0xFF7F93AA);
const Color kWater = Color(0xFFA9D8F2);
const Color kAccent = Color(0xFFD9641E);

/// 在 [c] 处写字，[anchor] 为 -1 左对齐、0 居中、1 右对齐。字一律用随包字体。
Size drawLabel(
  Canvas canvas,
  String text,
  Offset c, {
  double size = 12,
  Color color = kInk,
  int anchor = 0,
  bool bold = false,
  double maxWidth = 400,
}) {
  final tp = TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(
        fontFamily: LxTheme.fontFamily,
        fontSize: size,
        color: color,
        fontWeight: bold ? FontWeight.bold : FontWeight.normal,
        height: 1.15,
      ),
    ),
    textAlign: anchor == 0
        ? TextAlign.center
        : (anchor < 0 ? TextAlign.left : TextAlign.right),
    textDirection: TextDirection.ltr,
  )..layout(maxWidth: maxWidth);
  final dx = anchor == 0 ? -tp.width / 2 : (anchor < 0 ? 0.0 : -tp.width);
  tp.paint(canvas, Offset(c.dx + dx, c.dy - tp.height / 2));
  return tp.size;
}

/// 原子球：同种原子同色，H 加描边；[r] 为屏幕半径。
void drawAtomBall(Canvas canvas, Offset c, String sym, double r) {
  final col = atomColorOf(sym);
  canvas.drawCircle(c, r, fillP(col));
  canvas.drawCircle(
    c,
    r,
    strokeP(sym == 'H' ? const Color(0xFF9AA8B8) : const Color(0x33000000), 1),
  );
  canvas.drawCircle(
    c.translate(-r * .32, -r * .32),
    r * .26,
    fillP(const Color(0x66FFFFFF)),
  );
}

/// 画一个分子，[pmScale] 为 1 pm 对应的屏幕像素。
void drawMol(Canvas canvas, MolSpec m, Offset center, double pmScale) {
  for (var i = 0; i < m.atoms.length; i++) {
    drawAtomBall(
      canvas,
      center + m.centers[i] * pmScale,
      m.atoms[i],
      atomRadiusOf(m.atoms[i]) * pmScale,
    );
  }
}

/// 烧杯（敞口、直壁），[liquid] 为液面高度占比 0~1。
void drawBeaker(
  Canvas canvas,
  Rect r, {
  Color liquidColor = kWater,
  double liquid = 0.6,
}) {
  final body = Path()
    ..moveTo(r.left, r.top)
    ..lineTo(r.left + r.width * .04, r.bottom - r.width * .08)
    ..quadraticBezierTo(
      r.left + r.width * .05,
      r.bottom,
      r.left + r.width * .16,
      r.bottom,
    )
    ..lineTo(r.right - r.width * .16, r.bottom)
    ..quadraticBezierTo(
      r.right - r.width * .05,
      r.bottom,
      r.right - r.width * .04,
      r.bottom - r.width * .08,
    )
    ..lineTo(r.right, r.top);
  if (liquid > 0) {
    final top = r.bottom - r.height * liquid;
    canvas.save();
    canvas.clipPath(body..close());
    canvas.drawRect(
      Rect.fromLTRB(r.left, top, r.right, r.bottom),
      fillP(liquidColor),
    );
    canvas.restore();
    canvas.drawLine(
      Offset(r.left + r.width * .04, top),
      Offset(r.right - r.width * .04, top),
      strokeP(const Color(0x66FFFFFF), 1.5),
    );
  }
  canvas.drawPath(
    Path()
      ..moveTo(r.left, r.top)
      ..lineTo(r.left + r.width * .04, r.bottom - r.width * .08)
      ..quadraticBezierTo(
        r.left + r.width * .05,
        r.bottom,
        r.left + r.width * .16,
        r.bottom,
      )
      ..lineTo(r.right - r.width * .16, r.bottom)
      ..quadraticBezierTo(
        r.right - r.width * .05,
        r.bottom,
        r.right - r.width * .04,
        r.bottom - r.width * .08,
      )
      ..lineTo(r.right, r.top),
    strokeP(kGlass, 2),
  );
}

/// 锥形瓶（口小、底宽）。返回瓶口矩形，方便在上面画塞子。
Rect drawConical(
  Canvas canvas,
  Rect r, {
  Color liquidColor = kWater,
  double liquid = 0.4,
}) {
  final neckW = r.width * .26;
  final neckH = r.height * .28;
  final cx = r.center.dx;
  final path = Path()
    ..moveTo(cx - neckW / 2, r.top)
    ..lineTo(cx - neckW / 2, r.top + neckH)
    ..lineTo(r.left, r.bottom - r.height * .06)
    ..quadraticBezierTo(r.left, r.bottom, r.left + r.width * .1, r.bottom)
    ..lineTo(r.right - r.width * .1, r.bottom)
    ..quadraticBezierTo(r.right, r.bottom, r.right, r.bottom - r.height * .06)
    ..lineTo(cx + neckW / 2, r.top + neckH)
    ..lineTo(cx + neckW / 2, r.top);
  if (liquid > 0) {
    final top = r.bottom - r.height * liquid;
    canvas.save();
    canvas.clipPath(Path.from(path)..close());
    canvas.drawRect(
      Rect.fromLTRB(r.left, top, r.right, r.bottom),
      fillP(liquidColor),
    );
    canvas.restore();
  }
  canvas.drawPath(path, strokeP(kGlass, 2));
  return Rect.fromLTWH(cx - neckW / 2, r.top, neckW, 0);
}

/// 酒精灯：灯体、灯帽槽、火焰（[lit] 为真画火焰）。
void drawLamp(Canvas canvas, Offset base, double s, {bool lit = true}) {
  final body = RRect.fromRectAndRadius(
    Rect.fromCenter(center: base.translate(0, -s * .38), width: s * 1.0, height: s * .76),
    Radius.circular(s * .22),
  );
  canvas.drawRRect(body, fillP(const Color(0xFFE9EEF5)));
  canvas.drawRRect(body, strokeP(kGlass, 1.6));
  canvas.drawRect(
    Rect.fromCenter(center: base.translate(0, -s * .86), width: s * .26, height: s * .18),
    fillP(const Color(0xFF8A94A3)),
  );
  if (lit) {
    final f = Path()
      ..moveTo(base.dx, base.dy - s * 1.62)
      ..quadraticBezierTo(base.dx + s * .3, base.dy - s * 1.2, base.dx, base.dy - s * .95)
      ..quadraticBezierTo(base.dx - s * .3, base.dy - s * 1.2, base.dx, base.dy - s * 1.62);
    canvas.drawPath(f, fillP(const Color(0xFFFFB02E)));
    canvas.drawPath(
      Path()
        ..moveTo(base.dx, base.dy - s * 1.35)
        ..quadraticBezierTo(base.dx + s * .13, base.dy - s * 1.15, base.dx, base.dy - s * .98)
        ..quadraticBezierTo(base.dx - s * .13, base.dy - s * 1.15, base.dx, base.dy - s * 1.35),
      fillP(const Color(0xFFFFE08A)),
    );
  }
}

/// 电子天平：底座、托盘和数字显示。[reading] 为显示的字。
void drawScale(Canvas canvas, Rect r, String reading, {Color? panelColor}) {
  final base = RRect.fromRectAndRadius(
    Rect.fromLTWH(r.left, r.bottom - r.height * .38, r.width, r.height * .38),
    Radius.circular(r.height * .1),
  );
  canvas.drawRRect(base, fillP(const Color(0xFFDDE5EF)));
  canvas.drawRRect(base, strokeP(kGlass, 1.6));
  final disp = RRect.fromRectAndRadius(
    Rect.fromLTWH(
      r.left + r.width * .6,
      r.bottom - r.height * .3,
      r.width * .34,
      r.height * .2,
    ),
    Radius.circular(4),
  );
  canvas.drawRRect(disp, fillP(const Color(0xFF263238)));
  drawLabel(
    canvas,
    reading,
    disp.center,
    size: math.max(10, r.height * .13),
    color: const Color(0xFF9CFF9C),
    bold: true,
  );
  final pan = Rect.fromLTWH(r.left + r.width * .1, r.bottom - r.height * .46, r.width * .8, r.height * .09);
  canvas.drawRRect(RRect.fromRectAndRadius(pan, Radius.circular(3)), fillP(const Color(0xFFB8C4D2)));
  canvas.drawRRect(RRect.fromRectAndRadius(pan, Radius.circular(3)), strokeP(kGlass, 1.2));
}

/// 向上的箭头线，表示气体逸出。
void drawArrowUp(Canvas canvas, Offset from, double len, Color c) {
  final p = strokeP(c, 2);
  canvas.drawLine(from, from.translate(0, -len), p);
  canvas.drawLine(from.translate(0, -len), from.translate(-4, -len + 6), p);
  canvas.drawLine(from.translate(0, -len), from.translate(4, -len + 6), p);
}

/// 一排选项按钮（图下方的切换条）。
class FigureChips extends StatelessWidget {
  const FigureChips({
    super.key,
    required this.labels,
    required this.selected,
    required this.onSelected,
    this.keyPrefix = 'fig-chip',
  });

  final List<String> labels;
  final int selected;
  final ValueChanged<int> onSelected;
  final String keyPrefix;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      alignment: WrapAlignment.center,
      children: [
        for (var i = 0; i < labels.length; i++)
          ChoiceChip(
            key: Key('$keyPrefix-$i'),
            label: Text(
              labels[i],
              style: const TextStyle(fontFamily: LxTheme.fontFamily),
            ),
            selected: i == selected,
            onSelected: (_) => onSelected(i),
          ),
      ],
    );
  }
}

/// 图下方的一句话说明（随选项变化），字由程序写。
class FigureNote extends StatelessWidget {
  const FigureNote(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 6),
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: const TextStyle(
        fontFamily: LxTheme.fontFamily,
        fontSize: 14,
        color: kInk,
      ),
    ),
  );
}


/// 向下的箭头线。
void drawArrowDown(Canvas canvas, Offset from, double len, Color c) {
  final p = strokeP(c, 2);
  canvas.drawLine(from, from.translate(0, len), p);
  canvas.drawLine(from.translate(0, len), from.translate(-4, len - 6), p);
  canvas.drawLine(from.translate(0, len), from.translate(4, len - 6), p);
}

/// 写化学方程式：左式、等号、右式；反应条件写在等号上方（课本写法）。
void drawEquation(
  Canvas canvas, {
  required String left,
  required String right,
  required String cond,
  required Offset center,
  double size = 16,
  Color color = kInk,
}) {
  TextPainter tp(String t, double sz, {bool bold = true}) => TextPainter(
    text: TextSpan(
      text: t,
      style: TextStyle(
        fontFamily: LxTheme.fontFamily,
        fontSize: sz,
        color: color,
        fontWeight: bold ? FontWeight.bold : FontWeight.normal,
        height: 1.15,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  final l = tp('$left ＝ ', size);
  final r = tp(right, size);
  final eq = tp('＝', size);
  final total = l.width + r.width;
  final x0 = center.dx - total / 2;
  l.paint(canvas, Offset(x0, center.dy - l.height / 2));
  r.paint(canvas, Offset(x0 + l.width, center.dy - r.height / 2));
  if (cond.isNotEmpty) {
    final c = tp(cond, size * .62, bold: false);
    // 等号在 l 的末尾（含一个空格宽度），条件居中放在它上方。
    final eqCenter = x0 + l.width - eq.width * .5 - tp(' ', size).width * .5;
    c.paint(canvas, Offset(eqCenter - c.width / 2, center.dy - l.height / 2 - c.height * .85));
  }
}
