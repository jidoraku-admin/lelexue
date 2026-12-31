// 第 6 章量筒配图。
// 课本依据：人教版八年级上册第六章第 3 节「测量液体和固体的密度」：
//  用量筒量体积，先看量程和分度值，读数时视线与凹液面的最低处相平；1 mL = 1 cm³；
//  形状不规则的固体，用放入前后量筒水面读数之差得到体积。
// 这只量筒：量程 50 mL，分度值 1 mL。石块与量筒按同一比例画（量筒内径 44，每毫升高 4，
// 由 1 mL = 1 cm³ 得每厘米约 18.25），所以「水面升高多少」与石块画的大小相符。
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'ch06_balance.dart';
import 'ch06_common.dart';

const int kCylinderMax = 50;
const double kCylinderPxPerMl = 4;
const double kCylinderWidth = 44;

/// 1 cm 在图上的长度：4 px/mL 与内径 44 px 共同决定（π/4·(44/s)²·(4/s) = 1）。
final double kCylinderPxPerCm = math
    .pow(
      math.pi / 4 * kCylinderWidth * kCylinderWidth * kCylinderPxPerMl,
      1 / 3,
    )
    .toDouble();

/// 体积（mL）→ 凹液面最低处的纵坐标；[bottom] 是 0 mL 处。
double cylinderY(num ml, double bottom) => bottom - ml * kCylinderPxPerMl;

/// 纵坐标 → 刻度值（mL）。
double cylinderMlAt(double y, double bottom) => (bottom - y) / kCylinderPxPerMl;

/// 排水法：放入后读数 − 放入前读数。
int stoneVolume(int before, int after) => after - before;

/// 石块画成宽 [kStoneWidth] 的近似椭球，高由体积算出。
const double kStoneWidth = 36;
double stoneHeight(int ml) {
  final a = kStoneWidth / kCylinderPxPerCm;
  return 6 * ml / (math.pi * a * a) * kCylinderPxPerCm;
}

/// 视线（眼睛 → 凹液面最低处）与刻度壁相交处的刻度值。眼高于液面为俯视，得数偏大；反之偏小。
double sightReading({
  required double ml,
  required double eyeAbovePx,
  required double wallDx,
  required double eyeDx,
}) => ml + eyeAbovePx * (wallDx / eyeDx) / kCylinderPxPerMl;

/// 画量筒，[left] 是内壁左侧，[bottom] 是 0 mL；[ml] 是水面读数（含石块）。
void drawCylinder(
  Canvas canvas, {
  required double left,
  required double bottom,
  required double ml,
  int? stone,
  Color liquid = kCh06Water,
  bool numbers = true,
  bool numbersLeft = false,
}) {
  final right = left + kCylinderWidth;
  final cx = (left + right) / 2;
  final y = cylinderY(ml, bottom);
  // 凹液面：两边比中间高 5，中间最低处正好在读数刻线上。
  canvas.drawPath(
    Path()
      ..moveTo(left, y - 5)
      ..quadraticBezierTo(cx, y + 5, right, y - 5)
      ..lineTo(right, bottom)
      ..lineTo(left, bottom)
      ..close(),
    fillOf(liquid),
  );
  if (stone != null) {
    final h = stoneHeight(stone);
    drawStone(
      canvas,
      Rect.fromCenter(
        center: Offset(cx, bottom - h / 2),
        width: kStoneWidth,
        height: h,
      ),
    );
  }
  canvas.drawPath(
    Path()
      ..moveTo(left, y - 5)
      ..quadraticBezierTo(cx, y + 5, right, y - 5),
    strokeOf(const Color(0xFF1565C0), 1.5),
  );
  for (var v = 0; v <= kCylinderMax; v++) {
    final ty = cylinderY(v, bottom);
    final len = v % 10 == 0 ? 16.0 : (v % 5 == 0 ? 11.0 : 6.0);
    canvas.drawLine(
      Offset(right, ty),
      Offset(right - len, ty),
      strokeOf(kCh06Ink, v % 5 == 0 ? 1.2 : 0.8),
    );
    if (numbers && v % 10 == 0 && v > 0) {
      drawLabel(
        canvas,
        '$v',
        Offset(numbersLeft ? left - 6 : right + 5, ty),
        align: numbersLeft ? 1 : -1,
      );
    }
  }
  final top = cylinderY(kCylinderMax, bottom) - 14;
  canvas.drawPath(
    Path()
      ..moveTo(left - 6, top - 4)
      ..lineTo(left, top)
      ..lineTo(left, bottom)
      ..lineTo(right, bottom)
      ..lineTo(right, top),
    strokeOf(kCh06Glass, 2.5),
  );
  canvas.drawRRect(
    RRect.fromLTRBR(
      left - 12,
      bottom + 1,
      right + 12,
      bottom + 8,
      const Radius.circular(3),
    ),
    fillOf(kCh06Glass),
  );
  if (numbers) {
    drawLabel(
      canvas,
      'mL',
      Offset(numbersLeft ? left - 10 : right + 5, top - 4),
      align: numbersLeft ? 1 : -1,
    );
  }
}

