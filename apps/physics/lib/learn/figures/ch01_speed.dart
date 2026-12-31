// 1.3 运动的快慢：赛道比快慢、小车沿标尺跑（带路程—时间图）、直线/曲线与匀速/变速、平均速度。
// 课本依据：人教版八年级上册物理第一章第 3 节（书内 p.20 起，核验表已核对）：
//  - 比快慢：相同时间比路程，相同路程比时间；速度 = 路程 ÷ 时间，v = s / t；
//  - 匀速直线运动：任意相等时间内路程相等；变速直线运动：相等时间内路程不相等；
//  - 变速运动用平均速度粗略描述：总路程 ÷ 总时间。
// 图中的路程、时间是举例；赛车用的三组数取自已有的 kSpeedCases，不另编。
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/lx_ui.dart' show LxButton, LxColors;

import '../learn_sim_ch01.dart' show kSpeedCases, speedCaseVerdict;
import 'ch01_fig_kit.dart';

const Color kRedCar = Color(0xFFD9534F);

// ───────── 赛道 ─────────

/// 按 (路程 m, 用时 s) 匀速跑，第 [t] 秒时跑到哪里；到终点就停。
double raceMetres((int, int) st, double t) =>
    st.$1 * (t / st.$2).clamp(0.0, 1.0);

double raceSeconds(int i) =>
    math.max(kSpeedCases[i].$2.$2, kSpeedCases[i].$3.$2).toDouble();

String raceReadout(int i, double t) {
  final c = kSpeedCases[i];
  String car(String n, (int, int) st) =>
      '$n${t >= st.$2 ? '用 ${st.$2} s 跑完 ${st.$1} m' : '跑到 ${figNum(raceMetres(st, t), 1)} m'}';
  return '第 ${figNum(t, 1)} s：${car('红车', c.$2)}；${car('蓝车', c.$3)}。';
}

class RaceFig extends StatefulWidget {
  /// [choose]：可以换三种比赛、先猜再看结果（第 2 屏）；否则只看「时间相同」一种。
  const RaceFig({super.key, this.choose = false});
  final bool choose;
  @override
  State<RaceFig> createState() => _RaceFigState();
}

class _RaceFigState extends State<RaceFig> {
  int _i = 0;
  bool _shown = false;

  @override
  Widget build(BuildContext context) {
    final total = raceSeconds(_i);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.choose)
          FigChips(
            id: 'race-case',
            labels: [for (final c in kSpeedCases) c.$1],
            selected: _i,
            onSelected: (i) => setState(() {
              _i = i;
              _shown = false;
            }),
          ),
        const SizedBox(height: 4),
        FigPlayer(
          key: ValueKey('race-$_i'),
          id: 'race',
          playLabel: '开跑',
          divisions: total.round() * 2,
          valueLabel: (p) => '${figNum(p * total, 1)} s',
          builder: (context, p) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FigCanvas(
                key: const Key('race-canvas'),
                label: '两条 0 到 100 米的赛道，红车在上，蓝车在下，同时从 0 米出发；小旗是各自的终点。',
                height: 172,
                painter: _RacePainter(_i, p * total),
              ),
              FigReadout(
                raceReadout(_i, p * total),
                key: const Key('race-readout'),
              ),
            ],
          ),
        ),
        if (widget.choose) ...[
          LxButton.secondary(
            key: const Key('race-show'),
            onPressed: () => setState(() => _shown = true),
            label: '看结果',
          ),
          if (_shown)
            FigReadout(speedCaseVerdict(_i), key: const Key('race-verdict')),
        ],
      ],
    );
  }
}

/// 0～[max] 的米尺，刻度每 [step] 一条；返回换算函数。
double Function(double) _metreScale(
  Canvas canvas,
  double left,
  double right,
  double y,
  double max,
  double step, {
  int labelEvery = 1,
}) {
  double x(double m) => left + (right - left) * m / max;
  canvas.drawRect(
    Rect.fromLTRB(left - 12, y, right + 14, y + 28),
    Paint()..color = kFigRuler,
  );
  final n = (max / step).round();
  for (var i = 0; i <= n; i++) {
    final m = i * step;
    final big = i % labelEvery == 0;
    canvas.drawLine(
      Offset(x(m), y),
      Offset(x(m), y + (big ? 10 : 6)),
      figStroke(kFigInk),
    );
    if (big) {
      figText(
        canvas,
        '${figNum(m)}${i == n ? ' m' : ''}',
        Offset(x(m), y + 11),
      );
    }
  }
  return x;
}

