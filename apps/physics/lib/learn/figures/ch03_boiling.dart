// 3.3 汽化和液化：沸腾前后的气泡、沸腾后继续加热、蒸发与沸腾、撤火。
// 课本依据（人教版八上第三章第 3 节，p.70–74）：p.70–72 实验「探究水沸腾时温度变化的特点」，
//  沸腾前气泡少、上升时变小，沸腾时大量气泡上升、变大，到水面破裂；沸腾时温度不变，要持续吸热；
//  p.72 标准大气压下水的沸点 100 ℃；p.73 蒸发在任何温度下、只在液体表面发生。
// 曲线数据与观测关 ch03-boiling-observation.json 相同（示意）。
import 'package:material_ui/material_ui.dart';

import 'ch03_draw.dart';
import 'ch03_melting.dart' show CurveFrame;

const List<int> kBoilCurve = [60, 68, 76, 84, 92, 100, 100, 100, 100, 100, 100];
const int kBoilPoint = 100;

bool isBoiling(int m) => kBoilCurve[m] >= kBoilPoint;

String boilLine(int m) => isBoiling(m)
    ? '第 $m 分钟：$kBoilPoint ℃，正在沸腾。还在加热、持续吸热，温度不变。'
    : '第 $m 分钟：${kBoilCurve[m]} ℃，还没沸腾，温度在升高。';

/// 气泡半径随高度的变化：h 从 0（杯底）到 1（水面）。沸腾前越升越小，沸腾时越升越大。
double bubbleRadius(double h, {required bool boiling}) =>
    boiling ? 2.5 + 6 * h : 4.2 * (1 - h) + 0.8;

void _bubbles(Canvas c, Rect water, {required bool boiling}) {
  const b = [
    (.14, .06),
    (.34, .16),
    (.55, .05),
    (.78, .14),
    (.9, .3),
    (.22, .36),
    (.62, .34),
    (.44, .5),
    (.8, .56),
    (.16, .64),
    (.6, .72),
    (.36, .82),
    (.84, .86),
    (.12, .9),
  ];
  const a = [
    (.16, .05),
    (.4, .04),
    (.64, .05),
    (.86, .04),
    (.28, .3),
    (.74, .28),
    (.5, .52),
  ];
  for (final (fx, h) in boiling ? b : a) {
    final r = bubbleRadius(h, boiling: boiling);
    final o = Offset(
      water.left + water.width * fx,
      water.bottom - 6 - (water.height - 12) * h,
    );
    c.drawCircle(o, r, fill(Colors.white.withValues(alpha: .85)));
    c.drawCircle(o, r, line(cWaterEdge, 1.3));
  }
  if (boiling) {
    for (final fx in const [.24, .5, .76]) {
      final x = water.left + water.width * fx;
      c.drawArc(
        Rect.fromCircle(center: Offset(x, water.top), radius: 9),
        3.14,
        3.14,
        false,
        line(cWaterEdge, 1.6),
      );
    }
  }
}

void _stand(Canvas c, double x, double y, double w, double floor) {
  c.drawLine(Offset(x - w, y), Offset(x + w, y), line(cSoft, 4));
  c.drawLine(Offset(x - w + 6, y), Offset(x - w, floor), line(cSoft, 3));
  c.drawLine(Offset(x + w - 6, y), Offset(x + w, floor), line(cSoft, 3));
}

/// 3.3#0：刚冒小泡与沸腾时的气泡对比。
class Ch03BoilBubblesFigure extends StatelessWidget {
  const Ch03BoilBubblesFigure({super.key});

  @override
  Widget build(BuildContext context) {
    return FigureFrame(
      height: 262,
      canvasKey: const Key('ch03-bubble-canvas'),
      token: 0,
      semantics: '左边水还没沸腾，气泡少，上升时越来越小；右边水沸腾了，大量气泡越升越大，到水面破裂',
      draw: (c) {
        for (final (x, boil) in const [(84.0, false), (244.0, true)]) {
          label(c, boil ? '沸腾时' : '刚冒小泡', x, 18, size: 15, bold: true);
          final r = Rect.fromLTRB(x - 58, 42, x + 58, 164);
          beaker(c, r, 62);
          _bubbles(
            c,
            Rect.fromLTRB(r.left + 4, 62, r.right - 4, 162),
            boiling: boil,
          );
          _stand(c, x, 167, 62, 236);
          lamp(c, x, 180);
          label(c, boil ? '气泡越升越大' : '气泡越升越小', x, 248);
        }
      },
    );
  }
}

const CurveFrame kBoilFrame = CurveFrame(
  Rect.fromLTRB(178, 58, 308, 226),
  50,
  110,
  10,
);
const double kBoilThermoYMin = 184, kBoilThermoYMax = 30;

/// 3.3#2：烧水全过程，沸腾后继续加热温度不变。
class Ch03BoilHoldFigure extends StatefulWidget {
  const Ch03BoilHoldFigure({super.key, this.initial = 7});
  final int initial;

  @override
  State<Ch03BoilHoldFigure> createState() => _Ch03BoilHoldFigureState();
}

class _Ch03BoilHoldFigureState extends State<Ch03BoilHoldFigure> {
  late double _m = widget.initial.toDouble();

