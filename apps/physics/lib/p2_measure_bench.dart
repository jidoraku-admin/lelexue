// 第一章 P2「测量小车的平均速度」的动手测量台：学生自己用刻度尺量路程、自己按秒表测时间。
// 教材依据：人教版八年级上册第一章第 4 节「测量平均速度」——用刻度尺测路程 s，用停表测时间 t，
// 再由 v = s / t 算平均速度。路程要把刻度尺的标记对准终点线，时间要在出发时按下、到终点时按停。
// 路程与时间的真值由题目给出；学生测到的数（允许合理的按表误差）才是后面算速度用的数。
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

/// 按停秒表时允许的误差（模拟秒）：真值的 20%，且不小于 0.3 s。
double timingTolerance(double trueTimeS) => math.max(0.5, trueTimeS * 0.25);

/// 刻度尺一小格（米）：取整齐的数，全程约 12～25 格，标记刚好能对准终点线。
double rulerStep(double distanceM) {
  const steps = [0.025, 0.05, 0.1, 0.25, 0.5, 1.0, 2.5, 5.0];
  var pick = steps.first;
  for (final s in steps) {
    if (distanceM / s >= 12) pick = s;
  }
  return pick;
}

/// 刻度尺总长（米）：比路程多 5 小格。
double rulerMax(double distanceM) => distanceM + rulerStep(distanceM) * 5;

/// 每隔几小格标一个数字：数字取 0.1、0.2、0.5、1、2、5…（米）这类整齐的值。
int rulerLabelEvery(double distanceM) {
  const nice = [0.1, 0.2, 0.5, 1.0, 2.0, 5.0, 10.0, 20.0];
  final step = rulerStep(distanceM);
  final target = nice.firstWhere((n) => n >= step * 3, orElse: () => 20.0);
  return (target / step).round();
}

class P2MeasureBench extends StatefulWidget {
  const P2MeasureBench({
    super.key,
    required this.distanceM,
    required this.timeS,
    required this.text,
    required this.onMeasured,
    this.toleranceS,
    this.trackM,
    this.slope = false,
  });

  final double distanceM;
  final double timeS;

  /// 按停秒表允许的误差（秒）；为空时按 [timingTolerance]。
  final double? toleranceS;

  /// 整条轨道（斜面）的长度，刻度尺按它画；为空时等于 [distanceM]。
  /// 中点测量时轨道仍是全长，金属片画在中点。
  final double? trackM;

  /// 画成斜面（刻度尺沿斜面放）。
  final bool slope;

  /// 文案（来自 ch01-p2-speed.json 的 texts）。
  final String Function(String key, [Map<String, Object> args]) text;

  /// 路程与时间都测好后回调：(学生量到的 s，学生测到的 t)。
  final void Function(double s, double t) onMeasured;

  @override
  State<P2MeasureBench> createState() => _P2MeasureBenchState();
}

