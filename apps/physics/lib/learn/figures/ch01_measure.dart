// 1.1 长度和时间的测量：分度值、视线、单位换算、钟面与电子秒表、多次测量取平均。
// 课本依据：人教版八年级上册物理第一章第 1 节（书内 p.11 起，核验表
// docs/data/physics-g8a-ch01-knowledge-check.md）：
//  - 使用刻度尺前先看零刻线、量程（测量范围）、分度值；读数时视线正对刻线；
//  - 1 m = 10 dm = 100 cm = 1000 mm；1 h = 60 min，1 min = 60 s；
//  - 误差：多次测量求平均值可以减小误差。
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/lx_ui.dart' show LxColors;

import 'ch01_fig_kit.dart';

// ───────── 分度值 ─────────

/// 可选的分度值（mm）：都能整除 1 cm，整厘米处一定有刻线。
const List<int> kDivisionsMm = [1, 2, 5, 10];

/// 10 cm 尺上全部刻线的位置（mm），含零刻线与 10 cm 刻线。
List<int> rulerTicksMm(int divisionMm) => [
  for (var mm = 0; mm <= 100; mm += divisionMm) mm,
];

int rulerCells(int divisionMm) => 100 ~/ divisionMm;

String rulerScaleReadout(int divisionMm) =>
    '最小一格代表 $divisionMm mm，这把尺的分度值就是 $divisionMm mm；'
    '量程 0～10 cm，一共 ${rulerCells(divisionMm)} 格。';

class RulerScaleFig extends StatefulWidget {
  const RulerScaleFig({super.key});
  @override
  State<RulerScaleFig> createState() => _RulerScaleFigState();
}

class _RulerScaleFigState extends State<RulerScaleFig> {
  int _i = 0;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      FigCanvas(
        key: const Key('ruler-scale-canvas'),
        label: '一把 0 到 10 厘米的刻度尺，标出零刻线和量程；下面放大看 0 到 1 厘米，标出最小一格。',
        height: 190,
        painter: _RulerScalePainter(kDivisionsMm[_i]),
      ),
      Slider(
        key: const Key('ruler-scale-slider'),
        max: (kDivisionsMm.length - 1).toDouble(),
        divisions: kDivisionsMm.length - 1,
        value: _i.toDouble(),
        label: '分度值 ${kDivisionsMm[_i]} mm',
        semanticFormatterCallback: (v) => '分度值 ${kDivisionsMm[v.round()]} 毫米',
        onChanged: (v) => setState(() => _i = v.round()),
      ),
      FigReadout(
        rulerScaleReadout(kDivisionsMm[_i]),
        key: const Key('ruler-scale-readout'),
      ),
    ],
  );
}

double _tickLen(int mm) => mm % 10 == 0 ? 18 : (mm % 5 == 0 ? 13 : 8);

class _RulerScalePainter extends CustomPainter {
  _RulerScalePainter(this.div);
  final int div;

