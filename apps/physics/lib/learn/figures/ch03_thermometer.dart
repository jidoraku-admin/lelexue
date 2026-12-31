// 3.1 温度：手感不准、带刻度温度计、用法、体温计、自制温度计。
// 课本依据（人教版八上第三章第 1 节，p.58–62，提要见 docs/planning/textbook-alignment/physics.md）：
//  p.58 仅凭感觉判断冷热不可靠；p.59 液体温度计利用液体热胀冷缩；标准大气压下冰水混合物 0 ℃、
//  沸水 100 ℃，之间分成 100 等份，每份 1 ℃；p.60–61 看量程和分度值，玻璃泡全部浸入、不碰底和壁，
//  示数稳定后再读，视线与液柱上表面相平；p.61–62 体温计 35～42 ℃、分度值 0.1 ℃、有狭道、用前甩。
import 'package:material_ui/material_ui.dart';

import 'ch03_draw.dart';

const int kThermoMin = -20;
const int kThermoMax = 100;

String _n(int v) => '$v'.replaceAll('-', '−');

/// 「离哪条带数字的刻线几小格」：数格子的读法。
String thermoCount(int t) {
  final base = (t / 10).round() * 10;
  final d = t - base;
  if (d == 0) return '正对着 ${_n(base)} 的刻线';
  return '在 ${_n(base)} 的刻线${d > 0 ? '往上' : '往下'}数 ${d.abs()} 小格';
}

String thermoReadLine(int t) =>
    '液柱上表面${thermoCount(t)}，读数是 ${_n(t)} ℃'
    '${t < 0 ? '（零下 ${-t} 摄氏度）' : ''}。';

/// 放大镜窗口里每 1 ℃ 的高度（设计坐标）。
const double kLensPerDegree = 10;

void _lens(Canvas c, Offset o, double r, double t) {
  c.save();
  c.clipPath(Path()..addOval(Rect.fromCircle(center: o, radius: r)));
  c.drawCircle(o, r, fill(Colors.white));
  final bx = o.dx - 28;
  c.drawRect(
    Rect.fromLTRB(bx - 5, o.dy - r, bx + 5, o.dy + r),
    fill(const Color(0xFFDDE3EF)),
  );
  c.drawRect(Rect.fromLTRB(bx - 5, o.dy, bx + 5, o.dy + r), fill(cLiquid));
  for (var v = kThermoMin; v <= kThermoMax; v++) {
    final y = o.dy - (v - t) * kLensPerDegree;
    if ((y - o.dy).abs() > r) continue;
    final big = v % 10 == 0, mid = v % 5 == 0;
    c.drawLine(
      Offset(bx + 7, y),
      Offset(bx + (big ? 36 : (mid ? 28 : 19)), y),
      line(cInk, big ? 2 : 1.2)..strokeCap = StrokeCap.butt,
    );
    // 太靠边的数字会被圆边切掉，不写。
    if (big && (y - o.dy).abs() <= 52) {
      label(c, _n(v), bx + 40, y, size: 15, ax: 0, bold: true);
    }
  }
  c.restore();
  c.drawCircle(o, r, line(cCool, 3));
}

void _eye(Canvas c, Offset o) {
  final p = Path()
    ..moveTo(o.dx - 13, o.dy)
    ..quadraticBezierTo(o.dx, o.dy - 14, o.dx + 13, o.dy)
    ..quadraticBezierTo(o.dx, o.dy + 14, o.dx - 13, o.dy);
  c.drawPath(p, fill(Colors.white));
  c.drawPath(p, line(cInk, 1.6));
  c.drawCircle(o - const Offset(3, 0), 5, fill(cInk));
}

/// 整支温度计＋放大镜。yMin/yMax 为 −20 与 100 刻线。
const double kThermoYMin = 312;
const double kThermoYMax = 36;