class _RacePainter extends CustomPainter {
  _RacePainter(this.i, this.t);
  final int i;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final c = kSpeedCases[i];
    // 左边留出一个车身，车头对着 0 m 起跑。
    const left = 40.0;
    final right = size.width - 20;
    double x(double m) => left + (right - left) * m / 100;
    figText(
      canvas,
      't = ${figNum(t, 1)} s',
      Offset(size.width, 0),
      align: 1,
      size: 16,
      bold: true,
    );
    for (final (k, st, color, name) in [
      (0, c.$2, kRedCar, '红车'),
      (1, c.$3, kFigBlue, '蓝车'),
    ]) {
      final y = 72.0 + k * 56;
      canvas.drawRect(
        Rect.fromLTRB(0, y - 30, size.width, y + 4),
        Paint()..color = kFigGround,
      );
      canvas.drawLine(
        Offset(0, y),
        Offset(size.width, y),
        figStroke(LxColors.textSecondary),
      );
      figDash(canvas, Offset(left, y - 30), Offset(left, y), kFigInk, 1);
      // 终点旗
      final fx = x(st.$1.toDouble());
      canvas.drawLine(Offset(fx, y - 30), Offset(fx, y), figStroke(kFigInk, 2));
      canvas.drawPath(
        Path()
          ..moveTo(fx, y - 30)
          ..lineTo(fx + 12, y - 25)
          ..lineTo(fx, y - 20)
          ..close(),
        Paint()..color = kFigInk,
      );
      figText(
        canvas,
        '$name：终点 ${st.$1} m',
        Offset(2, y - 46),
        align: -1,
        bold: true,
        color: color,
      );
      figCar(canvas, Offset(x(raceMetres(st, t)), y), color);
    }
    _metreScale(canvas, left, right, 138, 100, 10, labelEvery: 2);
  }

  @override
  bool shouldRepaint(_RacePainter o) => o.i != i || o.t != t;
}

// ───────── 小车沿标尺匀速跑 ─────────

/// 匀速：第 [t] 秒走到 v·t。
double uniformMetres(double s, double total, double t) => s * t / total;

String uniformReadout(double s, int total) {
  final v = s / total;
  final e = (v * 100 - (v * 100).round()).abs() < 1e-9 ? '=' : '≈';
  final kmh = v * 3.6;
  return 'v = s / t = ${figNum(s)} m ÷ $total s $e ${figNum(v)} m/s'
      '（$e ${figNum(kmh)} km/h）。';
}

/// 走 5 m：拖滑块改用时，看每秒走多远。
class UniformRunFig extends StatefulWidget {
  const UniformRunFig({super.key});
  @override
  State<UniformRunFig> createState() => _UniformRunFigState();
}

class _UniformRunFigState extends State<UniformRunFig> {
  int _t = 10;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      FigCanvas(
        key: const Key('uniform-canvas'),
        label: '小车沿 0 到 5 米的标尺匀速前进，圆点是每隔 1 秒记下的位置；下面是路程和时间的关系图，是一条斜直线。',
        height: 266,
        painter: _UniformPainter(5, _t),
      ),
      Slider(
        key: const Key('uniform-slider'),
        min: 1,
        max: 20,
        divisions: 19,
        value: _t.toDouble(),
        label: '走 5 m 用 $_t s',
        semanticFormatterCallback: (v) => '走 5 米用 ${v.round()} 秒',
        onChanged: (v) => setState(() => _t = v.round()),
      ),
      FigReadout(
        '走 5 m 用时 $_t s：${uniformReadout(5, _t)}',
        key: const Key('uniform-readout'),
      ),
    ],
  );
}

class _UniformPainter extends CustomPainter {
  _UniformPainter(this.s, this.t);
  final double s;
  final int t;

