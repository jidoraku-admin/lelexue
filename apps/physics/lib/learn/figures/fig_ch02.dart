// 第 2 章（声现象）学页配图。课本依据见 docs/planning/physics-figures-ch245.md「第 2 章」。
// 波形用 waveY 算（频率＝每秒次数、振幅＝最大位移）；回声距离用 echoDistance 算，不手摆数字。
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'fig_core.dart';
import 'fig_geom.dart';

/// 声现象配图。focus：drum 鼓面米粒、bell 抽气罩里的闹钟、echo 回声测距、moon 月面对话、
/// strings 粗细弦、freq 频率不同的两列波、amp 振幅不同的两列波、both 上频率下振幅、
/// bat 蝙蝠回声、sonar 声呐测深、sonar_ask 声呐小检查、noise 马路噪声、db 分贝刻度、
/// routes 控制噪声三途径、route_scene 隔音板场景、box 隔音盒。
class SoundPainter extends FigurePainter {
  const SoundPainter({super.focus = 'drum', super.value, super.value2});

  @override
  void draw(Canvas canvas) {
    switch (focus) {
      case 'bell':
        _bell(canvas);
      case 'echo':
        _echo(canvas);
      case 'moon':
        _moon(canvas);
      case 'strings':
        _strings(canvas);
      case 'freq':
        _wavePair(canvas, byFreq: true, top: 0, height: 180, title: true);
      case 'amp':
        _wavePair(canvas, byFreq: false, top: 0, height: 180, title: true);
      case 'both':
        _wavePair(canvas, byFreq: true, top: 0, height: 90, title: false);
        _wavePair(canvas, byFreq: false, top: 90, height: 90, title: false);
      case 'wave_drag':
        _waveDrag(canvas, hz: value ?? 3, amp: value2 ?? 20);
      case 'bat':
        _bat(canvas);
      case 'sonar':
        _sonar(canvas, ask: false);
      case 'sonar_ask':
        _sonar(canvas, ask: true);
      case 'noise':
        _noise(canvas);
      case 'db':
        _decibel(canvas);
      case 'routes':
        _routes(canvas);
      case 'route_scene':
        _routeScene(canvas);
      case 'box':
        _box(canvas);
      default:
        _drum(canvas);
    }
  }

  void _waves(Canvas canvas, Offset c, double r0, double r1, {double from = -0.9, double to = 0.9, int n = 3}) {
    for (var i = 0; i < n; i++) {
      final r = r0 + (r1 - r0) * i / math.max(1, n - 1);
      drawArc(canvas, c, r, from, to, color: FigColors.sound.withAlpha(255 - i * 60), width: 2);
    }
  }

  // 鼓面上的米粒：敲鼓，鼓面振动，米粒被弹起。
  void _drum(Canvas canvas) {
    final body = RRect.fromRectAndRadius(const Rect.fromLTWH(70, 104, 120, 56), const Radius.circular(8));
    canvas.drawRRect(body, fill(const Color(0xFFD7A86E)));
    canvas.drawRRect(body, stroke(FigColors.ink, 1.4));
    canvas.drawOval(const Rect.fromLTWH(70, 92, 120, 26), fill(const Color(0xFFF5E6C8)));
    canvas.drawOval(const Rect.fromLTWH(70, 92, 120, 26), stroke(FigColors.ink, 1.4));
    // 鼓面振动（上下两条弧虚线表示位置变化）
    drawDashed(canvas, const Offset(74, 100), const Offset(186, 100), color: FigColors.sound, width: 1);
    // 米粒：几粒跳在空中
    for (final p in [const Offset(96, 70), const Offset(120, 52), const Offset(142, 74), const Offset(164, 58), const Offset(110, 88), const Offset(152, 90)]) {
      canvas.drawOval(Rect.fromCenter(center: p, width: 8, height: 5), fill(FigColors.obj));
    }
    for (final x in [96.0, 120.0, 142.0, 164.0]) {
      drawArrow(canvas, Offset(x, 88), Offset(x, 78), color: FigColors.soft, width: 1, head: 3);
    }
    // 鼓槌
    canvas.drawLine(const Offset(40, 40), const Offset(104, 92), stroke(FigColors.obj, 5));
    canvas.drawCircle(const Offset(104, 92), 6, fill(FigColors.obj));
    drawText(canvas, '米粒', const Offset(220, 62), bold: true);
    drawArrow(canvas, const Offset(204, 66), const Offset(172, 66), color: FigColors.ink, width: 1, head: 4);
    drawText(canvas, '鼓面振动', const Offset(236, 112), bold: true, color: FigColors.sound);
    drawArrow(canvas, const Offset(204, 112), const Offset(190, 102), color: FigColors.sound, width: 1, head: 4);
    drawText(canvas, '敲鼓：鼓面振动，米粒跳起', const Offset(160, 16), bold: true);
    drawText(canvas, '停手：鼓面不再振动，米粒不再跳', const Offset(160, 170), size: 14);
  }