void _drawThermo(Canvas c, int t, {String? water, Color? tint}) {
  const x = 84.0;
  if (water != null) {
    beaker(c, const Rect.fromLTRB(24, 304, 152, 378), 318, water: tint!);
    if (water == '沸水') {
      for (final (bx, by, r) in const [
        (40.0, 366.0, 2.5),
        (52.0, 346.0, 4.0),
        (38.0, 328.0, 6.0),
        (108.0, 368.0, 2.5),
        (122.0, 350.0, 4.0),
        (136.0, 330.0, 6.0),
        (112.0, 329.0, 5.5),
        (60.0, 327.0, 5.5),
      ]) {
        c.drawCircle(Offset(bx, by), r, fill(Colors.white));
        c.drawCircle(Offset(bx, by), r, line(cHeat, 1.2));
      }
    }
    if (water == '冰水混合物') {
      for (final o in const [
        Offset(34, 314),
        Offset(54, 312),
        Offset(126, 313),
      ]) {
        final r = RRect.fromRectAndRadius(
          Rect.fromLTWH(o.dx, o.dy, 14, 14),
          const Radius.circular(3),
        );
        c.drawRRect(r, fill(cIce));
        c.drawRRect(r, line(cWaterEdge, 1));
      }
    }
  }
  thermometer(
    c,
    x: x,
    yMin: kThermoYMin,
    yMax: kThermoYMax,
    min: kThermoMin,
    max: kThermoMax,
    value: t.toDouble(),
  );
  label(c, '℃', x + 26, 5, ay: 0);
  final y = scaleY(t, kThermoMin, kThermoMax, kThermoYMin, kThermoYMax);
  const o = Offset(222, 168);
  // 从液柱上表面引向放大镜。
  c.drawCircle(Offset(x, y), 7, line(cCool, 2));
  dashed(c, Offset(x + 39, y), Offset(o.dx - 73, o.dy), line(cCool, 1.2));
  _lens(c, o, 74, t.toDouble());
  // 视线与液柱上表面相平。
  if (t % 10 != 0) {
    dashed(c, Offset(o.dx - 22, o.dy), Offset(o.dx + 46, o.dy), line(cOk, 1.6));
  }
  dashed(c, Offset(o.dx + 48, o.dy), Offset(300, o.dy), line(cOk, 1.6));
  _eye(c, const Offset(313, 168));
  label(c, '放大看', o.dx, o.dy - 86, color: cSoft);
  label(c, '视线与液柱\n上表面相平', o.dx + 28, o.dy + 94, color: cOk);
}

/// 3.1#1：把温度计放进不同的水里，先自己读，再核对。
const List<(String, int, Color)> kThermoCups = [
  ('冰水混合物', 0, cWater),
  ('冷水', 16, cWater),
  ('温水', 43, Color(0xFFFFE8D2)),
  ('沸水', 100, cHotWater),
];

class Ch03ThermoReadFigure extends StatefulWidget {
  const Ch03ThermoReadFigure({super.key});

  @override
  State<Ch03ThermoReadFigure> createState() => _Ch03ThermoReadFigureState();
}

class _Ch03ThermoReadFigureState extends State<Ch03ThermoReadFigure> {
  int _i = 2;
  bool _shown = false;

  @override
  Widget build(BuildContext context) {
    final (name, t, tint) = kThermoCups[_i];
    return FigureFrame(
      height: 388,
      canvasKey: const Key('ch03-read-canvas'),
      token: _i,
      semantics:
          '一支带刻度的温度计放在$name里，量程 −20 到 100 摄氏度，每小格 1 摄氏度，放大镜里能看清液柱上表面对着哪条刻线',
      draw: (c) {
        _drawThermo(c, t, water: name, tint: tint);
        label(c, name, 162, 358, ax: 0, size: 14, bold: true);
      },
      controls: [
        figChips(
          keyPrefix: 'ch03-cup',
          labels: [for (final e in kThermoCups) e.$1],
          selected: _i,
          onSelected: (i) => setState(() {
            _i = i;
            _shown = false;
          }),
        ),
        if (!_shown)
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton(
              key: const Key('ch03-read-show'),
              onPressed: () => setState(() => _shown = true),
              child: const Text('我读好了，核对'),
            ),
          ),
      ],
      readout: _shown ? '$name：${thermoReadLine(t)}' : '先看放大镜，数一数小格，自己读出温度。',
      readoutKey: const Key('ch03-read-readout'),
      note: '量程 −20～100 ℃，分度值 1 ℃。',
    );
  }
}