  @override
  void paint(Canvas canvas, Size size) {
    const pad = 14.0;
    final w = size.width - pad * 2;
    double x(num mm) => pad + w * mm / 100;
    // 量程括线
    const yb = 24.0;
    figArrow(canvas, Offset(x(50), yb), Offset(x(0), yb), kFigBlue, 1.5);
    figArrow(canvas, Offset(x(50), yb), Offset(x(100), yb), kFigBlue, 1.5);
    figText(
      canvas,
      '量程 0～10 cm',
      Offset(x(50), 4),
      color: kFigBlue,
      bold: true,
    );
    // 整把尺
    const top = 32.0;
    canvas.drawRect(
      Rect.fromLTRB(2, top, size.width - 2, top + 38),
      Paint()..color = kFigRuler,
    );
    for (final mm in rulerTicksMm(div)) {
      canvas.drawLine(
        Offset(x(mm), top),
        Offset(x(mm), top + _tickLen(mm)),
        figStroke(kFigInk, mm == 0 ? 2.5 : 1),
      );
    }
    for (var cm = 0; cm <= 10; cm++) {
      figText(canvas, '$cm', Offset(x(cm * 10), top + 20));
    }
    // 零刻线
    figArrow(
      canvas,
      Offset(x(0), top + 56),
      Offset(x(0), top + 40),
      kFigOrange,
      1.5,
    );
    figText(
      canvas,
      '零刻线',
      const Offset(2, top + 58),
      align: -1,
      color: LxColors.brandEdge,
      bold: true,
    );
    // 放大 0～1 cm
    const zt = 122.0;
    final zl = size.width * .3;
    final zw = size.width * .6;
    double zx(num mm) => zl + zw * mm / 10;
    canvas.drawRect(
      Rect.fromLTRB(zl - 10, zt, zl + zw + 16, zt + 48),
      Paint()..color = kFigRuler,
    );
    figDash(
      canvas,
      Offset(x(0) + 4, top + 38),
      Offset(zl, zt),
      LxColors.textSecondary,
      1,
    );
    figDash(
      canvas,
      Offset(x(10), top + 38),
      Offset(zl + zw, zt),
      LxColors.textSecondary,
      1,
    );
    canvas.drawRect(
      Rect.fromLTRB(zx(0), zt, zx(div), zt + 28),
      Paint()..color = kFigBlue.withValues(alpha: .28),
    );
    for (final mm in rulerTicksMm(div).where((m) => m <= 10)) {
      canvas.drawLine(
        Offset(zx(mm), zt),
        Offset(zx(mm), zt + _tickLen(mm) * 1.5),
        figStroke(kFigInk, 1.5),
      );
    }
    figText(canvas, '0', Offset(zx(0), zt + 30));
    figText(canvas, '1 cm', Offset(zx(10), zt + 30));
    figText(
      canvas,
      '1 格 = $div mm',
      Offset(zx(div / 2), zt - 18),
      color: kFigBlue,
      bold: true,
      background: Colors.white,
    );
    figText(canvas, '放大看', const Offset(2, zt + 4), align: -1);
    figText(canvas, '0～1 cm', const Offset(2, zt + 22), align: -1);
  }

  @override
  bool shouldRepaint(_RulerScalePainter o) => o.div != div;
}

// ───────── 视线 ─────────

/// 木块右端真正对着的刻线（mm）。
const double kSightEdgeMm = 52;

/// 眼睛离尺面的高度、木块上缘离尺面的高度（图上长度，mm）。
const double kSightEyeH = 40;
const double kSightEdgeH = 12;

/// 眼睛在 [eyeMm] 处、经过木块右上角看下去，视线落在尺面的哪里（相似三角形）。
double sightHitMm(double eyeMm) =>
    kSightEdgeMm +
    (kSightEdgeMm - eyeMm) * kSightEdgeH / (kSightEyeH - kSightEdgeH);

String sightReadout(double eyeMm) {
  final hit = (sightHitMm(eyeMm) / 10).toStringAsFixed(1);
  final d = eyeMm - kSightEdgeMm;
  final how = d.abs() < .5
      ? '眼睛在木块右端的正上方，视线垂直于尺面'
      : '眼睛偏在${d < 0 ? '左' : '右'}边，斜着看';
  return '$how：视线落在 $hit cm 处。木块没有动过。';
}

class SightLineFig extends StatefulWidget {
  const SightLineFig({super.key});
  @override
  State<SightLineFig> createState() => _SightLineFigState();
}

class _SightLineFigState extends State<SightLineFig> {
  double _eye = 38;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      FigCanvas(
        key: const Key('sight-canvas'),
        label: '木块放在刻度尺上，一只眼睛从上方看木块的右端，虚线是视线，一直画到尺面。',
        height: 190,
        painter: _SightPainter(_eye),
      ),
      Slider(
        key: const Key('sight-slider'),
        min: 31,
        max: 73,
        divisions: 6,
        value: _eye,
        semanticFormatterCallback: (v) =>
            v == kSightEdgeMm ? '眼睛在正上方' : '眼睛偏${v < kSightEdgeMm ? '左' : '右'}',
        onChanged: (v) => setState(() => _eye = v),
      ),
      FigReadout(sightReadout(_eye), key: const Key('sight-readout')),
    ],
  );
}

class _SightPainter extends CustomPainter {
  _SightPainter(this.eye);
  final double eye;

