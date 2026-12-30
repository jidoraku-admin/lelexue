// 3.2 熔化和凝固：冰与蜡、加热装置、熔化图像、熔点标尺。
// 课本依据（人教版八上第三章第 2 节，p.64–68）：p.65–66 实验「固体熔化时温度的变化规律」，
//  记录温度并画图像；晶体熔化时温度不变、有熔点，非晶体温度不断上升、没有熔点；
//  p.67 表 3.2-1（标准大气压）：钨 3 410、铁 1 538、锡 232、海波 48、冰 0、水银 −39、酒精 −117；
//  p.67「想想议议」按凝固点选液体温度计。曲线数据与观测关 ch03-melting-observation.json 相同（示意）。
import 'package:material_ui/material_ui.dart';

import 'ch03_draw.dart';

/// 每分钟的温度（℃），下标即分钟。
const List<int> kHypoCurve = [30, 36, 42, 48, 48, 48, 48, 54, 60, 66, 72];
const List<int> kWaxCurve = [30, 34, 38, 42, 46, 50, 54, 58, 62, 66, 70];
const int kHypoMeltPoint = 48;

String hypoState(int m) {
  if (kHypoCurve[m] < kHypoMeltPoint) return '固态';
  if (kHypoCurve[m] > kHypoMeltPoint) return '液态';
  final first = kHypoCurve.indexOf(kHypoMeltPoint);
  final last = kHypoCurve.lastIndexOf(kHypoMeltPoint);
  if (m == first) return '开始熔化';
  if (m == last) return '刚好化完';
  return '正在熔化，温度不变';
}

String meltLine(int m) =>
    '第 $m 分钟：海波 ${kHypoCurve[m]} ℃，${hypoState(m)}；'
    '石蜡 ${kWaxCurve[m]} ℃，温度一直上升。';

/// 温度—时间图的坐标换算。
class CurveFrame {
  const CurveFrame(this.plot, this.tMin, this.tMax, this.minutes);
  final Rect plot;
  final int tMin, tMax, minutes;

  Offset at(num minute, num temp) => Offset(
    scaleX(minute, 0, minutes, plot.left, plot.right),
    scaleY(temp, tMin, tMax, plot.bottom, plot.top),
  );

  void axes(Canvas c) {
    final grid = line(const Color(0xFFE3E8F3), 1);
    for (var v = tMin; v <= tMax; v += 10) {
      final a = at(0, v);
      c.drawLine(a, Offset(plot.right, a.dy), grid);
      label(c, '$v', plot.left - 4, a.dy, ax: 1);
    }
    for (var m = 0; m <= minutes; m += 2) {
      final a = at(m, tMin);
      c.drawLine(a, Offset(a.dx, plot.top), grid);
      label(c, '$m', a.dx, plot.bottom + 10);
    }
    arrow(c, plot.bottomLeft, plot.topLeft - const Offset(0, 12), cInk, 1.4);
    arrow(
      c,
      plot.bottomLeft,
      plot.bottomRight + const Offset(12, 0),
      cInk,
      1.4,
    );
    label(c, '温度/℃', plot.left + 6, plot.top - 12, ax: 0);
    label(c, '时间/min', plot.right + 8, plot.bottom + 26, ax: 1);
  }

  /// 淡线画全程，实线画到第 [upTo] 分钟，末端一个点。
  void curve(Canvas c, List<int> temps, int upTo, Color color) {
    final all = Path();
    final done = Path();
    for (var m = 0; m < temps.length; m++) {
      final p = at(m, temps[m]);
      m == 0 ? all.moveTo(p.dx, p.dy) : all.lineTo(p.dx, p.dy);
      if (m <= upTo) {
        m == 0 ? done.moveTo(p.dx, p.dy) : done.lineTo(p.dx, p.dy);
      }
    }
    c.drawPath(all, line(color.withValues(alpha: 0.3), 2));
    c.drawPath(done, line(color, 3));
    for (var m = 0; m <= upTo; m++) {
      c.drawCircle(at(m, temps[m]), 2.6, fill(color));
    }
    final e = at(upTo, temps[upTo]);
    c.drawCircle(e, 6, fill(Colors.white));
    c.drawCircle(e, 6, line(color, 3));
  }
}