  @override
  void paint(Canvas canvas, Size size) {
    const left = 40.0;
    final right = size.width - 20;
    const road = 56.0;
    final x = _metreScale(canvas, left, right, road + 2, s, .5, labelEvery: 2);
    canvas.drawLine(
      const Offset(0, road),
      Offset(size.width, road),
      figStroke(kFigInk),
    );
    for (var i = 0; i <= t; i++) {
      canvas.drawCircle(
        Offset(x(uniformMetres(s, t.toDouble(), i.toDouble())), road - 28),
        3.5,
        Paint()..color = kFigOrange,
      );
    }
    figText(canvas, '圆点：每隔 1 s 的位置', Offset(size.width, 0), align: 1, size: 14);
    figCar(canvas, Offset(right, road), kFigBlue, w: 30);
    _StAxes(size, top: 108, bottom: 242, maxT: 20, stepT: 5, maxS: 5, stepS: 1)
      ..draw(canvas)
      ..polyline(canvas, [(0, 0), (t.toDouble(), s)], kFigBlue)
      ..guide(canvas, t.toDouble(), s);
  }

  @override
  bool shouldRepaint(_UniformPainter o) => o.t != t || o.s != s;
}

/// 路程—时间坐标轴。
class _StAxes {
  _StAxes(
    this.size, {
    required this.top,
    required this.bottom,
    required this.maxT,
    required this.stepT,
    required this.maxS,
    required this.stepS,
  });
  final Size size;
  final double top, bottom, maxT, stepT, maxS, stepS;
  double get _l => 40;
  double get _r => size.width - 34;
  Offset at(double t, double s) => Offset(
    _l + (_r - _l) * t / maxT,
    bottom - (bottom - top - 18) * s / maxS,
  );

  void draw(Canvas canvas) {
    for (var s = stepS; s <= maxS + 1e-9; s += stepS) {
      canvas.drawLine(at(0, s), at(maxT, s), figStroke(LxColors.outline, 1));
      figText(canvas, figNum(s), at(0, s).translate(-6, -8), align: 1);
    }
    for (var t = stepT; t <= maxT + 1e-9; t += stepT) {
      canvas.drawLine(at(t, 0), at(t, maxS), figStroke(LxColors.outline, 1));
      figText(canvas, figNum(t), at(t, 0).translate(0, 5));
    }
    figText(canvas, '0', at(0, 0).translate(-6, 4), align: 1);
    figArrow(canvas, at(0, 0), Offset(_l, top), kFigInk, 1.5);
    figArrow(canvas, at(0, 0), Offset(_r + 16, bottom), kFigInk, 1.5);
    figText(canvas, '路程 s/m', Offset(_l + 8, top - 6), align: -1);
    figText(canvas, 't/s', Offset(size.width, bottom + 5), align: 1);
  }

  void polyline(Canvas canvas, List<(double, double)> ps, Color c) {
    for (var i = 1; i < ps.length; i++) {
      canvas.drawLine(
        at(ps[i - 1].$1, ps[i - 1].$2),
        at(ps[i].$1, ps[i].$2),
        figStroke(c, 3)..strokeCap = StrokeCap.round,
      );
    }
  }

  void guide(Canvas canvas, double t, double s) {
    final p = at(t, s);
    figDash(canvas, p, at(t, 0), kFigOrange);
    figDash(canvas, p, at(0, s), kFigOrange);
    canvas.drawCircle(p, 5, Paint()..color = kFigOrange);
  }
}

// ───────── 小检查：4 s 走 8 m ─────────

class CheckRunFig extends StatelessWidget {
  const CheckRunFig({super.key});

  @override
  Widget build(BuildContext context) => FigPlayer(
    id: 'check-run',
    initial: 1,
    divisions: 4,
    valueLabel: (p) => '${figNum(p * 4)} s',
    builder: (context, p) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FigCanvas(
          key: const Key('check-run-canvas'),
          label: '小车沿 0 到 8 米的标尺前进，右上角显示所用的时间。',
          height: 96,
          painter: _CheckRunPainter(p * 4),
        ),
        FigReadout(
          '第 ${figNum(p * 4)} s：车头在 ${figNum(uniformMetres(8, 4, p * 4))} m 处。',
          key: const Key('check-run-readout'),
        ),
      ],
    ),
  );
}