class _P2MeasureBenchState extends State<P2MeasureBench>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctl;
  double _marker = 0; // 刻度尺上标记的读数（米）
  double? _s; // 已记下的路程
  bool _running = false;
  double? _t;
  String? _msg;

  double get _simElapsed => _ctl.value * widget.timeS * 1.5;

  @override
  void initState() {
    super.initState();
    // 真实最多跑 4 s（长路程加速播放），秒表显示的是按题目时间换算后的秒数。
    final realSec = math.min(widget.timeS, 4.0);
    // 小车到终点后再多跑半程时间，学生按晚了也看得见。
    _ctl = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: (realSec * 1.5 * 1000).round()),
    )..addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  void _recordDistance() {
    final d = widget.distanceM;
    final step = rulerStep(widget.trackM ?? d);
    if ((_marker - d).abs() < step / 2) {
      setState(() {
        _s = d;
        _msg = widget.text('benchDistOk', {'s': _fmt(d)});
      });
    } else {
      setState(() {
        _msg = widget.text(_marker < d ? 'benchDistShort' : 'benchDistLong', {
          'x': _fmt(_marker),
        });
      });
    }
  }

  void _start() {
    setState(() {
      _running = true;
      _t = null;
      _msg = null;
    });
    _ctl
      ..reset()
      ..forward();
  }

  void _stop() {
    final t = double.parse(_simElapsed.toStringAsFixed(1));
    _ctl.stop();
    final err = t - widget.timeS;
    if (err.abs() <= (widget.toleranceS ?? timingTolerance(widget.timeS))) {
      setState(() {
        _running = false;
        _t = t;
        _msg = widget.text('benchTimeOk', {'t': _fmt(t)});
      });
      widget.onMeasured(_s!, t);
    } else {
      setState(() {
        _running = false;
        _msg = widget.text(err < 0 ? 'benchTimeEarly' : 'benchTimeLate');
      });
      _ctl.reset();
    }
  }

  String _fmt(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2);

  @override
  Widget build(BuildContext context) {
    final d = widget.distanceM;
    final tm = widget.trackM ?? d;
    final distDone = _s != null;
    final timeDone = _t != null;
    final carFrac = (_ctl.value * 1.5).clamp(0.0, 1.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          key: const Key('p2-bench-track'),
          height: widget.slope ? 170 : 120,
          decoration: BoxDecoration(
            color: const Color(0xFFF1F6FA),
            borderRadius: BorderRadius.circular(12),
          ),
          child: CustomPaint(
            painter: _TrackPainter(
              distanceM: d,
              trackM: tm,
              slope: widget.slope,
              rulerMax: rulerMax(tm),
              marker: _marker,
              carFrac: carFrac,
              markerLocked: distDone,
              startLabel: widget.text('benchStart'),
              finishLabel: widget.text('benchFinish'),
            ),
            child: const SizedBox.expand(),
          ),
        ),
        if (!distDone) ...[
          Text(widget.text('benchStep1')),
          Slider(
            key: const Key('p2-marker'),
            min: 0,
            max: rulerMax(tm),
            divisions: (rulerMax(tm) / rulerStep(tm)).round(),
            value: _marker.clamp(0.0, rulerMax(tm)),
            label: '${_fmt(_marker)} m',
            onChanged: (v) => setState(() {
              _marker = v;
              _msg = null;
            }),
          ),
          Text(
            widget.text('benchReading', {'x': _fmt(_marker)}),
            key: const Key('p2-reading'),
          ),
          const SizedBox(height: 6),
          LxButton.secondary(
            key: const Key('p2-measure-dist'),
            expand: false,
            onPressed: _recordDistance,
            label: widget.text('measureDistBtn'),
          ),
        ] else ...[
          Chip(
            key: const Key('p2-dist-chip'),
            label: Text(widget.text('measureDist', {'v': _fmt(d)})),
          ),
          Text(widget.text('benchStep2')),
          Text(
            widget.text('benchStopwatch', {
              't': _simElapsed.toStringAsFixed(1),
            }),
            key: const Key('p2-stopwatch'),
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          if (!timeDone)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                LxButton.secondary(
                  key: const Key('p2-timer-start'),
                  expand: false,
                  onPressed: _running ? null : _start,
                  label: widget.text('benchStartBtn'),
                ),
                LxButton.secondary(
                  key: const Key('p2-measure-time'),
                  expand: false,
                  onPressed: _running ? _stop : null,
                  label: widget.text('measureTimeBtn'),
                ),
              ],
            )
          else
            Chip(
              key: const Key('p2-time-chip'),
              label: Text(widget.text('measureTime', {'v': _fmt(_t!)})),
            ),
        ],
        // 提示行始终占着位置：出现或消失时，按钮不跟着上下跳。
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: _msg == null
              ? null
              : Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    _msg!,
                    key: const Key('p2-bench-msg'),
                    style: TextStyle(
                      color: (_msg!.contains('✓'))
                          ? LxColors.correct
                          : LxColors.error,
                    ),
                  ),
                ),
        ),
      ],
    );
  }
}

class _TrackPainter extends CustomPainter {
  _TrackPainter({
    required this.distanceM,
    required this.trackM,
    required this.slope,
    required this.rulerMax,
    required this.marker,
    required this.carFrac,
    required this.markerLocked,
    required this.startLabel,
    required this.finishLabel,
  });