  // 抽气罩：罩内闹钟发声，抽走空气后声音传不出来。
  void _bell(Canvas canvas) {
    const cx = 120.0;
    final jar = Path()
      ..moveTo(cx - 52, 150)
      ..lineTo(cx - 52, 70)
      ..quadraticBezierTo(cx - 52, 34, cx, 34)
      ..quadraticBezierTo(cx + 52, 34, cx + 52, 70)
      ..lineTo(cx + 52, 150);
    canvas.drawPath(jar, fill(const Color(0x223FA9F5)));
    canvas.drawPath(jar, stroke(FigColors.glassEdge, 2));
    canvas.drawRect(const Rect.fromLTWH(cx - 64, 150, 128, 10), fill(FigColors.mirror));
    // 闹钟
    canvas.drawCircle(const Offset(cx, 122), 18, fill(const Color(0xFFFFF8E1)));
    canvas.drawCircle(const Offset(cx, 122), 18, stroke(FigColors.ink, 1.6));
    canvas.drawLine(const Offset(cx, 122), const Offset(cx, 110), stroke(FigColors.ink, 1.4));
    canvas.drawLine(const Offset(cx, 122), const Offset(cx + 8, 126), stroke(FigColors.ink, 1.4));
    // 抽气管与泵
    canvas.drawLine(const Offset(cx + 64, 155), const Offset(262, 155), stroke(FigColors.mirror, 3));
    canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(262, 138, 40, 34), const Radius.circular(5)), fill(FigColors.soft));
    drawText(canvas, '抽气机', const Offset(282, 126), size: 14, bold: true);
    // 罩里的空气点：稀少
    for (final p in [const Offset(98, 70), const Offset(150, 84), const Offset(120, 56)]) {
      canvas.drawCircle(p, 1.8, fill(FigColors.soft));
    }
    drawText(canvas, '空气越来越少', const Offset(cx, 22), size: 14, bold: true);
    // 声音：罩内有声波，穿不出罩外（淡）
    _waves(canvas, const Offset(cx + 18, 122), 26, 40, from: -0.6, to: 0.6, n: 2);
    drawText(canvas, '抽走空气', const Offset(252, 62), size: 14, bold: true, color: FigColors.hi);
    drawText(canvas, '声音越来越小', const Offset(252, 82), size: 14, bold: true, color: FigColors.hi);
    drawText(canvas, '真空不能传声', const Offset(252, 102), size: 14, bold: true, color: FigColors.hi);
  }

  // 回声测距：往返两趟，距离是总路程的一半。
  void _echo(Canvas canvas) {
    const t = 2.0;
    final d = echoDistance(speed: kSpeedAir, roundTripSec: t);
    final total = kSpeedAir * t;
    const x0 = 40.0, x1 = 250.0;
    canvas.drawRect(const Rect.fromLTWH(x1, 56, 14, 78), fill(FigColors.wall));
    canvas.drawRect(const Rect.fromLTWH(x1, 56, 14, 78), stroke(FigColors.ink, 1.4));
    // 人
    canvas.drawCircle(const Offset(x0, 82), 8, fill(const Color(0xFFFFCC80)));
    canvas.drawLine(const Offset(x0, 90), const Offset(x0, 124), stroke(FigColors.ink, 3));
    // 去程、回程
    drawArrow(canvas, const Offset(x0 + 14, 98), const Offset(x1 - 4, 98), color: FigColors.sound, width: 2);
    drawArrow(canvas, const Offset(x1 - 4, 116), const Offset(x0 + 14, 116), color: FigColors.rayEdge, width: 2);
    drawText(canvas, '去', const Offset(146, 88), bold: true, color: FigColors.sound);
    drawText(canvas, '回', const Offset(146, 128), bold: true, color: FigColors.rayEdge);
    // 距离标注
    drawDashed(canvas, const Offset(x0, 148), const Offset(x1, 148), color: FigColors.ink, width: 1);
    drawText(canvas, '距离 s = ${d.toStringAsFixed(0)} m', const Offset(145, 163), bold: true, color: FigColors.hi);
    drawText(canvas, '空气中 v = ${kSpeedAir.toStringAsFixed(0)} m/s，从发声到听到回声 t = ${t.toStringAsFixed(0)} s', const Offset(160, 16), size: 14);
    drawText(canvas, '声音共走 ${total.toStringAsFixed(0)} m（往返），距离是一半', const Offset(160, 36), size: 14, bold: true);
  }

  // 月面：没有空气，声音传不过去。
  void _moon(Canvas canvas) {
    canvas.drawRect(const Rect.fromLTWH(0, 140, 320, 40), fill(const Color(0xFFCFD8DC)));
    for (final x in [70.0, 250.0]) {
      canvas.drawCircle(Offset(x, 90), 17, fill(Colors.white));
      canvas.drawCircle(Offset(x, 90), 17, stroke(FigColors.ink, 1.6));
      canvas.drawCircle(Offset(x, 90), 10, fill(const Color(0x553FA9F5)));
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(x, 124), width: 30, height: 38), const Radius.circular(8)), fill(Colors.white));
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(x, 124), width: 30, height: 38), const Radius.circular(8)), stroke(FigColors.ink, 1.6));
    }
    drawDashed(canvas, const Offset(98, 88), const Offset(222, 88), color: FigColors.soft, width: 1.2);
    drawText(canvas, '？', const Offset(160, 70), size: 24, bold: true, color: FigColors.hi);
    drawText(canvas, '月球表面：没有空气', const Offset(160, 24), bold: true);
    drawText(canvas, '两人之间是真空', const Offset(160, 108), size: 14);
  }

  // 粗细不同的弦：粗弦声音低沉，细弦声音尖细。弦的频率由振动快慢决定。
  void _strings(Canvas canvas) {
    final rows = [
      ('粗弦', 6.0, '振动慢 → 声音低沉'),
      ('细弦', 2.0, '振动快 → 声音尖细'),
    ];
    for (var i = 0; i < 2; i++) {
      final (name, w, note) = rows[i];
      final y = 54.0 + i * 70;
      canvas.drawRect(Rect.fromLTWH(60, y - 14, 10, 28), fill(FigColors.obj));
      canvas.drawRect(Rect.fromLTWH(250, y - 14, 10, 28), fill(FigColors.obj));
      // 弦振动：静止位置 + 上下两条虚线包络
      canvas.drawLine(Offset(70, y), Offset(250, y), stroke(FigColors.ink, w * 0.4));
      final p = Path()..moveTo(70, y);
      for (var x = 70.0; x <= 250; x += 4) {
        final u = (x - 70) / 180;
        p.lineTo(x, y - (i == 0 ? 10 : 7) * math.sin(math.pi * u));
      }
      canvas.drawPath(p, stroke(FigColors.sound, 1.2));
      drawText(canvas, name, Offset(32, y), bold: true);
      drawText(canvas, note, Offset(160, y + 26), size: 14, bold: true, color: FigColors.hi);
    }
    drawText(canvas, '拨弦：弦振动，发出声音', const Offset(160, 14), bold: true);
  }

  // 两列波形：窗口都取 1 秒。频率不同：每秒完整振动次数不同；振幅不同：波峰高度不同。
  void _wavePair(Canvas canvas, {required bool byFreq, required double top, required double height, required bool title}) {
    final rows = byFreq
        ? [(2.0, 14.0, '频率低：每秒 2 次，音调低'), (5.0, 14.0, '频率高：每秒 5 次，音调高')]
        : [(3.0, 8.0, '振幅小'), (3.0, 20.0, '振幅大')];
    final n = rows.length;
    final bandH = (height - (title ? 24 : 0)) / n;
    if (title) drawText(canvas, byFreq ? '同样 1 秒内：振动快慢不同' : '同样的快慢：振动幅度不同', Offset(160, top + 12), bold: true);
    for (var i = 0; i < n; i++) {
      final (hz, amp, label) = rows[i];
      final cy = top + (title ? 24 : 0) + bandH * (i + 0.5);
      final x0 = 28.0, x1 = title ? 300.0 : 224.0;
      final a = math.min(amp, bandH / 2 - 6) * (height < 120 ? 0.7 : 1);
      canvas.drawLine(Offset(x0, cy), Offset(x1, cy), stroke(FigColors.soft, 0.8));
      final p = Path();
      for (var k = 0; k <= 200; k++) {
        final tt = k / 200; // 0..1 秒
        final y = cy - waveY(tt, amp: a, hz: hz);
        final x = x0 + (x1 - x0) * tt;
        k == 0 ? p.moveTo(x, y) : p.lineTo(x, y);
      }
      canvas.drawPath(p, stroke(FigColors.sound, 2));
      if (!byFreq) {
        // 标出波峰高度
        final peakX = x0 + (x1 - x0) * (0.25 / hz);
        drawArrow(canvas, Offset(peakX, cy), Offset(peakX, cy - a), color: FigColors.hi, width: 1.4, head: 4);
      }
      if (title) {
        drawText(canvas, label, Offset(160, math.min(cy + a + 13, 171.0)), size: 14, bold: true, color: FigColors.hi);
      } else {
        drawText(canvas, label.split('：').first, Offset(272, cy), size: 15, bold: true, color: FigColors.hi);
      }
    }
  }

  // 可拖：一列 1 秒的波形，频率 hz（每秒振动次数）与振幅 amp（图上单位）都由滑块给。
  void _waveDrag(Canvas canvas, {required double hz, required double amp}) {
    const x0 = 28.0, x1 = 300.0, cy = 90.0;
    canvas.drawLine(const Offset(x0, cy), const Offset(x1, cy), stroke(FigColors.soft, 0.8));
    for (var s = 0; s <= 4; s++) {
      final x = x0 + (x1 - x0) * s / 4;
      canvas.drawLine(Offset(x, cy - 3), Offset(x, cy + 3), stroke(FigColors.soft, 0.8));
    }
    drawText(canvas, '0', const Offset(x0, 172), size: 14);
    drawText(canvas, '1 秒', const Offset(x1, 172), size: 14);
    final p = Path();
    for (var k = 0; k <= 400; k++) {
      final tt = k / 400;
      final y = cy - waveY(tt, amp: amp, hz: hz);
      final x = x0 + (x1 - x0) * tt;
      k == 0 ? p.moveTo(x, y) : p.lineTo(x, y);
    }
    canvas.drawPath(p, stroke(FigColors.sound, 2.2));
    final peakX = x0 + (x1 - x0) * (0.25 / hz);
    drawArrow(canvas, Offset(peakX, cy), Offset(peakX, cy - amp), color: FigColors.hi, width: 1.4, head: 4);
    drawText(canvas, '振幅', Offset(peakX + 4, cy - amp - 9), size: 14, bold: true, color: FigColors.hi, anchor: const Offset(0, 0.5));
    drawText(canvas, '横轴是时间，纵轴是振动的位移', const Offset(160, 14), size: 14);
  }

  // 蝙蝠：发出超声，遇到墙反射回来，靠回声判断位置。
  void _bat(Canvas canvas) {
    canvas.drawRect(const Rect.fromLTWH(262, 30, 16, 120), fill(FigColors.wall));
    canvas.drawRect(const Rect.fromLTWH(262, 30, 16, 120), stroke(FigColors.ink, 1.4));
    // 蝙蝠（正面）：身体、头与尖耳、左右展开的一对翅膀（下缘是几段弧）
    for (final sgn in [-1.0, 1.0]) {
      double x(double d) => 60 + sgn * d;
      final wing = Path()
        ..moveTo(x(5), 88)
        ..lineTo(x(44), 66)
        ..quadraticBezierTo(x(40), 84, x(32), 84)
        ..quadraticBezierTo(x(30), 96, x(21), 96)
        ..quadraticBezierTo(x(18), 106, x(9), 104)
        ..lineTo(x(5), 108)
        ..close();
      canvas.drawPath(wing, fill(FigColors.ink));
    }
    canvas.drawOval(Rect.fromCenter(center: const Offset(60, 96), width: 16, height: 30), fill(FigColors.ink));
    canvas.drawCircle(const Offset(60, 78), 8, fill(FigColors.ink));
    canvas.drawPath(Path()..addPolygon(const [Offset(53, 76), Offset(52, 62), Offset(59, 71)], true), fill(FigColors.ink));
    canvas.drawPath(Path()..addPolygon(const [Offset(67, 76), Offset(68, 62), Offset(61, 71)], true), fill(FigColors.ink));
    canvas.drawCircle(const Offset(57, 78), 1.4, fill(Colors.white));
    canvas.drawCircle(const Offset(63, 78), 1.4, fill(Colors.white));
    for (var i = 0; i < 3; i++) {
      drawArc(canvas, const Offset(108, 82), 20.0 + i * 18, -0.5, 0.5, color: FigColors.sound.withAlpha(255 - i * 70), width: 2);
    }
    // 回声：从墙面出发，回到蝙蝠
    drawArrow(canvas, const Offset(258, 116), const Offset(112, 100), color: FigColors.rayEdge, width: 2);
    drawText(canvas, '回声', const Offset(170, 126), bold: true, color: FigColors.rayEdge);
    drawText(canvas, '发出超声', const Offset(150, 54), bold: true, color: FigColors.sound);
    drawText(canvas, '墙', const Offset(270, 162), bold: true);
    drawText(canvas, '靠回声的方向和时间判断位置', const Offset(160, 14), bold: true);
  }

  // 声呐：船向海底发出超声，往返时间 t，水深 = v·t/2。小检查版不画水深数值，只画「？」。
  void _sonar(Canvas canvas, {required bool ask}) {
    const t = 4.0;
    canvas.drawRect(const Rect.fromLTWH(0, 40, 320, 110), fill(FigColors.water));
    canvas.drawLine(const Offset(0, 40), const Offset(320, 40), stroke(FigColors.glassEdge, 1.6));
    canvas.drawRect(const Rect.fromLTWH(0, 150, 320, 30), fill(const Color(0xFF8D6E63)));
    // 船
    final ship = Path()
      ..moveTo(110, 28)
      ..lineTo(180, 28)
      ..lineTo(168, 44)
      ..lineTo(122, 44)
      ..close();
    canvas.drawPath(ship, fill(FigColors.mirror));
    canvas.drawLine(const Offset(145, 28), const Offset(145, 12), stroke(FigColors.ink, 2));
    // 往返
    drawArrow(canvas, const Offset(138, 48), const Offset(138, 146), color: FigColors.sound, width: 2);
    drawArrow(canvas, const Offset(158, 146), const Offset(158, 48), color: FigColors.rayEdge, width: 2);
    drawText(canvas, '发出超声', const Offset(88, 96), size: 14, bold: true, color: FigColors.sound);
    drawText(canvas, '回波', const Offset(184, 96), size: 14, bold: true, color: FigColors.rayEdge);
    // 水深
    drawDashed(canvas, const Offset(250, 42), const Offset(250, 150), color: FigColors.ink, width: 1);
    drawArrow(canvas, const Offset(250, 96), const Offset(250, 46), color: FigColors.ink, width: 1, head: 4);
    drawArrow(canvas, const Offset(250, 96), const Offset(250, 146), color: FigColors.ink, width: 1, head: 4);
    if (ask) {
      drawText(canvas, '水深 ？', const Offset(284, 96), bold: true, color: FigColors.hi);
      drawText(canvas, '往返 ${t.toStringAsFixed(0)} s，海水中声速约 ${kSpeedSeaWater.toStringAsFixed(0)} m/s', const Offset(160, 168), size: 14);
    } else {
      final d = echoDistance(speed: kSpeedSeaWater, roundTripSec: t);
      drawText(canvas, '水深', const Offset(284, 86), bold: true, color: FigColors.hi);
      drawText(canvas, '= ${d.toStringAsFixed(0)} m', const Offset(284, 106), bold: true, color: FigColors.hi);
      drawText(canvas, '往返 ${t.toStringAsFixed(0)} s，海水中声速约 ${kSpeedSeaWater.toStringAsFixed(0)} m/s', const Offset(160, 168), size: 14);
    }
  }

  // 马路噪声：车流、施工声传到窗边的人。
  void _noise(Canvas canvas) {
    canvas.drawRect(const Rect.fromLTWH(0, 140, 320, 40), fill(const Color(0xFF78909C)));
    for (var x = 8.0; x < 320; x += 40) {
      canvas.drawRect(Rect.fromLTWH(x, 158, 18, 3), fill(Colors.white));
    }
    // 施工的机器
    canvas.drawRect(const Rect.fromLTWH(28, 100, 54, 34), fill(const Color(0xFFFFB300)));
    canvas.drawRect(const Rect.fromLTWH(28, 100, 54, 34), stroke(FigColors.ink, 1.4));
    canvas.drawLine(const Offset(82, 106), const Offset(110, 70), stroke(FigColors.ink, 4));
    canvas.drawCircle(const Offset(40, 138), 6, fill(FigColors.ink));
    canvas.drawCircle(const Offset(70, 138), 6, fill(FigColors.ink));
    _waves(canvas, const Offset(112, 90), 20, 56, n: 3);
    // 房子与窗边的人
    canvas.drawRect(const Rect.fromLTWH(214, 50, 86, 90), fill(const Color(0xFFFFE0B2)));
    canvas.drawRect(const Rect.fromLTWH(214, 50, 86, 90), stroke(FigColors.ink, 1.4));
    canvas.drawCircle(const Offset(257, 92), 9, fill(const Color(0xFFFFCC80)));
    canvas.drawLine(const Offset(257, 101), const Offset(257, 126), stroke(FigColors.ink, 3));
    drawText(canvas, '噪声', const Offset(138, 56), bold: true, color: FigColors.sound);
    drawText(canvas, '难以入睡', const Offset(257, 40), size: 14, bold: true);
    drawText(canvas, '施工声', const Offset(56, 92), size: 14, bold: true);
  }

  // 分贝刻度：0 dB 刚能听到；睡眠 ≤50、工作学习 ≤70、保护听力 ≤90。
  void _decibel(Canvas canvas) {
    const x0 = 30.0, x1 = 290.0, y = 70.0;
    double xOf(double db) => x0 + (x1 - x0) * db / 100;
    canvas.drawLine(const Offset(x0, y), const Offset(x1, y), stroke(FigColors.ink, 3));
    for (var db = 0; db <= 100; db += 10) {
      canvas.drawLine(Offset(xOf(db.toDouble()), y - 4), Offset(xOf(db.toDouble()), y + 4), stroke(FigColors.ink, 1));
      if (db % 20 == 0 || db == 50 || db == 70 || db == 90) drawText(canvas, '$db', Offset(xOf(db.toDouble()), y + 16), size: 14);
    }
    drawText(canvas, '分贝 dB', const Offset(160, 16), bold: true);
    final marks = [(0.0, '刚能听到', 108.0), (50.0, '睡眠 ≤50', 128.0), (70.0, '学习工作 ≤70', 148.0), (90.0, '保护听力 ≤90', 168.0)];
    for (final (db, label, ty) in marks) {
      final x = xOf(db);
      drawDashed(canvas, Offset(x, y + 26), Offset(x, ty - 8), color: FigColors.hi, width: 1);
      drawText(canvas, label, Offset(math.min(math.max(x, 52), 268), ty), size: 14, bold: true, color: FigColors.hi);
    }
  }

  // 控制噪声的三条途径：声源 → 传播 → 人耳。
  void _routes(Canvas canvas) {
    final items = [('声源', '防止噪声产生', '如：消声器'), ('传播途径', '阻断噪声传播', '如：隔音板'), ('人耳', '防止噪声进入耳朵', '如：戴耳塞')];
    for (var i = 0; i < 3; i++) {
      final cx = 54.0 + i * 106;
      final r = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(cx, 78), width: 92, height: 54), const Radius.circular(10));
      canvas.drawRRect(r, fill(const Color(0x223FA9F5)));
      canvas.drawRRect(r, stroke(FigColors.glassEdge, 1.6));
      drawText(canvas, items[i].$1, Offset(cx, 78), bold: true);
      drawText(canvas, items[i].$2, Offset(cx, 124), size: 14, bold: true, color: FigColors.hi);
      drawText(canvas, items[i].$3, Offset(cx, 144), size: 14);
      if (i < 2) drawArrow(canvas, Offset(cx + 48, 78), Offset(cx + 58, 78), color: FigColors.sound, width: 2, head: 5);
    }
    drawText(canvas, '控制噪声的三条途径', const Offset(160, 16), bold: true);
  }

  // 马路边装隔音板：只画场景（声源、板、房子），不标是哪一类途径。
  void _routeScene(Canvas canvas) {
    canvas.drawRect(const Rect.fromLTWH(0, 140, 320, 40), fill(const Color(0xFF78909C)));
    canvas.drawRect(const Rect.fromLTWH(20, 108, 60, 26), fill(FigColors.obj));
    canvas.drawCircle(const Offset(36, 138), 6, fill(FigColors.ink));
    canvas.drawCircle(const Offset(66, 138), 6, fill(FigColors.ink));
    _waves(canvas, const Offset(84, 112), 16, 40, n: 2);
    canvas.drawRect(const Rect.fromLTWH(150, 50, 10, 90), fill(FigColors.wall));
    canvas.drawRect(const Rect.fromLTWH(150, 50, 10, 90), stroke(FigColors.ink, 1.4));
    canvas.drawRect(const Rect.fromLTWH(220, 62, 78, 78), fill(const Color(0xFFFFE0B2)));
    canvas.drawRect(const Rect.fromLTWH(220, 62, 78, 78), stroke(FigColors.ink, 1.4));
    drawText(canvas, '隔音板', const Offset(155, 38), size: 14, bold: true);
    drawText(canvas, '路边住宅', const Offset(259, 50), size: 14, bold: true);
  }

  // 隔音盒：盒里的闹钟，盒壁用隔音材料，盒外声音变弱。
  void _box(Canvas canvas) {
    final r = RRect.fromRectAndRadius(const Rect.fromLTWH(70, 56, 100, 80), const Radius.circular(6));
    canvas.drawRRect(r, fill(const Color(0xFFFFF3E0)));
    canvas.drawRRect(r, stroke(FigColors.obj, 6));
    canvas.drawCircle(const Offset(120, 96), 14, fill(const Color(0xFFFFF8E1)));
    canvas.drawCircle(const Offset(120, 96), 14, stroke(FigColors.ink, 1.4));
    canvas.drawLine(const Offset(120, 96), const Offset(120, 87), stroke(FigColors.ink, 1.2));
    _waves(canvas, const Offset(120, 96), 22, 38, from: -2.6, to: -0.5, n: 2);
    drawText(canvas, '闹钟', const Offset(120, 124), size: 14, bold: true);
    // 盒外：声音变弱（弧淡且少）
    drawArc(canvas, const Offset(120, 96), 72, -0.5, 0.5, color: FigColors.sound.withAlpha(110), width: 2);
    drawText(canvas, '盒壁：隔音材料', const Offset(120, 40), size: 14, bold: true);
    drawText(canvas, '盒外听到的', const Offset(262, 88), size: 14, bold: true, color: FigColors.hi);
    drawText(canvas, '声音变弱', const Offset(262, 108), size: 14, bold: true, color: FigColors.hi);
    drawText(canvas, '前后比较分贝数，检验隔音效果', const Offset(160, 166), size: 14);
  }
}