/// 3.1#2、#5：拖动液柱，看 0 ℃ 和 100 ℃ 是怎样定的。
class Ch03ThermoScaleFigure extends StatefulWidget {
  const Ch03ThermoScaleFigure({super.key, this.initial = 25});
  final int initial;

  @override
  State<Ch03ThermoScaleFigure> createState() => _Ch03ThermoScaleFigureState();
}

class _Ch03ThermoScaleFigureState extends State<Ch03ThermoScaleFigure> {
  late double _t = widget.initial.toDouble();

  @override
  Widget build(BuildContext context) {
    final t = _t.round();
    return FigureFrame(
      height: 360,
      canvasKey: const Key('ch03-scale-canvas'),
      token: t,
      semantics: '带刻度的温度计，冰水混合物对着 0 摄氏度，标准大气压下沸水对着 100 摄氏度，中间分成 100 等份',
      draw: (c) {
        _drawThermo(c, t);
        double y(int v) =>
            scaleY(v, kThermoMin, kThermoMax, kThermoYMin, kThermoYMax);
        for (final v in const [0, 100]) {
          c.drawLine(Offset(56, y(v)), Offset(74, y(v)), line(cHeat, 2));
        }
        c.drawLine(Offset(62, y(0)), Offset(62, y(100)), line(cHeat, 1.2));
        label(c, '沸水', 53, y(100), ax: 1, color: cHeat, bold: true);
        label(c, '冰水\n混合物', 53, y(0), ax: 1, color: cHeat, bold: true);
        label(c, '分成\n100\n等份', 56, y(50), ax: 1, color: cHeat);
      },
      controls: [
        Slider(
          key: const Key('ch03-scale-slider'),
          min: kThermoMin.toDouble(),
          max: kThermoMax.toDouble(),
          divisions: kThermoMax - kThermoMin,
          value: _t,
          label: '${_n(t)} ℃',
          semanticFormatterCallback: (v) => '${v.round()} 摄氏度',
          onChanged: (v) => setState(() => _t = v),
        ),
      ],
      readout: thermoReadLine(t),
      readoutKey: const Key('ch03-scale-readout'),
      note: '规定：标准大气压下冰水混合物为 0 ℃，沸水为 100 ℃；每一份是 1 ℃。',
    );
  }
}

/// 3.1#0：同一杯温水，手感会变，温度计读数不变。
const int kWarmWater = 30;

String handFeelLine(bool fromHot) =>
    '手刚摸过${fromHot ? '热水' : '冷水'}，再摸温水，觉得${fromHot ? '凉' : '热'}；'
    '温度计读数还是 $kWarmWater ℃。';

void _hand(Canvas c, double x, double y) {
  final f = fill(const Color(0xFFF2C6A0));
  final s = line(const Color(0xFF9A6A42), 1.3);
  RRect rr(double l, double t, double w, double h, double r) =>
      RRect.fromRectAndRadius(Rect.fromLTWH(l, t, w, h), Radius.circular(r));
  final parts = [
    for (var i = 0; i < 4; i++)
      rr(x - 17 + i * 9, y + 14, 8, (i == 0 || i == 3) ? 26 : 32, 4),
    rr(x + 16, y - 6, 9, 26, 4.5),
    rr(x - 17, y - 10, 35, 34, 9),
    rr(x - 12, y - 78, 25, 76, 7),
  ];
  var path = Path();
  for (final p in parts) {
    path = Path.combine(PathOperation.union, path, Path()..addRRect(p));
  }
  c.drawPath(path, f);
  c.drawPath(path, s);
}