  @override
  void paint(Canvas canvas, Size size) {
    // 局部放大：只画 2～8 cm 一段，1 mm 看得清。横竖同一比例，视线角度不失真。
    const pad = 14.0;
    final k = math.min((size.width - pad * 2) / 60, 3.2);
    final ox = (size.width - 60 * k) / 2;
    double x(double mm) => ox + (mm - 20) * k;
    final face = 14 + kSightEyeH * k;
    canvas.drawRect(
      Rect.fromLTRB(ox - 10, face, x(80) + 10, face + 40),
      Paint()..color = kFigRuler,
    );
    for (var mm = 20; mm <= 80; mm++) {
      canvas.drawLine(
        Offset(x(mm.toDouble()), face),
        Offset(x(mm.toDouble()), face + _tickLen(mm)),
        figStroke(kFigInk, 1),
      );
    }
    for (var cm = 2; cm <= 8; cm++) {
      figText(canvas, '$cm', Offset(x(cm * 10.0), face + 20));
    }
    figText(
      canvas,
      'cm',
      Offset(x(80) + 10, face + 20),
      align: -1,
      maxX: size.width,
    );
    // 木块（左边画到图外，表示左端对零刻线）
    final edge = Offset(x(kSightEdgeMm), face - kSightEdgeH * k);
    canvas.drawRect(
      Rect.fromLTRB(ox - 10, edge.dy, edge.dx, face),
      Paint()..color = const Color(0xFF8D6E63),
    );
    figText(
      canvas,
      '木块',
      Offset(x(30), edge.dy + 8),
      size: 14,
      color: Colors.white,
      bold: true,
    );
    // 视线
    final e = Offset(x(eye), 14);
    final hit = Offset(x(sightHitMm(eye)), face);
    canvas.drawLine(e, edge, figStroke(kFigBlue, 2));
    figDash(canvas, edge, hit, eye > kSightEdgeMm ? Colors.white : kFigBlue, 2);
    canvas.drawCircle(hit, 4, Paint()..color = kFigBlue);
    canvas.drawCircle(edge, 3, Paint()..color = kFigOrange);
    // 眼睛：杏仁形＋瞳孔
    final p = Path()
      ..moveTo(e.dx - 13, e.dy)
      ..quadraticBezierTo(e.dx, e.dy - 14, e.dx + 13, e.dy)
      ..quadraticBezierTo(e.dx, e.dy + 14, e.dx - 13, e.dy)
      ..close();
    canvas.drawPath(p, Paint()..color = Colors.white);
    canvas.drawPath(p, figStroke(kFigInk, 2));
    canvas.drawCircle(e, 4.5, Paint()..color = kFigInk);
    figText(
      canvas,
      '眼睛',
      Offset(e.dx + (eye <= kSightEdgeMm ? -18 : 18), 6),
      align: eye <= kSightEdgeMm ? 1 : -1,
    );
  }

  @override
  bool shouldRepaint(_SightPainter o) => o.eye != eye;
}

// ───────── 单位阶梯 ─────────

/// 1 m → 10 dm → 100 cm → 1000 mm：每次取一格放大，每格都再分成 10 份。
class UnitLadderFig extends StatelessWidget {
  const UnitLadderFig({super.key});

  @override
  Widget build(BuildContext context) => const FigCanvas(
    key: Key('unit-ladder-canvas'),
    label:
        '三条长条：1 米平均分成 10 份，每份 1 分米；取 1 分米放大，分成 10 份，每份 1 厘米；'
        '取 1 厘米放大，分成 10 份，每份 1 毫米。',
    height: 206,
    painter: _UnitLadderPainter(),
  );
}

class _UnitLadderPainter extends CustomPainter {
  const _UnitLadderPainter();

