// 1.4 速度的测量：斜面测小车的平均速度。
// 课本依据：人教版八年级上册物理第一章第 4 节（书内 p.25 起，核验表已核对）「测量小车运动的速度」：
// 小车从斜面顶端滑下，用刻度尺测路程、用秒表测时间，由 v = s / t 算平均速度；
// 上半段、全程各测一次路程和时间，各算一次。
// 数据：全程 0.90 m、3.0 s 取自已有的 ch01_observation.json 第 1 档；
// 中途时刻按「从静止开始越滑越快、快得均匀」推出（s 与 t² 成正比），时间保留到 0.1 s。
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/lx_ui.dart' show LxColors;

import 'ch01_fig_kit.dart';

const double kInclineM = 0.90;
const double kInclineS = 3.0;

/// 释放后第 [t] 秒，车头离起点多远（m）。
double inclineMetres(double t) {
  final k = (t / kInclineS).clamp(0.0, 1.0);
  return kInclineM * k * k;
}

/// 车头走到离起点 [s] 米处用的时间，按秒表读到 0.1 s。
double inclineSeconds(double s) =>
    (kInclineS * math.sqrt(s / kInclineM) * 10).round() / 10;

enum InclinePart { full, upper, lower }

/// 所选一段的 (路程 m, 时间 s)。下半程的时间 = 全程时间 − 上半程时间。
(double, double) inclineSegment(InclinePart p) {
  const half = kInclineM / 2;
  final t1 = inclineSeconds(half);
  return switch (p) {
    InclinePart.full => (kInclineM, kInclineS),
    InclinePart.upper => (half, t1),
    InclinePart.lower => (half, ((kInclineS - t1) * 10).round() / 10),
  };
}

String inclineResult(InclinePart p) {
  final (s, t) = inclineSegment(p);
  final v = s / t;
  final e = (v * 100 - (v * 100).round()).abs() < 1e-9 ? '=' : '≈';
  final how = p == InclinePart.lower
      ? '时间 = 3.0 s − ${inclineSegment(InclinePart.upper).$2.toStringAsFixed(1)} s'
            ' = ${t.toStringAsFixed(1)} s，'
      : '时间 ${t.toStringAsFixed(1)} s，';
  final name = const ['全程', '上半程', '下半程'][p.index];
  return '$name：路程 ${s.toStringAsFixed(2)} m，$how'
      'v = s / t = ${s.toStringAsFixed(2)} m ÷ ${t.toStringAsFixed(1)} s'
      ' $e ${v.toStringAsFixed(2)} m/s。';
}

/// watch：只看越滑越快（首屏）；measure：选段、读尺、读表、算速度；quiz：只标 s、t 两个待测量。
enum InclineMode { watch, measure, quiz }

class InclineFig extends StatefulWidget {
  const InclineFig({super.key, required this.mode});
  final InclineMode mode;
  @override
  State<InclineFig> createState() => _InclineFigState();
}

class _InclineFigState extends State<InclineFig> {
  InclinePart _part = InclinePart.full;