class Ch03HandFeelFigure extends StatefulWidget {
  const Ch03HandFeelFigure({super.key});

  @override
  State<Ch03HandFeelFigure> createState() => _Ch03HandFeelFigureState();
}

class _Ch03HandFeelFigureState extends State<Ch03HandFeelFigure> {
  int _i = 0;

  @override
  Widget build(BuildContext context) {
    final hot = _i == 0;
    return FigureFrame(
      height: 230,
      canvasKey: const Key('ch03-hand-canvas'),
      token: _i,
      semantics:
          '手从${hot ? '热水' : '冷水'}盆移到温水盆，手感觉${hot ? '凉' : '热'}，温水里的温度计指着 30 摄氏度',
      draw: (c) {
        beaker(
          c,
          const Rect.fromLTRB(16, 142, 104, 202),
          156,
          water: hot ? cHotWater : cWater,
          edge: hot ? cHeat : cWaterEdge,
        );
        label(c, hot ? '热水' : '冷水', 60, 216, size: 14, bold: true);
        label(c, '① 先放这里', 60, 126, color: cSoft);
        beaker(
          c,
          const Rect.fromLTRB(138, 142, 312, 202),
          156,
          water: const Color(0xFFFFF0DF),
          edge: const Color(0xFFC98B4B),
        );
        label(c, '温水', 225, 216, size: 14, bold: true);
        arrow(c, const Offset(108, 104), const Offset(150, 104), cSoft, 2.5);
        label(c, '② 再放这里', 116, 84, color: cSoft);
        _hand(c, 188, 151);
        final b = RRect.fromLTRBR(134, 24, 238, 60, const Radius.circular(12));
        c.drawRRect(b, fill(hot ? const Color(0xFFE8F1FC) : cHotWater));
        c.drawPath(
          Path()
            ..moveTo(180, 60)
            ..lineTo(196, 60)
            ..lineTo(188, 74)
            ..close(),
          fill(hot ? const Color(0xFFE8F1FC) : cHotWater),
        );
        label(c, hot ? '觉得凉' : '觉得热', 186, 42, size: 16, bold: true);
        thermometer(
          c,
          x: 262,
          yMin: 152,
          yMax: 36,
          min: 0,
          max: 50,
          value: kWarmWater.toDouble(),
        );
        label(c, '℃', 288, 9, ay: 0);
      },
      controls: [
        figChips(
          keyPrefix: 'ch03-hand',
          compact: true,
          labels: const ['先摸热水', '先摸冷水'],
          selected: _i,
          onSelected: (i) => setState(() => _i = i),
        ),
      ],
      readout: handFeelLine(hot),
      readoutKey: const Key('ch03-hand-readout'),
      note: '同一杯温水，手感会变，温度计的读数不变。30 ℃ 是举例。',
    );
  }
}

/// 视线图：眼睛与液柱上表面高度差 eyeUp（设计坐标，向上为正）、水平距离 eyeDist；
/// 刻线在液柱前面 gap 处，视线穿过刻线处的读数（每 1 ℃ 高 perDegree）。
double sightReading(
  double t, {
  required double eyeUp,
  double eyeDist = 180,
  double gap = 30,
  double perDegree = 12,
}) => t + eyeUp * gap / eyeDist / perDegree;

/// 体温计：35～42 ℃，分度值 0.1 ℃，水平放置。
const double kClinicalX35 = 92;
const double kClinicalX42 = 302;
double clinicalX(double t) => scaleX(t, 35, 42, kClinicalX35, kClinicalX42);

/// 读数以 0.1 ℃ 为单位的整数（352 = 35.2 ℃），避免小数误差。
String clinicalReadLine(int tenth) {
  final whole = tenth ~/ 10, d = tenth % 10;
  final how = d == 0 ? '正对着 $whole 的刻线' : '在 $whole 的刻线往右数 $d 小格';
  return '水银柱末端$how，读数是 $whole.$d ℃';
}