  @override
  Widget build(BuildContext context) {
    final m = _m.round();
    return FigureFrame(
      height: 320,
      canvasKey: const Key('ch03-boil-canvas'),
      token: m,
      semantics: '酒精灯给烧杯里的水加热，温度计插在水中；旁边的图上，水温升到 100 摄氏度后变成水平线',
      draw: (c) {
        const x = 72.0;
        final boil = isBoiling(m);
        const r = Rect.fromLTRB(12, 142, 132, 228);
        beaker(c, r, 160);
        _bubbles(c, const Rect.fromLTRB(16, 160, 128, 226), boiling: boil);
        thermometer(
          c,
          x: x - 6,
          yMin: kBoilThermoYMin,
          yMax: kBoilThermoYMax,
          min: 50,
          max: 110,
          value: kBoilCurve[m].toDouble(),
        );
        label(c, '℃', x + 20, 3, ay: 0);
        _stand(c, x, 231, 62, 304);
        lamp(c, x, 246);
        label(c, '水的温度变化', 243, 18, size: 14, bold: true);
        kBoilFrame.axes(c);
        dashed(
          c,
          kBoilFrame.at(0, 100),
          kBoilFrame.at(10, 100),
          line(cHeat, 1.2),
        );
        kBoilFrame.curve(c, kBoilCurve, m, cCool);
        label(c, '沸点 100 ℃', 277, 92, bold: true, color: cHeat, ay: 0);
        label(
          c,
          boil ? '正在沸腾' : '还没沸腾',
          243,
          284,
          size: 15,
          bold: true,
          color: boil ? cHeat : cSoft,
        );
      },
      controls: [
        Slider(
          key: const Key('ch03-boil-slider'),
          min: 0,
          max: 10,
          divisions: 10,
          value: _m,
          label: '第 $m 分钟',
          semanticFormatterCallback: (v) => '加热到第 ${v.round()} 分钟',
          onChanged: (v) => setState(() => _m = v),
        ),
      ],
      readout: boilLine(m),
      readoutKey: const Key('ch03-boil-readout'),
      note: '标准大气压下。加热过程的温度是示意数据。',
    );
  }
}

/// 3.3#3、#5：蒸发只在表面；沸腾在内部和表面同时发生。
class Ch03EvapBoilFigure extends StatelessWidget {
  const Ch03EvapBoilFigure({super.key});

  @override
  Widget build(BuildContext context) {
    return FigureFrame(
      height: 282,
      canvasKey: const Key('ch03-evap-canvas'),
      token: 0,
      semantics: '左边是蒸发，只有水面有水蒸气跑出，水里没有气泡；右边是沸腾，水里满是气泡，水面也在汽化',
      draw: (c) {
        for (final (x, boil) in const [(84.0, false), (244.0, true)]) {
          label(
            c,
            boil ? '沸腾' : '蒸发',
            x,
            18,
            size: 16,
            bold: true,
            color: boil ? cHeat : cCool,
          );
          final r = Rect.fromLTRB(x - 54, 84, x + 54, 164);
          beaker(c, r, 100);
          if (boil) {
            _bubbles(
              c,
              Rect.fromLTRB(r.left + 4, 100, r.right - 4, 162),
              boiling: true,
            );
            _stand(c, x, 167, 58, 226);
            lamp(c, x, 178);
          } else {
            c.drawLine(
              Offset(x - 66, 167),
              Offset(x + 66, 167),
              line(cSoft, 4),
            );
            label(c, '不加热也能蒸发', x, 184, color: cSoft);
          }
          for (final dx
              in boil
                  ? const [-36.0, -12.0, 12.0, 36.0]
                  : const [-26.0, 26.0]) {
            wavyUp(c, x + dx, 88, boil ? 42 : 56, boil ? cHeat : cCool);
          }
        }
        label(c, '只在表面\n任何温度，缓慢', 84, 256);
        label(c, '内部和表面同时\n达到沸点，剧烈', 244, 256);
      },
      note: '弯箭头表示看不见的水蒸气往上跑。',
    );
  }
}

/// 3.3#4 检查屏：沸腾的水，把火撤走（右边不画结果，留给学生答）。
class Ch03BoilOffFigure extends StatelessWidget {
  const Ch03BoilOffFigure({super.key});

  @override
  Widget build(BuildContext context) {
    return FigureFrame(
      height: 252,
      canvasKey: const Key('ch03-boiloff-canvas'),
      token: 0,
      semantics: '左边酒精灯加热，水正在沸腾；右边把酒精灯移走，水会怎样，打着问号',
      draw: (c) {
        for (final (x, on) in const [(70.0, true), (204.0, false)]) {
          label(c, on ? '正在沸腾' : '撤掉火以后', x, 18, size: 15, bold: true);
          final r = Rect.fromLTRB(x - 50, 42, x + 50, 154);
          beaker(c, r, 62);
          if (on) {
            _bubbles(
              c,
              Rect.fromLTRB(r.left + 4, 62, r.right - 4, 152),
              boiling: true,
            );
            lamp(c, x, 172);
          } else {
            label(c, '？', x, 108, size: 44, bold: true, color: cCool);
          }
          _stand(c, x, 157, 54, 230);
        }
        lamp(c, 292, 172, lit: false);
        arrow(c, const Offset(206, 204), const Offset(250, 204), cHeat, 2.5);
      },
    );
  }
}