  @override
  Widget build(BuildContext context) {
    final m = widget.mode;
    if (m == InclineMode.quiz) {
      return const FigCanvas(
        key: Key('incline-canvas'),
        label: '小车从斜面顶端滑到底端，标出要测的路程 s 和时间 t，工具处打了问号。',
        height: 200,
        painter: _InclinePainter(InclineMode.quiz, InclinePart.full, 0),
      );
    }
    // 上半程：挡板移到中点，小车碰到挡板就停，秒表也停。
    final end = _part == InclinePart.upper
        ? inclineSegment(InclinePart.upper).$2
        : kInclineS;
    final n = (end * 10).round();
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (m == InclineMode.measure)
          FigChips(
            id: 'incline-part',
            labels: const ['全程', '上半程', '下半程'],
            selected: _part.index,
            onSelected: (i) => setState(() => _part = InclinePart.values[i]),
          ),
        FigPlayer(
          key: ValueKey(_part),
          id: 'incline',
          initial: 1,
          divisions: n,
          duration: Duration(milliseconds: n * 100),
          playLabel: '放小车',
          valueLabel: (p) => '${(p * end).toStringAsFixed(1)} s',
          builder: (context, p) {
            // 终点一格按「正好碰到挡板」画，避免 0.1 s 取整带来的几毫米差。
            final t = p * end;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FigCanvas(
                  key: const Key('incline-canvas'),
                  label: m == InclineMode.watch
                      ? '小车从斜面顶端滑下，圆点是每隔 0.5 秒车头的位置，越往下间隔越大。'
                      : '斜面边上放着刻度尺，小车从 0 厘米处滑下，碰到金属挡板停住，旁边的电子秒表显示时间。',
                  height: m == InclineMode.watch ? 170 : 210,
                  painter: _InclinePainter(m, _part, t),
                ),
                FigReadout(
                  '${m == InclineMode.watch ? '第' : '秒表'} ${t.toStringAsFixed(1)} s，车头在 '
                  '${inclineFrontCm(_part, t)} cm 处。',
                  key: const Key('incline-readout'),
                ),
              ],
            );
          },
        ),
        if (m == InclineMode.measure)
          FigReadout(inclineResult(_part), key: const Key('incline-result')),
      ],
    );
  }
}

/// 车头所在刻度（整 cm）；走到挡板时就是挡板的位置。
int inclineFrontCm(InclinePart part, double t) {
  if (part == InclinePart.upper &&
      t >= inclineSegment(InclinePart.upper).$2 - 1e-9) {
    return 45;
  }
  return (inclineMetres(t) * 100).round();
}