/// 6.3：小石块放入量筒前后。[ask] 为 true 时（小检查）只给两次读数，不给相减的结果。
class Ch06DisplacementFigure extends StatefulWidget {
  const Ch06DisplacementFigure({super.key, this.ask = false});
  final bool ask;

  static const int before = 30;

  @override
  State<Ch06DisplacementFigure> createState() => _DisplacementState();
}

String displacementLine(int before, int stone, {bool ask = false}) {
  final after = before + stone;
  final head = '放入前水面读 V1 = $before mL，放入后水面读 V2 = $after mL';
  if (ask) return '$head。';
  return '$head，石块体积 V2 − V1 = ${stoneVolume(before, after)} mL = $stone cm³。';
}

class _DisplacementState extends State<Ch06DisplacementFigure> {
  int _stone = 8;

  void _draw(Canvas c) {
    const b = 232.0;
    const before = Ch06DisplacementFigure.before;
    drawCylinder(c, left: 40, bottom: b, ml: before.toDouble());
    drawCylinder(
      c,
      left: 212,
      bottom: b,
      ml: (before + _stone).toDouble(),
      stone: _stone,
    );
    // 放入前的水面用虚线引到右边，好看出升高了多少。
    final y1 = cylinderY(before, b);
    final y2 = cylinderY(before + _stone, b);
    drawDashed(c, Offset(108, y1), Offset(212, y1), strokeOf(kCh06Accent, 1.5));
    drawDashed(c, Offset(176, y2), Offset(212, y2), strokeOf(kCh06Accent, 1.5));
    drawArrow(c, Offset(190, y1), Offset(190, y2), kCh06Accent);
    drawLabel(
      c,
      'V1',
      Offset(140, y1 + 11),
      size: 14.5,
      color: kCh06Accent,
      bold: true,
    );
    drawLabel(
      c,
      'V2',
      Offset(164, y2),
      size: 14.5,
      color: kCh06Accent,
      bold: true,
    );
    drawLabel(c, '放入前', const Offset(62, 250), size: 14.5);
    drawLabel(c, '放入后', const Offset(234, 250), size: 14.5);
  }

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Ch06Canvas(
        key: const Key('ch06-displacement-canvas'),
        label: '两只量筒，左边是放入石块前的水面，右边石块浸没在水里，水面升高了',
        height: 260,
        draw: _draw,
      ),
      if (!widget.ask) ...[
        const Text('量筒的分度值是 1 mL。拖一拖，换大小不同的石块：'),
        Slider(
          key: const Key('ch06-stone'),
          min: 4,
          max: 12,
          divisions: 8,
          value: _stone.toDouble(),
          semanticFormatterCallback: (v) => '石块 ${v.round()} 立方厘米',
          onChanged: (v) => setState(() => _stone = v.round()),
        ),
      ],
      Ch06Readout(
        displacementLine(
          Ch06DisplacementFigure.before,
          _stone,
          ask: widget.ask,
        ),
        key: const Key('ch06-displacement-readout'),
      ),
    ],
  );
}

/// 6.3 要点屏：量筒读数，视线与凹液面最低处相平。
class Ch06CylinderSightFigure extends StatefulWidget {
  const Ch06CylinderSightFigure({super.key});

  @override
  State<Ch06CylinderSightFigure> createState() => _SightState();
}

/// 眼睛比液面最低处高多少（图上长度）：平视 0、俯视高、仰视低。
const List<(String, double)> kSights = [('平视', 0), ('俯视', 56), ('仰视', -56)];

String sightLine(int sight, int ml) => switch (sight) {
  0 => '平视：视线与凹液面最低处相平，读数是 $ml mL。',
  1 => '俯视：视线斜向下，对着的刻度比液面高，读数偏大。',
  _ => '仰视：视线斜向上，对着的刻度比液面低，读数偏小。',
};

class _SightState extends State<Ch06CylinderSightFigure> {
  int _sight = 0;
  int _ml = 32;