const CurveFrame kHypoFrame = CurveFrame(
  Rect.fromLTRB(30, 58, 150, 218),
  30,
  80,
  10,
);
const CurveFrame kWaxFrame = CurveFrame(
  Rect.fromLTRB(190, 58, 308, 218),
  30,
  80,
  10,
);

class Ch03MeltCurvesFigure extends StatefulWidget {
  const Ch03MeltCurvesFigure({super.key, this.initial = 5});
  final int initial;

  @override
  State<Ch03MeltCurvesFigure> createState() => _Ch03MeltCurvesFigureState();
}

class _Ch03MeltCurvesFigureState extends State<Ch03MeltCurvesFigure> {
  late double _m = widget.initial.toDouble();

  @override
  Widget build(BuildContext context) {
    final m = _m.round();
    return FigureFrame(
      height: 254,
      canvasKey: const Key('ch03-curve-canvas'),
      token: m,
      semantics: '两张温度随时间变化的图：海波升到 48 摄氏度后有一段水平线，熔化完再上升；石蜡的线一直上升，没有水平段',
      draw: (c) {
        for (final (f, temps, name, col) in const [
          (kHypoFrame, kHypoCurve, '海波（晶体）', cCool),
          (kWaxFrame, kWaxCurve, '石蜡（非晶体）', cHeat),
        ]) {
          label(
            c,
            name,
            f.plot.center.dx,
            16,
            size: 14,
            bold: true,
            color: col,
          );
          f.axes(c);
          f.curve(c, temps, m, col);
        }
        final a = kHypoFrame.at(4.5, kHypoMeltPoint);
        label(c, '熔点 48', a.dx + 4, a.dy + 14, color: cCool, bold: true);
      },
      controls: [
        Slider(
          key: const Key('ch03-curve-slider'),
          min: 0,
          max: 10,
          divisions: 10,
          value: _m,
          label: '第 $m 分钟',
          semanticFormatterCallback: (v) => '第 ${v.round()} 分钟',
          onChanged: (v) => setState(() => _m = v),
        ),
      ],
      readout: meltLine(m),
      readoutKey: const Key('ch03-curve-readout'),
      note: '拖动滑块看加热到第几分钟。图里的温度是示意数据。',
    );
  }
}

/// 3.2#0：冰一边化一边还是硬块；蜡先变软再流下来。
const List<String> kIceWaxStages = ['刚开始', '过一会儿', '快化完'];
String iceWaxLine(int s) => switch (s) {
  0 => '冰块和蜡烛都是固态。',
  1 => '冰块变小、旁边有了水，剩下的冰还是硬的；蜡烛上端变软，蜡油往下流。',
  _ => '冰块快化完了；蜡烛变短，流下来的蜡油又变硬，堆在底下。',
};

class Ch03IceWaxFigure extends StatefulWidget {
  const Ch03IceWaxFigure({super.key});

  @override
  State<Ch03IceWaxFigure> createState() => _Ch03IceWaxFigureState();
}

class _Ch03IceWaxFigureState extends State<Ch03IceWaxFigure> {
  int _s = 1;

  void _dish(Canvas c, double x) {
    final p = Path()
      ..moveTo(x - 68, 178)
      ..lineTo(x + 68, 178)
      ..quadraticBezierTo(x + 56, 194, x + 40, 194)
      ..lineTo(x - 40, 194)
      ..quadraticBezierTo(x - 56, 194, x - 68, 178);
    c.drawPath(p, fill(const Color(0xFFEEF2FA)));
    c.drawPath(p, line(cGlass, 1.6));
  }