String clinicalLine(int state, int tenth) => switch (state) {
  0 => '${clinicalReadLine(tenth)}。',
  1 => '离开人体后，水银在狭道处断开，柱子留在原处：${clinicalReadLine(tenth)}。',
  _ => '甩一甩，水银回到玻璃泡里，才能再测下一次。',
};

class Ch03ThermoUseFigure extends StatefulWidget {
  const Ch03ThermoUseFigure({super.key});

  @override
  State<Ch03ThermoUseFigure> createState() => _Ch03ThermoUseFigureState();
}

class _Ch03ThermoUseFigureState extends State<Ch03ThermoUseFigure> {
  int _tab = 0;
  int _state = 0;
  double _tenth = 368;

  static const _sem = [
    '四个烧杯里的温度计，只有第一个对：玻璃泡全部浸入水中，不碰杯底和杯壁',
    '三只眼睛看同一段液柱，只有视线与液柱上表面相平的读数准确，俯视偏大，仰视偏小',
    '体温计，量程 35 到 42 摄氏度，每小格 0.1 摄氏度，玻璃泡上方有一段很细的狭道',
  ];

  void _place(Canvas c) {
    // (杯子中心 x, 玻璃泡下端离杯底, 水平偏移, 说明, 对否)
    const cups = [
      (46.0, 14.0, 0.0, '全部浸入\n不碰底和壁', true),
      (125.0, 1.0, 0.0, '碰到杯底', false),
      (204.0, 14.0, -20.0, '碰到杯壁', false),
      (283.0, 56.0, 0.0, '没有\n全部浸入', false),
    ];
    for (final (x, up, dx, text, ok) in cups) {
      const bottom = 166.0;
      beaker(c, Rect.fromLTRB(x - 28, 88, x + 28, bottom), 120);
      final end = bottom - up - 1;
      thermometer(
        c,
        x: x + dx,
        yMin: end - 34,
        yMax: end - 88,
        min: 0,
        max: 50,
        step: 5,
        value: 22,
        numbers: false,
      );
      label(
        c,
        ok ? '✓ 正确' : '✕ 不对',
        x,
        184,
        size: 14,
        bold: true,
        color: ok ? cOk : cHeat,
      );
      label(c, text, x, 198, ay: 0);
    }
  }

  void _sight(Canvas c) {
    const t = 26.0, per = 12.0, bx = 96.0, ty = 118.0;
    const sx = bx + 30, ex = bx + 180;
    double y(num v) => ty - (v - t) * per;
    c.drawRect(const Rect.fromLTRB(bx - 14, 14, sx, 222), fill(Colors.white));
    c.drawRect(
      const Rect.fromLTRB(bx - 6, 14, bx + 6, 222),
      fill(const Color(0xFFDDE3EF)),
    );
    c.drawRect(const Rect.fromLTRB(bx - 6, ty, bx + 6, 222), fill(cLiquid));
    c.drawRect(const Rect.fromLTRB(bx - 14, 14, sx, 222), line(cGlass, 1.6));
    for (var v = 18; v <= 34; v++) {
      final big = v % 10 == 0, mid = v % 5 == 0;
      c.drawLine(
        Offset(sx, y(v)),
        Offset(sx - (big ? 20 : (mid ? 15 : 10)), y(v)),
        line(cInk, big ? 2 : 1.2),
      );
      if (big) label(c, '$v', bx - 18, y(v), ax: 1, size: 15, bold: true);
    }
    label(c, '℃', bx - 18, 22, ax: 1);
    for (final (up, name, col) in const [
      (72.0, '俯视：偏大', cHeat),
      (0.0, '相平：准确 ✓', cOk),
      (-72.0, '仰视：偏小', cHeat),
    ]) {
      final e = Offset(ex, ty - up);
      dashed(c, const Offset(bx, ty), e - const Offset(12, 0), line(col, 1.8));
      final v = sightReading(t, eyeUp: up);
      c.drawCircle(Offset(sx, y(v)), 3.5, fill(col));
      _eye(c, e);
      label(c, name, ex + 2, e.dy + 20, color: col, bold: true);
      // 看到的刻线读数，写在视线与刻线交点旁。
      label(
        c,
        '${v.round()} ℃',
        sx + (up == 0 ? 92 : 26),
        ty - up * 0.62 - (up == 0 ? 11 : 0),
        color: col,
        size: 14,
        bold: true,
      );
    }
  }