class _CheckRunPainter extends CustomPainter {
  _CheckRunPainter(this.t);
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    figText(
      canvas,
      't = ${figNum(t)} s',
      Offset(size.width, 0),
      align: 1,
      size: 16,
      bold: true,
    );
    const road = 62.0;
    final x = _metreScale(canvas, 40, size.width - 20, road + 2, 8, 1);
    canvas.drawLine(
      const Offset(0, road),
      Offset(size.width, road),
      figStroke(kFigInk),
    );
    figCar(canvas, Offset(x(uniformMetres(8, 4, t)), road), kFigBlue);
  }

  @override
  bool shouldRepaint(_CheckRunPainter o) => o.t != t;
}

// ───────── 直线 / 曲线，匀速 / 变速 ─────────

/// 每隔 1 s 记一次位置：两条直线都是 5 s 走 50 m。
const List<int> kUniformMarks = [0, 10, 20, 30, 40, 50];
const List<int> kVaryingMarks = [0, 2, 8, 18, 32, 50];

List<int> stepLengths(List<int> marks) => [
  for (var i = 1; i < marks.length; i++) marks[i] - marks[i - 1],
];

String motionKindReadout(int i) => switch (i) {
  0 => '匀速直线运动：每 1 s 走的路程是 ${stepLengths(kUniformMarks).join('、')} m，总相等。',
  1 => '变速直线运动：每 1 s 走的路程是 ${stepLengths(kVaryingMarks).join('、')} m，不相等。',
  _ => '曲线运动：小车走过的轨迹是弯的。',
};

class MotionKindFig extends StatefulWidget {
  const MotionKindFig({super.key});
  @override
  State<MotionKindFig> createState() => _MotionKindFigState();
}

class _MotionKindFigState extends State<MotionKindFig> {
  int _i = 0;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      FigCanvas(
        key: const Key('motion-kind-canvas'),
        label:
            '三条轨迹，圆点是每隔 1 秒记下的位置：第一条直线上圆点间隔相等，'
            '第二条直线上圆点越来越稀，第三条是弯曲的轨迹。',
        height: 232,
        painter: _MotionKindPainter(_i),
      ),
      FigChips(
        id: 'motion-kind',
        labels: const ['匀速直线', '变速直线', '曲线'],
        selected: _i,
        onSelected: (i) => setState(() => _i = i),
      ),
      const SizedBox(height: 6),
      FigReadout(motionKindReadout(_i), key: const Key('motion-kind-readout')),
    ],
  );
}

class _MotionKindPainter extends CustomPainter {
  _MotionKindPainter(this.sel);
  final int sel;

  @override
  void paint(Canvas canvas, Size size) {
    const left = 14.0;
    final right = size.width - 20;
    double x(num m) => left + (right - left) * m / 50;
    for (var r = 0; r < 3; r++) {
      canvas.drawRRect(
        RRect.fromLTRBR(
          1,
          2 + r * 70,
          size.width - 1,
          r == 2 ? 230 : 68 + r * 70,
          const Radius.circular(8),
        ),
        r == sel
            ? (Paint()..color = kFigBlue.withValues(alpha: .10))
            : figStroke(LxColors.outline, 1),
      );
      figText(
        canvas,
        const ['匀速直线运动', '变速直线运动', '曲线运动'][r],
        Offset(8, 6 + r * 70),
        align: -1,
        bold: true,
        color: r == sel ? kFigBlue : kFigInk,
      );
    }
    for (final (r, marks) in [(0, kUniformMarks), (1, kVaryingMarks)]) {
      final y = 38.0 + r * 70;
      canvas.drawLine(
        Offset(x(0), y),
        Offset(x(50), y),
        figStroke(LxColors.textSecondary, 2),
      );
      for (var i = 0; i < marks.length; i++) {
        canvas.drawCircle(
          Offset(x(marks[i]), y),
          5,
          Paint()..color = kFigOrange,
        );
        if (i > 0) {
          final d = marks[i] - marks[i - 1];
          // 间隔太窄（2 m）写不下单位，只写数字。
          figText(
            canvas,
            d < 6 ? '$d' : '$d m',
            Offset((x(marks[i]) + x(marks[i - 1])) / 2, y + 9),
          );
        }
      }
    }
    final path = Path()
      ..moveTo(x(1), 212)
      ..cubicTo(x(14), 120, x(24), 150, x(28), 188)
      ..cubicTo(x(32), 226, x(42), 226, x(49), 162);
    canvas.drawPath(path, figStroke(LxColors.textSecondary, 2));
    final m = path.computeMetrics().first;
    for (var i = 0; i <= 5; i++) {
      final p = m.getTangentForOffset(m.length * i / 5)!.position;
      canvas.drawCircle(p, 5, Paint()..color = kFigOrange);
    }
  }