  @override
  Widget build(BuildContext context) {
    final s = _s;
    return FigureFrame(
      height: 236,
      canvasKey: const Key('ch03-icewax-canvas'),
      token: s,
      semantics: '左边盘子里的冰块慢慢变成水，右边燃着的蜡烛上端变软，蜡油流下来',
      draw: (c) {
        _dish(c, 84);
        _dish(c, 244);
        // 冰：水面变宽，方块按比例缩小，棱角还在。
        final side = const [84.0, 60.0, 30.0][s];
        final pool = const [0.0, 46.0, 60.0][s];
        if (pool > 0) {
          final r = Rect.fromCenter(
            center: const Offset(84, 177),
            width: pool * 2,
            height: 14,
          );
          c.drawOval(r, fill(cWater));
          c.drawOval(r, line(cWaterEdge, 1.4));
        }
        final d = side * 0.22;
        final l = 84 - side / 2 - d / 2, b = 178.0, t = b - side;
        final front = Path()..addRect(Rect.fromLTRB(l, t, l + side, b));
        final top = Path()
          ..moveTo(l, t)
          ..lineTo(l + d, t - d)
          ..lineTo(l + side + d, t - d)
          ..lineTo(l + side, t)
          ..close();
        final right = Path()
          ..moveTo(l + side, t)
          ..lineTo(l + side + d, t - d)
          ..lineTo(l + side + d, b - d)
          ..lineTo(l + side, b)
          ..close();
        c.drawPath(front, fill(cIce));
        c.drawPath(top, fill(const Color(0xFFF5FBFF)));
        c.drawPath(right, fill(const Color(0xFFC9E6F7)));
        for (final p in [front, top, right]) {
          c.drawPath(p, line(cWaterEdge, 1.6));
        }
        c.drawLine(
          Offset(l + side * .2, t + side * .3),
          Offset(l + side * .4, t + side * .15),
          line(Colors.white, 3),
        );
        label(c, s == 0 ? '冰' : '冰和水', 84, 214, size: 15, bold: true);
        // 蜡烛
        const wax = Color(0xFFFFE3B0), waxEdge = Color(0xFFB98532);
        final h = const [112.0, 92.0, 58.0][s];
        const x = 244.0;
        final ty = 178 - h;
        if (s == 2) {
          final heap = Path()
            ..moveTo(x - 40, 178)
            ..quadraticBezierTo(x - 26, 158, x, 160)
            ..quadraticBezierTo(x + 28, 158, x + 42, 178)
            ..close();
          c.drawPath(heap, fill(wax));
          c.drawPath(heap, line(waxEdge, 1.5));
        }
        final body = Path()
          ..moveTo(x - 17, 178)
          ..lineTo(x - 17, ty + (s == 0 ? 0 : 6));
        if (s == 0) {
          body.lineTo(x + 17, ty);
        } else {
          body
            ..quadraticBezierTo(x - 15, ty - 4, x - 8, ty + 4)
            ..quadraticBezierTo(x, ty + 9, x + 8, ty + 4)
            ..quadraticBezierTo(x + 15, ty - 4, x + 17, ty + 6);
        }
        body
          ..lineTo(x + 17, 178)
          ..close();
        c.drawPath(body, fill(wax));
        c.drawPath(body, line(waxEdge, 1.6));
        if (s > 0) {
          for (final (dx, len) in [(-17.0, h * .55), (13.0, h * .38)]) {
            final r = RRect.fromLTRBR(
              x + dx - 3,
              ty + 4,
              x + dx + 6,
              ty + 4 + len,
              const Radius.circular(5),
            );
            c.drawRRect(r, fill(const Color(0xFFFFEFCF)));
            c.drawRRect(r, line(waxEdge, 1.2));
          }
        }
        c.drawLine(
          Offset(x, ty + (s == 0 ? 0 : 6)),
          Offset(x, ty - 10),
          line(cInk, 2),
        );
        for (final (k, col) in const [
          (1.0, Color(0xFFFF9A3D)),
          (0.5, Color(0xFFFFE08A)),
        ]) {
          final fb = ty - 6;
          c.drawPath(
            Path()
              ..moveTo(x, fb - 30 * k)
              ..quadraticBezierTo(x + 15 * k, fb - 6 * k, x, fb)
              ..quadraticBezierTo(x - 15 * k, fb - 6 * k, x, fb - 30 * k),
            fill(col),
          );
        }
        label(c, '蜡烛', x, 214, size: 15, bold: true);
      },
      controls: [
        figChips(
          keyPrefix: 'ch03-icewax',
          labels: kIceWaxStages,
          selected: s,
          onSelected: (i) => setState(() => _s = i),
        ),
      ],
      readout: iceWaxLine(s),
      readoutKey: const Key('ch03-icewax-readout'),
    );
  }
}