  @override
  void paint(Canvas canvas, Size size) {
    const rows = [
      ('1 m = 10 dm', '1 dm', kFigBlue),
      ('1 dm = 10 cm', '1 cm', kFigGreen),
      ('1 cm = 10 mm', '1 mm', LxColors.brandEdge),
    ];
    const pad = 4.0;
    final w = size.width - pad * 2;
    for (var r = 0; r < 3; r++) {
      final top = 20.0 + r * 70;
      final (title, cell, color) = rows[r];
      figText(
        canvas,
        title,
        Offset(size.width, top - 19),
        align: 1,
        size: 14,
        bold: true,
        color: color,
        background: Colors.white,
      );
      canvas.drawRect(
        Rect.fromLTWH(pad, top, w, 30),
        Paint()..color = kFigRuler,
      );
      canvas.drawRect(
        Rect.fromLTWH(pad, top, w / 10, 30),
        Paint()..color = color.withValues(alpha: .28),
      );
      for (var i = 0; i <= 10; i++) {
        final x = pad + w * i / 10;
        canvas.drawLine(Offset(x, top), Offset(x, top + 30), figStroke(color));
      }
      figText(canvas, cell, Offset(pad + w / 20, top + 8), size: 12);
      if (r < 2) {
        // 取第一格放大成下一条
        figDash(
          canvas,
          Offset(pad, top + 30),
          Offset(pad, top + 70),
          LxColors.textSecondary,
          1,
        );
        figDash(
          canvas,
          Offset(pad + w / 10, top + 30),
          Offset(pad + w, top + 70),
          LxColors.textSecondary,
          1,
        );
        figText(
          canvas,
          '取 1 格放大',
          Offset(pad + 6, top + 48),
          align: -1,
          background: Colors.white,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_UnitLadderPainter o) => false;
}

// ───────── 钟面与电子秒表 ─────────

/// 从 12 点整起经过 [s] 秒，各指针转过的角度（度，顺时针）。
double secondHandDeg(int s) => (s % 60) * 6.0;
double minuteHandDeg(int s) => (s % 3600) * 0.1;
double hourHandDeg(int s) => (s % 43200) / 120;

/// 电子秒表显示：分:秒。
String stopwatchText(int s) =>
    '${(s ~/ 60).toString().padLeft(2, '0')}:'
    '${(s % 60).toString().padLeft(2, '0')}';

String clockReadout(int s) =>
    '经过 ${s ~/ 60} min ${s % 60} s = ${s ~/ 60} × 60 s + ${s % 60} s = $s s。';

class ClockFig extends StatefulWidget {
  const ClockFig({super.key});
  @override
  State<ClockFig> createState() => _ClockFigState();
}

class _ClockFigState extends State<ClockFig> {
  double _s = 200;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      FigCanvas(
        key: const Key('clock-canvas'),
        label: '左边是有时针、分针、秒针的石英钟，右边是显示分和秒的电子秒表，两个从 12 点整同时开始走。',
        height: 180,
        painter: _ClockPainter(_s.round()),
      ),
      Slider(
        key: const Key('clock-slider'),
        max: 600,
        divisions: 120,
        value: _s,
        label: stopwatchText(_s.round()),
        semanticFormatterCallback: (v) =>
            '${v.round() ~/ 60} 分 ${v.round() % 60} 秒',
        onChanged: (v) => setState(() => _s = v),
      ),
      FigReadout(clockReadout(_s.round()), key: const Key('clock-readout')),
      const Text('秒针走 1 圈是 60 s，也就是 1 min；这时分针走 1 小格。'),
    ],
  );
}

class _ClockPainter extends CustomPainter {
  _ClockPainter(this.s);
  final int s;

  @override
  void paint(Canvas canvas, Size size) {
    final r = math.min(76.0, size.width * .25);
    final c = Offset(size.width * .28, 88);
    Offset at(double deg, double rr) =>
        c + Offset.fromDirection((deg - 90) * math.pi / 180, rr);
    canvas.drawCircle(c, r + 6, Paint()..color = kFigGround);
    canvas.drawCircle(c, r + 6, figStroke(kFigBlue, 3));
    for (var i = 0; i < 60; i++) {
      final big = i % 5 == 0;
      canvas.drawLine(
        at(i * 6, r),
        at(i * 6, r - (big ? 8 : 4)),
        figStroke(kFigInk, big ? 2 : 1),
      );
    }
    for (var h = 1; h <= 12; h++) {
      final p = at(h * 30, r - 17);
      figText(canvas, '$h', p.translate(0, -7));
    }
    void hand(double deg, double len, double w, Color col) => canvas.drawLine(
      at(deg, 0),
      at(deg, len),
      figStroke(col, w)..strokeCap = StrokeCap.round,
    );
    hand(hourHandDeg(s), r * .42, 5, kFigInk);
    hand(minuteHandDeg(s), r * .66, 3.5, kFigBlue);
    hand(secondHandDeg(s), r * .9, 1.6, kFigOrange);
    canvas.drawCircle(c, 4, Paint()..color = kFigInk);
    // 电子秒表
    final sw = size.width * .36;
    final m = Offset(size.width * .78, 88);
    final body = RRect.fromRectAndRadius(
      Rect.fromCenter(center: m, width: sw, height: 88),
      const Radius.circular(16),
    );
    canvas.drawRect(
      Rect.fromCenter(center: m.translate(0, -49), width: 16, height: 10),
      Paint()..color = kFigInk,
    );
    canvas.drawRRect(body, Paint()..color = kFigBlue);
    canvas.drawRect(
      Rect.fromCenter(center: m.translate(0, -6), width: sw - 14, height: 40),
      Paint()..color = LxColors.correctBg,
    );
    figText(
      canvas,
      stopwatchText(s),
      m.translate(0, -21),
      size: 25,
      bold: true,
    );
    figText(canvas, '分 : 秒', m.translate(0, 20), color: Colors.white);
    figText(canvas, '电子秒表', m.translate(0, 52));
    figText(
      canvas,
      '蓝色：分针',
      Offset(size.width * .60, 4),
      color: kFigBlue,
      bold: true,
      align: 1,
    );
    figText(
      canvas,
      '橙色：秒针',
      Offset(size.width * .60, 160),
      color: LxColors.brandEdge,
      bold: true,
      align: 1,
    );
  }