  void _draw(Canvas c) {
    const b = 240.0, left = 70.0;
    const cx = left + kCylinderWidth / 2;
    const wall = left + kCylinderWidth;
    const eyeX = 262.0;
    // 数字写在左侧，免得视线压住数字。
    drawCylinder(
      c,
      left: left,
      bottom: b,
      ml: _ml.toDouble(),
      numbersLeft: true,
    );
    final y = cylinderY(_ml, b);
    final up = kSights[_sight].$2;
    final eye = Offset(eyeX, y - up);
    c.drawLine(eye, Offset(cx, y), strokeOf(kCh06Accent, 1.8));
    c.drawCircle(Offset(cx, y), 3, fillOf(kCh06Accent));
    final hit = cylinderY(
      sightReading(
        ml: _ml.toDouble(),
        eyeAbovePx: up,
        wallDx: wall - cx,
        eyeDx: eyeX - cx,
      ),
      b,
    );
    c.drawCircle(Offset(wall, hit), 3.5, strokeOf(kCh06Accent, 1.8));
    // 眼睛。
    c.drawPath(
      Path()
        ..moveTo(eyeX, eye.dy)
        ..quadraticBezierTo(eyeX + 14, eye.dy - 16, eyeX + 30, eye.dy)
        ..quadraticBezierTo(eyeX + 14, eye.dy + 16, eyeX, eye.dy)
        ..close(),
      strokeOf(kCh06Ink, 2),
    );
    c.drawCircle(Offset(eyeX + 12, eye.dy), 5, fillOf(kCh06Ink));
    drawLabel(
      c,
      kSights[_sight].$1,
      Offset(eyeX + 15, eye.dy + 20),
      size: 14.5,
      bold: true,
    );
  }

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Ch06Canvas(
        key: const Key('ch06-sight-canvas'),
        label: '量筒里水面是凹的，眼睛从${kSights[_sight].$1}的方向看凹液面最低处',
        height: 254,
        draw: _draw,
      ),
      Ch06Chips(
        id: 'ch06-sight',
        labels: [for (final s in kSights) s.$1],
        selected: _sight,
        onSelected: (i) => setState(() => _sight = i),
      ),
      const Text('拖一拖，改变水量（分度值 1 mL）：'),
      Slider(
        key: const Key('ch06-water'),
        min: 16,
        max: 42,
        divisions: 26,
        value: _ml.toDouble(),
        semanticFormatterCallback: (v) => '水 ${v.round()} 毫升',
        onChanged: (v) => setState(() => _ml = v.round()),
      ),
      Ch06Readout(sightLine(_sight, _ml), key: const Key('ch06-sight-readout')),
    ],
  );
}

/// 6.3 第 1 屏：盐水、小石块各用什么仪器测质量和体积。
class Ch06MeasureSceneFigure extends StatefulWidget {
  const Ch06MeasureSceneFigure({super.key});

  @override
  State<Ch06MeasureSceneFigure> createState() => _SceneState();
}

class _SceneState extends State<Ch06MeasureSceneFigure> {
  bool _stone = false;

  static const Color _brine = Color(0xFFB2DFDB);

  void _beaker(Canvas c, Offset p) {
    c.drawRect(
      Rect.fromLTRB(p.dx - 20, p.dy - 26, p.dx + 20, p.dy - 1),
      fillOf(_brine),
    );
    c.drawPath(
      Path()
        ..moveTo(p.dx - 25, p.dy - 46)
        ..lineTo(p.dx - 20, p.dy - 42)
        ..lineTo(p.dx - 20, p.dy - 1)
        ..lineTo(p.dx + 20, p.dy - 1)
        ..lineTo(p.dx + 20, p.dy - 45),
      strokeOf(kCh06Glass, 2.5),
    );
  }

  void _rock(Canvas c, Offset p) =>
      drawStone(c, Rect.fromLTRB(p.dx - 25, p.dy - 32, p.dx + 25, p.dy));

  void _draw(Canvas c) {
    c.save();
    c.translate(0, 30);
    c.scale(0.68);
    drawTrayBalance(
      c,
      angle: 0,
      left: _stone ? _rock : _beaker,
      right: (c, p) =>
          drawWeightsOnPan(c, p, _stone ? const [20] : const [100, 20]),
    );
    c.restore();
    c.save();
    c.translate(226, 6);
    c.scale(0.6);
    drawCylinder(
      c,
      left: 30,
      bottom: 234,
      ml: _stone ? 38 : 40,
      stone: _stone ? 8 : null,
      liquid: _stone ? kCh06Water : _brine,
      numbers: false,
    );
    c.restore();
    drawLabel(c, '天平：测质量 m', const Offset(112, 168), size: 14.5);
    drawLabel(c, '量筒：测体积 V', const Offset(262, 168), size: 14.5);
  }

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Ch06Canvas(
        key: const Key('ch06-scene-canvas'),
        label: _stone ? '小石块放在天平左盘测质量，再浸没在量筒的水里测体积' : '一杯盐水放在天平左盘测质量，再倒进量筒测体积',
        height: 180,
        draw: _draw,
      ),
      Ch06Chips(
        id: 'ch06-scene',
        labels: const ['盐水', '小石块'],
        selected: _stone ? 1 : 0,
        onSelected: (i) => setState(() => _stone = i == 1),
      ),
      Ch06Readout(
        _stone ? '小石块：天平称出质量，量筒里水面升高的部分就是它的体积。' : '盐水：天平称出质量，倒进量筒读出体积。',
        key: const Key('ch06-scene-readout'),
      ),
    ],
  );
}