  @override
  bool shouldRepaint(_MotionKindPainter o) => o.sel != sel;
}

// ───────── 平均速度 ─────────

/// 一段变速路程（举例）：先快、再慢、再快，20 s 走完 100 m。
const List<(double, double)> kTrip = [(0, 0), (5, 40), (15, 50), (20, 100)];

/// 第 [t] 秒走过的路程（折线插值）。
double tripMetres(double t) {
  for (var i = 1; i < kTrip.length; i++) {
    final (t0, s0) = kTrip[i - 1];
    final (t1, s1) = kTrip[i];
    if (t <= t1) return s0 + (s1 - s0) * (t - t0) / (t1 - t0);
  }
  return kTrip.last.$2;
}

String tripReadout(double t) {
  final s = tripMetres(t);
  if (t <= 0) return '还没出发：路程 0 m。';
  final v = s / t;
  final e = (v * 100 - (v * 100).round()).abs() < 1e-9 ? '=' : '≈';
  return '${t >= 20 ? '全程' : '前 ${figNum(t)} s'}：走了 ${figNum(s)} m，'
      '平均速度 = ${figNum(s)} m ÷ ${figNum(t)} s $e ${figNum(v)} m/s。';
}

class AverageSpeedFig extends StatelessWidget {
  const AverageSpeedFig({super.key});

  @override
  Widget build(BuildContext context) => FigPlayer(
    id: 'average',
    initial: 1,
    divisions: 20,
    valueLabel: (p) => '${figNum(p * 20)} s',
    builder: (context, p) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FigCanvas(
          key: const Key('average-canvas'),
          label:
              '小车沿 0 到 100 米的路前进，时快时慢；下面是路程和时间的关系图，'
              '实线是实际走的情况，虚线表示用平均速度一直走。',
          height: 256,
          painter: _AveragePainter(p * 20),
        ),
        FigReadout(tripReadout(p * 20), key: const Key('average-readout')),
      ],
    ),
  );
}

class _AveragePainter extends CustomPainter {
  _AveragePainter(this.t);
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    const road = 30.0;
    final s = tripMetres(t);
    final x = _metreScale(
      canvas,
      40,
      size.width - 20,
      road + 2,
      100,
      10,
      labelEvery: 2,
    );
    canvas.drawLine(
      const Offset(0, road),
      Offset(size.width, road),
      figStroke(kFigInk),
    );
    figCar(canvas, Offset(x(s), road), kFigBlue, w: 32);
    final ax =
        _StAxes(
            size,
            top: 82,
            bottom: 232,
            maxT: 20,
            stepT: 5,
            maxS: 100,
            stepS: 20,
          )
          ..draw(canvas)
          ..polyline(canvas, kTrip, kFigBlue);
    if (t > 0) {
      figDash(canvas, ax.at(0, 0), ax.at(t, s), kFigGreen, 2.5);
      ax.guide(canvas, t, s);
    }
    figText(
      canvas,
      '实线：实际',
      Offset(size.width - 2, 64),
      align: 1,
      bold: true,
      color: kFigBlue,
    );
    figText(
      canvas,
      '虚线：平均',
      Offset(size.width - 76, 64),
      align: 1,
      bold: true,
      color: kFigGreen,
    );
  }

  @override
  bool shouldRepaint(_AveragePainter o) => o.t != t;
}