  @override
  bool shouldRepaint(_ClockPainter o) => o.s != s;
}

// ───────── 多次测量取平均 ─────────

/// 举例用的 5 次测量结果（mm），取自本节情景「有人读 60.1 cm，有人读 60.3 cm」。
const List<int> kRepeatMm = [601, 603, 602, 601, 603];

/// 前 [n] 次的平均值（cm）。
double repeatMeanCm(int n) =>
    kRepeatMm.take(n).reduce((a, b) => a + b) / n / 10;

String _cm(int mm) => (mm / 10).toStringAsFixed(1);

String repeatReadout(int n) {
  if (n == 1) return '只量 1 次：${_cm(kRepeatMm[0])} cm。再多量几次看看。';
  final mean = repeatMeanCm(n);
  final sum = kRepeatMm.take(n).map(_cm).join(' + ');
  final exact = (mean * 10 - (mean * 10).round()).abs() < 1e-9;
  return '量 $n 次的平均值 = （$sum）cm ÷ $n ${exact ? '=' : '≈'} '
      '${mean.toStringAsFixed(1)} cm。';
}

class RepeatMeasureFig extends StatefulWidget {
  const RepeatMeasureFig({super.key});
  @override
  State<RepeatMeasureFig> createState() => _RepeatMeasureFigState();
}

class _RepeatMeasureFigState extends State<RepeatMeasureFig> {
  int _n = 5;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      FigCanvas(
        key: const Key('repeat-canvas'),
        label: '同一张课桌量了几次，每次的结果是一个圆点，竖线是这几次的平均值。',
        height: 176,
        painter: _RepeatPainter(_n),
      ),
      Slider(
        key: const Key('repeat-slider'),
        min: 1,
        max: 5,
        divisions: 4,
        value: _n.toDouble(),
        label: '量 $_n 次',
        semanticFormatterCallback: (v) => '量 ${v.round()} 次',
        onChanged: (v) => setState(() => _n = v.round()),
      ),
      FigReadout(repeatReadout(_n), key: const Key('repeat-readout')),
    ],
  );
}

class _RepeatPainter extends CustomPainter {
  _RepeatPainter(this.n);
  final int n;

  @override
  void paint(Canvas canvas, Size size) {
    const left = 58.0, right = 22.0, base = 140.0;
    double x(double cm) => left + (size.width - left - right) * (cm - 60) / .4;
    canvas.drawRect(
      Rect.fromLTRB(left - 10, base, size.width - 4, base + 34),
      Paint()..color = kFigRuler,
    );
    for (var mm = 600; mm <= 604; mm++) {
      final px = x(mm / 10);
      canvas.drawLine(
        Offset(px, base),
        Offset(px, base + 12),
        figStroke(kFigInk),
      );
      figText(canvas, _cm(mm), Offset(px, base + 15));
    }
    figText(canvas, 'cm', const Offset(20, base + 15));
    if (n > 1) {
      final mx = x(repeatMeanCm(n));
      canvas.drawLine(
        Offset(mx, 18),
        Offset(mx, base),
        figStroke(kFigOrange, 2),
      );
      figText(
        canvas,
        '平均值',
        Offset(mx, 1),
        bold: true,
        color: LxColors.brandEdge,
      );
    }
    for (var i = 0; i < 5; i++) {
      final y = 32.0 + i * 23;
      figText(
        canvas,
        '第 ${i + 1} 次',
        Offset(2, y - 8),
        align: -1,
        color: i < n ? kFigInk : LxColors.textSecondary,
      );
      canvas.drawLine(
        Offset(left - 10, y),
        Offset(size.width - 4, y),
        figStroke(LxColors.outline, 1),
      );
      if (i < n) {
        canvas.drawCircle(
          Offset(x(kRepeatMm[i] / 10), y),
          6,
          Paint()..color = kFigBlue,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_RepeatPainter o) => o.n != n;
}