/// 3.2#1、#4：熔化实验的加热装置（隔水加热，温度计插在试管里）。不写读数，不透露答案。
class Ch03MeltSetupFigure extends StatelessWidget {
  const Ch03MeltSetupFigure({super.key, this.content = '碎冰（或碎蜡）'});
  final String content;

  @override
  Widget build(BuildContext context) {
    return FigureFrame(
      height: 300,
      canvasKey: const Key('ch03-setup-canvas'),
      token: content,
      semantics: '熔化实验装置：酒精灯给烧杯里的水加热，试管放在水里，试管中装着$content，温度计插在里面',
      draw: (c) {
        const x = 130.0;
        beaker(c, const Rect.fromLTRB(68, 104, 192, 206), 124);
        // 三脚架
        c.drawLine(
          const Offset(52, 209),
          const Offset(208, 209),
          line(cSoft, 4),
        );
        c.drawLine(
          const Offset(62, 210),
          const Offset(50, 282),
          line(cSoft, 3),
        );
        c.drawLine(
          const Offset(198, 210),
          const Offset(210, 282),
          line(cSoft, 3),
        );
        c.drawLine(
          const Offset(36, 283),
          const Offset(224, 283),
          line(cSoft, 2),
        );
        lamp(c, x, 228);
        // 试管
        final tube = Path()
          ..moveTo(x - 20, 74)
          ..lineTo(x - 20, 174)
          ..arcToPoint(
            const Offset(x + 20, 174),
            radius: const Radius.circular(20),
            clockwise: false,
          )
          ..lineTo(x + 20, 74);
        c.drawPath(tube, fill(Colors.white));
        c.save();
        c.clipPath(tube);
        // 冰已经化了一部分时，才有水。
        if (content.contains('水')) {
          c.drawRect(
            const Rect.fromLTRB(x - 20, 150, x + 20, 196),
            fill(cWater),
          );
        }
        for (var i = 0; i < 12; i++) {
          final o = Offset(x - 14 + (i % 3) * 14, 141 + (i ~/ 3) * 13);
          c.save();
          c.translate(o.dx, o.dy);
          c.rotate(i * 0.7);
          const r = Rect.fromLTWH(-5, -5, 10, 10);
          c.drawRect(r, fill(cIce));
          c.drawRect(r, line(cWaterEdge, 1));
          c.restore();
        }
        c.restore();
        thermometer(
          c,
          x: x,
          yMin: 146,
          yMax: 34,
          min: 0,
          max: 50,
          step: 5,
          value: 0,
          numbers: false,
        );
        // 遮住液柱读数处：本图只看装置，读数在下面的记录里看。
        c.drawPath(tube, line(cGlass, 2));
        c.drawLine(
          const Offset(x - 24, 74),
          const Offset(x - 20, 74),
          line(cGlass, 2),
        );
        c.drawLine(
          const Offset(x + 20, 74),
          const Offset(x + 24, 74),
          line(cGlass, 2),
        );
        for (final (y, to, s) in [
          (44.0, x + 16, '温度计'),
          (88.0, x + 20, '试管'),
          (134.0, 190.0, '热水（隔水加热）'),
          (168.0, x + 14, content),
          (252.0, x + 14, '酒精灯'),
        ]) {
          c.drawLine(Offset(to, y), Offset(222, y), line(cCool, 1));
          label(c, s, 226, y, ax: 0, maxWidth: 100);
        }
      },
    );
  }
}

/// 熔点表（标准大气压，℃），p.67 表 3.2-1 中的几种。
const List<(String, int)> kMetalMelt = [('钨', 3410), ('铁', 1538), ('锡', 232)];
const List<(String, int)> kLowMelt = [
  ('海波', 48),
  ('冰', 0),
  ('水银', -39),
  ('酒精', -117),
];

/// 温度 t 时这种晶体的状态（t 低于熔点为固态，高于熔点为液态；等于熔点时可以固液共存）。
String stateAt(int t, int meltPoint) =>
    t < meltPoint ? '是固态' : (t > meltPoint ? '是液态' : '正好在熔点上');