  void _clinical(Canvas c) {
    const y = 96.0;
    final body = RRect.fromLTRBR(
      62,
      y - 26,
      318,
      y + 26,
      const Radius.circular(14),
    );
    c.drawRRect(body, fill(Colors.white));
    c.drawRRect(body, line(cGlass, 1.6));
    const hg = Color(0xFF8B95A5);
    final bulb = RRect.fromLTRBR(
      12,
      y - 8,
      62,
      y + 8,
      const Radius.circular(8),
    );
    c.drawRRect(bulb, fill(hg));
    c.drawRRect(bulb, line(cGlass, 1.4));
    // 狭道：62～76 比两边的管子细得多。
    c.drawLine(
      const Offset(76, y),
      const Offset(312, y),
      line(const Color(0xFFDDE3EF), 6)..strokeCap = StrokeCap.butt,
    );
    c.drawLine(
      const Offset(62, y),
      const Offset(76, y),
      line(_state == 0 ? hg : const Color(0xFFDDE3EF), 1.6)
        ..strokeCap = StrokeCap.butt,
    );
    if (_state < 2) {
      c.drawLine(
        const Offset(76, y),
        Offset(clinicalX(_tenth / 10), y),
        line(hg, 6)..strokeCap = StrokeCap.butt,
      );
    }
    for (var v = 350; v <= 420; v++) {
      final x = clinicalX(v / 10);
      final big = v % 10 == 0, mid = v % 5 == 0;
      c.drawLine(
        Offset(x, y + 4),
        Offset(x, y + (big ? 16 : (mid ? 12 : 8))),
        line(cInk, big ? 1.4 : 0.7)..strokeCap = StrokeCap.butt,
      );
      if (big) label(c, '${v ~/ 10}', x, y - 13, bold: true);
    }
    label(c, '℃', 312, y - 36);
    label(c, '玻璃泡', 36, y + 30);
    c.drawLine(
      const Offset(69, y + 2),
      const Offset(69, y + 44),
      line(cCool, 1.2),
    );
    label(c, '狭道', 69, y + 54, color: cCool, bold: true);
    // 放大一段，方便数小格。
    if (_state < 2) {
      final t = _tenth / 10;
      const lx = 214.0, ly = 184.0, per = 150.0; // 每 1 ℃ 150，即每小格 15
      final r = RRect.fromLTRBR(110, 146, 318, 222, const Radius.circular(12));
      c.save();
      c.clipRRect(r);
      c.drawRect(
        const Rect.fromLTRB(110, ly - 24, 318, ly - 10),
        fill(const Color(0xFFDDE3EF)),
      );
      c.drawRect(const Rect.fromLTRB(110, ly - 24, lx, ly - 10), fill(hg));
      for (var v = 350; v <= 420; v++) {
        final x = lx + (v / 10 - t) * per;
        if (x < 100 || x > 330) continue;
        final big = v % 10 == 0, mid = v % 5 == 0;
        c.drawLine(
          Offset(x, ly - 8),
          Offset(x, ly + (big ? 14 : (mid ? 7 : 2))),
          line(cInk, big ? 2 : 1.2),
        );
        if (big) {
          label(c, '${v ~/ 10}', x, ly + 25, size: 15, bold: true);
        }
      }
      c.restore();
      c.drawRRect(r, line(cCool, 2.4));
      dashed(
        c,
        Offset(clinicalX(t), y + 20),
        const Offset(lx, 146),
        line(cCool, 1.2),
      );
      label(c, '放大看', 104, 170, ax: 1, color: cSoft);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = _tenth.round();
    return FigureFrame(
      height: 236,
      canvasKey: const Key('ch03-use-canvas'),
      token: (_tab, _state, t),
      semantics: _sem[_tab],
      draw: switch (_tab) {
        0 => _place,
        1 => _sight,
        _ => _clinical,
      },
      controls: [
        figChips(
          keyPrefix: 'ch03-use',
          labels: const ['放玻璃泡', '看刻度', '体温计'],
          selected: _tab,
          onSelected: (i) => setState(() => _tab = i),
        ),
        if (_tab == 2) ...[
          figChips(
            keyPrefix: 'ch03-clinical',
            labels: const ['正在测', '离开人体', '甩一甩'],
            selected: _state,
            onSelected: (i) => setState(() => _state = i),
          ),
          Slider(
            key: const Key('ch03-clinical-slider'),
            min: 350,
            max: 420,
            divisions: 70,
            value: _tenth,
            label: '${(t / 10).toStringAsFixed(1)} ℃',
            semanticFormatterCallback: (v) =>
                '${(v.round() / 10).toStringAsFixed(1)} 摄氏度',
            onChanged: _state == 0 ? (v) => setState(() => _tenth = v) : null,
          ),
        ],
      ],
      readout: switch (_tab) {
        0 => '玻璃泡全部浸入被测液体，不碰容器底，也不碰容器壁。',
        1 => '液柱上表面实际对着 26 ℃；只有视线与它相平，读数才准。',
        _ => clinicalLine(_state, t),
      },
      readoutKey: const Key('ch03-use-readout'),
      note: _tab == 2 ? '体温计量程 35～42 ℃，分度值 0.1 ℃。' : null,
    );
  }
}

/// 3.1#4 检查屏：自制温度计放进冷水、热水，液柱高低不同（只给现象，不写原理）。
class Ch03BottleThermoFigure extends StatelessWidget {
  const Ch03BottleThermoFigure({super.key});