class _InclinePainter extends CustomPainter {
  const _InclinePainter(this.mode, this.part, this.t);
  final InclineMode mode;
  final InclinePart part;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    // 斜面沿坡方向的坐标系：原点在 0 刻度，x 沿坡向下，单位 cm。
    final w = size.width;
    final baseY = size.height - 8;
    const deg = 16.0;
    final len = math.min((w - 26) / math.cos(deg * math.pi / 180), 400.0);
    final k = (len - 58) / 95; // 每 cm 的像素；左边留一个车身
    // 斜面垫高一截，尺子和标注不会伸到地面以下。
    final lift = mode == InclineMode.watch ? 0.0 : 38.0;
    final span = len * math.cos(deg * math.pi / 180);
    final foot = Offset(math.min(w - 8, w / 2 + span / 2), baseY - lift);
    final topPt = foot - Offset.fromDirection(deg * math.pi / 180, len);
    canvas.drawPath(
      Path()
        ..moveTo(topPt.dx, topPt.dy)
        ..lineTo(foot.dx, foot.dy)
        ..lineTo(foot.dx, baseY)
        ..lineTo(topPt.dx, baseY)
        ..close(),
      Paint()..color = kFigGround,
    );
    canvas.drawLine(
      Offset(0, baseY),
      Offset(w, baseY),
      figStroke(LxColors.textSecondary, 2),
    );
    canvas.save();
    canvas.translate(topPt.dx, topPt.dy);
    canvas.rotate(deg * math.pi / 180);
    double x(num cm) => 40 + cm * k;
    canvas.drawLine(Offset.zero, Offset(len, 0), figStroke(kFigInk, 3));
    if (mode == InclineMode.measure) {
      // 刻度尺紧贴斜面下缘，10 cm 一大格，1 小格 5 cm
      canvas.drawRect(
        Rect.fromLTRB(x(0) - 8, 2, x(90) + 12, 32),
        Paint()..color = kFigRuler,
      );
      for (var cm = 0; cm <= 90; cm += 5) {
        final big = cm % 10 == 0;
        canvas.drawLine(
          Offset(x(cm), 2),
          Offset(x(cm), big ? 13 : 8),
          figStroke(kFigInk, cm == 0 ? 2 : 1),
        );
        if (big) {
          figText(canvas, '$cm', Offset(x(cm), 14));
        }
      }
      // 所测的一段
      final (a, b) = switch (part) {
        InclinePart.full => (0, 90),
        InclinePart.upper => (0, 45),
        InclinePart.lower => (45, 90),
      };
      canvas.drawLine(
        Offset(x(a), -34),
        Offset(x(a), -42),
        figStroke(LxColors.brandEdge, 2),
      );
      canvas.drawLine(
        Offset(x(b), -34),
        Offset(x(b), -42),
        figStroke(LxColors.brandEdge, 2),
      );
      canvas.drawLine(
        Offset(x(a), -38),
        Offset(x(b), -38),
        figStroke(LxColors.brandEdge, 2),
      );
      figText(
        canvas,
        's = ${b - a} cm',
        Offset(x((a + b) / 2), -57),
        bold: true,
        color: LxColors.brandEdge,
      );
      _plate(canvas, x(part == InclinePart.upper ? 45 : 90));
      if (part == InclinePart.lower) {
        figDash(
          canvas,
          Offset(x(45), -34),
          Offset(x(45), 0),
          LxColors.brandEdge,
          1.5,
        );
      }
    } else {
      _plate(canvas, x(90));
    }
    if (mode == InclineMode.watch) {
      for (var i = 0; i * .5 <= t + 1e-9; i++) {
        canvas.drawCircle(
          Offset(x(inclineMetres(i * .5) * 100), 0),
          4.5,
          Paint()..color = kFigOrange,
        );
      }
    }
    if (mode == InclineMode.quiz) {
      figArrow(canvas, Offset(x(45), 14), Offset(x(0), 14), LxColors.brandEdge);
      figArrow(
        canvas,
        Offset(x(45), 14),
        Offset(x(90), 14),
        LxColors.brandEdge,
      );
      figText(
        canvas,
        '路程 s：用什么量？',
        Offset(x(45), 19),
        size: 14.5,
        bold: true,
        color: LxColors.brandEdge,
      );
      figCar(canvas, Offset(x(90) - 2, 0), kFigBlue.withValues(alpha: .3));
    }
    final front = mode == InclineMode.quiz ? 0 : inclineFrontCm(part, t);
    figCar(canvas, Offset(x(front), -1), kFigBlue);
    canvas.restore();
    if (mode == InclineMode.measure) {
      _watch(canvas, Offset(w - 52, 28));
    } else if (mode == InclineMode.quiz) {
      figText(
        canvas,
        '滑到底的时间 t：用什么测？',
        Offset(w, 4),
        align: 1,
        size: 14.5,
        bold: true,
        color: kFigBlue,
      );
    } else {
      figText(
        canvas,
        't = ${t.toStringAsFixed(1)} s',
        Offset(w, 2),
        align: 1,
        size: 16,
        bold: true,
      );
      figText(canvas, '圆点：每隔 0.5 s 的位置', Offset(w, 24), align: 1);
    }
  }

  void _plate(Canvas canvas, double x) => canvas.drawRect(
    Rect.fromLTRB(x, -26, x + 5, 0),
    Paint()..color = LxColors.textSecondary,
  );

  void _watch(Canvas canvas, Offset c) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: c, width: 100, height: 52),
        const Radius.circular(10),
      ),
      Paint()..color = kFigBlue,
    );
    canvas.drawRect(
      Rect.fromCenter(center: c.translate(0, -7), width: 88, height: 28),
      Paint()..color = LxColors.correctBg,
    );
    figText(
      canvas,
      '${t.toStringAsFixed(1)} s',
      c.translate(0, -20),
      size: 20,
      bold: true,
    );
    figText(canvas, '电子秒表', c.translate(0, 9), color: Colors.white);
  }

  @override
  bool shouldRepaint(_InclinePainter o) =>
      o.t != t || o.part != part || o.mode != mode;
}