String meltPointLine(int t) =>
    '${_n(t)} ℃ 时：${[for (final (s, m) in kLowMelt) '$s${stateAt(t, m)}'].join('，')}。';

String _n(int v) => '$v'.replaceAll('-', '−');

const int kRulerMin = -120, kRulerMax = 60;
double meltRulerY(num t) => scaleY(t, kRulerMin, kRulerMax, 268, 28);

class Ch03MeltingPointsFigure extends StatefulWidget {
  const Ch03MeltingPointsFigure({super.key});

  @override
  State<Ch03MeltingPointsFigure> createState() =>
      _Ch03MeltingPointsFigureState();
}

class _Ch03MeltingPointsFigureState extends State<Ch03MeltingPointsFigure> {
  double _t = -50;

  @override
  Widget build(BuildContext context) {
    final t = _t.round();
    return FigureFrame(
      height: 292,
      canvasKey: const Key('ch03-mp-canvas'),
      token: t,
      semantics: '熔点标尺：酒精零下 117、水银零下 39、冰 0、海波 48 摄氏度；金属的熔点高得多，锡 232、铁 1538、钨 3410 摄氏度',
      draw: (c) {
        const x = 46.0;
        label(c, '温度/℃', 12, 12, ax: 0, color: cSoft);
        c.drawLine(
          Offset(x, meltRulerY(kRulerMin)),
          Offset(x, meltRulerY(kRulerMax)),
          line(cInk, 1.6),
        );
        for (var v = kRulerMin; v <= kRulerMax; v += 10) {
          final big = v % 20 == 0;
          c.drawLine(
            Offset(x, meltRulerY(v)),
            Offset(x - (big ? 8 : 5), meltRulerY(v)),
            line(cInk, 1),
          );
          if (big) label(c, _n(v), x - 11, meltRulerY(v), ax: 1);
        }
        for (final (s, m) in kLowMelt) {
          final y = meltRulerY(m);
          c.drawCircle(Offset(x, y), 4.5, fill(cCool));
          c.drawLine(Offset(x, y), Offset(x + 16, y), line(cCool, 1.6));
          label(
            c,
            '$s ${_n(m)}',
            x + 20,
            y,
            ax: 0,
            size: 14,
            bold: true,
            color: cCool,
          );
        }
        final ty = meltRulerY(t);
        c.drawLine(Offset(x - 6, ty), Offset(156, ty), line(cHeat, 2.4));
        c.drawPath(
          Path()
            ..moveTo(152, ty)
            ..lineTo(160, ty - 6)
            ..lineTo(160, ty + 6)
            ..close(),
          fill(cHeat),
        );
        c.drawLine(
          const Offset(176, 20),
          const Offset(176, 276),
          line(const Color(0xFFDCE2F0), 1),
        );
        // 金属：另一把从 0 起的长条，长度与熔点成正比。
        label(c, '金属的熔点高得多', 252, 24, bold: true);
        label(c, '（条长与熔点成正比）', 252, 42, color: cSoft);
        for (var i = 0; i < kMetalMelt.length; i++) {
          final (s, m) = kMetalMelt[i];
          final y = 76.0 + i * 62;
          label(c, '$s  $m ℃', 188, y, ax: 0, size: 14, bold: true);
          c.drawRect(
            Rect.fromLTRB(188, y + 12, scaleX(m, 0, 3410, 188, 316), y + 28),
            fill(cHeat),
          );
        }
      },
      controls: [
        Slider(
          key: const Key('ch03-mp-slider'),
          min: kRulerMin.toDouble(),
          max: kRulerMax.toDouble(),
          divisions: kRulerMax - kRulerMin,
          value: _t,
          label: '${_n(t)} ℃',
          semanticFormatterCallback: (v) => '${v.round()} 摄氏度',
          onChanged: (v) => setState(() => _t = v),
        ),
      ],
      readout: meltPointLine(t),
      readoutKey: const Key('ch03-mp-readout'),
      note: '拖动橙色线。低于熔点（凝固点）是固态，高于熔点就熔化成液态。数据为标准大气压下的熔点。',
    );
  }
}