  @override
  Widget build(BuildContext context) {
    return FigureFrame(
      height: 236,
      canvasKey: const Key('ch03-bottle-canvas'),
      token: 0,
      semantics: '同样的小瓶插着细玻璃管，放进冷水里液柱下降，放进热水里液柱上升',
      draw: (c) {
        const start = 88.0; // 放进水里之前的液面
        for (final (x, top, name, hot) in const [
          (84.0, 116.0, '放进冷水', false),
          (244.0, 48.0, '放进热水', true),
        ]) {
          beaker(
            c,
            Rect.fromLTRB(x - 58, 132, x + 58, 206),
            142,
            water: hot ? cHotWater : cWater,
            edge: hot ? cHeat : cWaterEdge,
          );
          final bottle = RRect.fromLTRBR(
            x - 22,
            150,
            x + 22,
            200,
            const Radius.circular(8),
          );
          c.drawRRect(bottle, fill(cLiquid));
          c.drawRRect(bottle, line(cGlass, 1.8));
          c.drawRect(
            Rect.fromLTRB(x - 10, 138, x + 10, 152),
            fill(const Color(0xFF8D6E63)),
          );
          c.drawRect(Rect.fromLTRB(x - 4, 22, x + 4, 156), fill(Colors.white));
          c.drawRect(Rect.fromLTRB(x - 3, top, x + 3, 156), fill(cLiquid));
          c.drawLine(Offset(x - 4, 22), Offset(x - 4, 150), line(cGlass, 1.4));
          c.drawLine(Offset(x + 4, 22), Offset(x + 4, 150), line(cGlass, 1.4));
          arrow(
            c,
            Offset(x + 16, start),
            Offset(x + 16, top),
            hot ? cHeat : cCool,
            2.4,
          );
          label(c, name, x, 220, size: 14, bold: true);
        }
        dashed(
          c,
          const Offset(40, start),
          const Offset(290, start),
          line(cSoft, 1.2),
        );
        label(c, '原来的液面', 164, start - 10, color: cSoft);
      },
      note: '小瓶里装满带颜色的水，塞子上插一根细玻璃管。',
    );
  }
}