  final double distanceM, trackM, rulerMax, marker, carFrac;
  final bool slope;
  final bool markerLocked;
  final String startLabel, finishLabel;

  void _text(Canvas c, String s, Offset at, {double size = 11, Color? color}) {
    final tp = TextPainter(
      text: TextSpan(
        text: s,
        style: TextStyle(
          fontFamily: LxTheme.fontFamily,
          color: color ?? const Color(0xFF263238),
          fontSize: size,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(c, at - Offset(tp.width / 2, 0));
  }

  @override
  void paint(Canvas canvas, Size size) {
    const pad = 20.0;
    final w = size.width - pad * 2;
    double xOf(double m) => pad + w * m / rulerMax;
    final trackY = 34.0;
    if (slope) {
      // 斜面：整幅画顺时针转一个小角度，刻度尺沿斜面放。
      canvas.save();
      canvas.translate(pad, 6);
      canvas.rotate(0.14);
      canvas.translate(-pad, 0);
    }
    // 跑道：起点到终点线。
    canvas.drawLine(
      Offset(xOf(0), trackY),
      Offset(xOf(trackM), trackY),
      Paint()
        ..color = const Color(0xFF90A4AE)
        ..strokeWidth = 6,
    );
    canvas.drawLine(
      Offset(xOf(distanceM), trackY - 16),
      Offset(xOf(distanceM), trackY + 8),
      Paint()
        ..color = const Color(0xFFE53935)
        ..strokeWidth = 3,
    );
    _text(canvas, startLabel, Offset(xOf(0), trackY - 30));
    _text(canvas, finishLabel, Offset(xOf(distanceM), trackY - 30));
    // 小车。
    final carX = xOf(distanceM * carFrac);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(carX, trackY - 8),
          width: 26,
          height: 14,
        ),
        const Radius.circular(4),
      ),
      Paint()..color = const Color(0xFF1E88E5),
    );
    canvas.drawCircle(
      Offset(carX - 7, trackY),
      4,
      Paint()..color = Colors.black87,
    );
    canvas.drawCircle(
      Offset(carX + 7, trackY),
      4,
      Paint()..color = Colors.black87,
    );
    // 刻度尺：零刻线对准起点，一小格 = 路程 / 20。
    const rulerY = 70.0;
    canvas.drawRect(
      Rect.fromLTRB(xOf(0), rulerY, xOf(rulerMax), rulerY + 22),
      Paint()..color = const Color(0xFFFFF3CD),
    );
    final tick = Paint()
      ..color = const Color(0xFF455A64)
      ..strokeWidth = 1;
    final step = rulerStep(trackM);
    final every = rulerLabelEvery(trackM);
    final count = (rulerMax / step).round();
    for (var i = 0; i <= count; i++) {
      final x = xOf(i * step);
      final major = i % every == 0;
      canvas.drawLine(
        Offset(x, rulerY),
        Offset(x, rulerY + (major ? 14 : 8)),
        tick,
      );
      if (major) {
        final v = i * step;
        _text(canvas, _trim(v), Offset(x, rulerY + 24));
      }
    }
    // 标记。
    final mx = xOf(marker);
    final mpaint = Paint()
      ..color = markerLocked ? const Color(0xFF2E7D32) : const Color(0xFFE53935)
      ..strokeWidth = 2.5;
    canvas.drawLine(Offset(mx, trackY + 8), Offset(mx, rulerY + 22), mpaint);
    canvas.drawCircle(Offset(mx, trackY + 8), 4, mpaint);
    if (slope) canvas.restore();
  }

  static String _trim(double v) {
    var t = v.toStringAsFixed(3);
    while (t.contains('.') && (t.endsWith('0') || t.endsWith('.'))) {
      t = t.substring(0, t.length - 1);
    }
    return t;
  }

  @override
  bool shouldRepaint(_TrackPainter old) =>
      old.marker != marker ||
      old.carFrac != carFrac ||
      old.markerLocked != markerLocked ||
      old.distanceM != distanceM ||
      old.trackM != trackM;
}
