// 质量守恒演示图：容器放在电子天平上，切换「反应前 / 反应后」「敞口 / 密闭」，看示数怎么变。
// 依据：课本 P118–P120（书页 111–113）。数值是示意读数，见 balance_model.dart。
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../micro_models.dart';
import '../draw_kit_u4_7.dart';
import '../figure_kit.dart';
import 'balance_model.dart';

class BalanceFigure extends StatefulWidget {
  const BalanceFigure({super.key, required this.kase, this.initialAfter = false});

  final BalanceCase kase;
  final bool initialAfter;

  @override
  State<BalanceFigure> createState() => _BalanceFigureState();
}

class _BalanceFigureState extends State<BalanceFigure>
    with SingleTickerProviderStateMixin {
  late bool _after = widget.initialAfter;
  late bool _sealed = widget.kase.id == 'copper'; // 课本方案一强调装置密闭
  late final AnimationController _ctl = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 3),
  )..repeat();

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  String _fmt(double v) => v.toStringAsFixed(1);

  String _note() {
    final k = widget.kase;
    final a = k.reading(after: false, sealed: _sealed);
    final b = k.reading(after: true, sealed: _sealed);
    if (!_after) {
      return '反应前示数 ${_fmt(a)}（示意读数，单位 g）。切到「反应后」看看。';
    }
    final d = b - a;
    final head = '示数 ${_fmt(a)} → ${_fmt(b)}';
    if (d.abs() < 1e-9) {
      if (k.hasGas) return '$head：没变。气体没有跑掉，总质量不变。';
      if (k.usesAir) return '$head：没变。氧气在密闭容器里，一起算进了总质量。';
      return '$head：没变。参加反应的物质质量总和等于生成物的质量总和。';
    }
    if (d < 0) {
      return '$head：少了 ${_fmt(-d)}。产生的气体跑出容器，天平称不到它了。';
    }
    return '$head：多了 ${_fmt(d)}。空气里的氧气参加了反应，天平称到了这部分增加的质量。';
  }

  @override
  Widget build(BuildContext context) {
    final k = widget.kase;
    final needSeal = k.hasGas || k.usesAir;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        FigurePanel(
          caption: '示意读数：按化学方程式的质量比取 0.1 摩尔一份，不是课本数据',
          child: AnimatedBuilder(
            animation: _ctl,
            builder: (context, _) => CustomPaint(
              size: Size.infinite,
              painter: _BalancePainter(
                kase: k,
                after: _after,
                sealed: _sealed,
                t: _ctl.value,
                reading: _fmt(k.reading(after: _after, sealed: _sealed)),
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 16,
          runSpacing: 4,
          children: [
            FigureChips(
              keyPrefix: 'bal-step',
              labels: const ['反应前', '反应后'],
              selected: _after ? 1 : 0,
              onSelected: (i) => setState(() => _after = i == 1),
            ),
            if (needSeal)
              FigureChips(
                keyPrefix: 'bal-seal',
                labels: const ['敞口', '密闭'],
                selected: _sealed ? 1 : 0,
                onSelected: (i) => setState(() => _sealed = i == 1),
              ),
          ],
        ),
        FigureNote(_note()),
      ],
    );
  }
}

class _BalancePainter extends CustomPainter {
  _BalancePainter({
    required this.kase,
    required this.after,
    required this.sealed,
    required this.t,
    required this.reading,
  });

  final BalanceCase kase;
  final bool after;
  final bool sealed;
  final double t;
  final String reading;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    // 天平居中偏下，容器放在托盘上。
    final scale = Rect.fromLTWH(w * .26, h * .70, w * .48, h * .26);
    drawScale(canvas, scale, reading);
    final panTop = scale.bottom - scale.height * .46;
    final cx = scale.center.dx;
    switch (kase.id) {
      case 'copper':
        _copper(canvas, size, cx, panTop);
      case 'iron':
        _iron(canvas, size, cx, panTop);
      case 'carbonate':
        _carbonate(canvas, size, cx, panTop);
      case 'magnesium':
        _magnesium(canvas, size, cx, panTop);
    }
    drawLabel(canvas, kase.title, Offset(w * .04, h * .08), size: h * .07, bold: true, anchor: -1);
  }

  // 锥形瓶 + 塞子 + 气球（密闭时）。
  Rect _flask(Canvas canvas, Size size, double cx, double panTop,
      {Color? liquid, double level = 0}) {
    final h = size.height;
    final fh = h * .50;
    final fw = size.width * .22;
    final r = Rect.fromLTWH(cx - fw / 2, panTop - fh, fw, fh);
    drawConical(canvas, r, liquidColor: liquid ?? kWater, liquid: level);
    return r;
  }

  void _stopper(Canvas canvas, Rect flask) {
    final neckW = flask.width * .26;
    final s = Rect.fromCenter(
      center: Offset(flask.center.dx, flask.top + 2),
      width: neckW * 1.3,
      height: neckW * .55,
    );
    canvas.drawRRect(RRect.fromRectAndRadius(s, const Radius.circular(3)), fillP(const Color(0xFFB07A4F)));
  }

  void _balloon(Canvas canvas, Rect flask, double fill, {Color color = const Color(0xFFFFB3B3)}) {
    final c = Offset(flask.center.dx, flask.top - flask.height * .22 - fill * flask.height * .14);
    final rx = flask.width * (.14 + .22 * fill);
    canvas.drawLine(Offset(flask.center.dx, flask.top), Offset(flask.center.dx, c.dy + rx), strokeP(kGlass, 2));
    canvas.drawOval(Rect.fromCenter(center: c, width: rx * 2, height: rx * 2.2), fillP(color));
    canvas.drawOval(Rect.fromCenter(center: c, width: rx * 2, height: rx * 2.2), strokeP(const Color(0x55000000), 1));
  }

  void _co2(Canvas canvas, Offset c, double s) =>
      drawMol(canvas, MolSpec.co2(), c, s / 160);

  void _o2(Canvas canvas, Offset c, double s) =>
      drawMol(canvas, MolSpec.diatomic('O', 'O'), c, s / 160);

  void _carbonate(Canvas canvas, Size size, double cx, double panTop) {
    final h = size.height;
    final fl = _flask(canvas, size, cx, panTop,
        liquid: after ? const Color(0xFFD9ECF7) : const Color(0xFFE6F1F8), level: .38);
    // 粉末沉底
    if (!after) {
      canvas.drawOval(
        Rect.fromCenter(center: Offset(cx, fl.bottom - fl.height * .05), width: fl.width * .5, height: fl.height * .07),
        fillP(Colors.white),
      );
      drawLabel(canvas, '碳酸钠粉末', Offset(fl.left - 8, fl.bottom - fl.height * .08), size: h * .06, anchor: 1);
      drawLabel(canvas, '稀盐酸', Offset(fl.right + 8, fl.bottom - fl.height * .22), size: h * .06, anchor: -1);
    }
    if (sealed) {
      _stopper(canvas, fl);
      _balloon(canvas, fl, after ? 1 : 0);
      if (after) {
        _co2(canvas, Offset(fl.center.dx, fl.top - fl.height * .34), h * 0.078);
        drawLabel(canvas, '气体留在气球里', Offset(fl.right + 8, fl.top - fl.height * .2), size: h * .06, anchor: -1);
      }
    }
    if (after) {
      // 液面下的气泡
      for (var i = 0; i < 6; i++) {
        final p = (t + i / 6) % 1;
        final x = fl.center.dx + math.sin(i * 2.1) * fl.width * .22;
        final y = fl.bottom - fl.height * (.08 + .3 * p);
        canvas.drawCircle(Offset(x, y), 2 + (i % 3), strokeP(Colors.white, 1.2));
      }
      if (!sealed) {
        // 敞口：二氧化碳分子飘出瓶口，向上散去。
        for (var i = 0; i < 3; i++) {
          final p = (t + i / 3) % 1;
          final x = fl.center.dx + (i - 1) * fl.width * .18 + math.sin(p * 6) * 4;
          final y = fl.top - p * h * .26;
          _co2(canvas, Offset(x, y), h * 0.069);
        }
        drawLabel(canvas, '二氧化碳跑出去了', Offset(fl.right + 8, fl.top - h * .08), size: h * .06, anchor: -1, color: kAccent);
      }
    }
  }

  void _copper(Canvas canvas, Size size, double cx, double panTop) {
    final h = size.height;
    final fl = _flask(canvas, size, cx, panTop);
    final powder = after ? const Color(0xFF2B2B2B) : const Color(0xFFB87333);
    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx, fl.bottom - fl.height * .05), width: fl.width * .62, height: fl.height * .08),
      fillP(powder),
    );
    drawLabel(canvas, after ? '氧化铜（黑色）' : '铜粉（红色）', Offset(fl.left - 8, fl.bottom - fl.height * .08), size: h * .06, anchor: 1);
    if (sealed) {
      _stopper(canvas, fl);
      _balloon(canvas, fl, 0, color: const Color(0xFFD8E4F2));
      if (!after) {
        _o2(canvas, Offset(fl.center.dx - fl.width * .12, fl.top + fl.height * .55), h * 0.055);
        _o2(canvas, Offset(fl.center.dx + fl.width * .16, fl.top + fl.height * .42), h * 0.055);
        drawLabel(canvas, '瓶里的空气（含氧气）', Offset(fl.right + 8, fl.top + fl.height * .45), size: h * .06, anchor: -1);
      } else {
        drawLabel(canvas, '氧气和铜结合成了氧化铜', Offset(size.width - 8, fl.top + fl.height * .45), size: h * .05, anchor: 1);
      }
    } else if (after) {
      for (var i = 0; i < 2; i++) {
        final p = (t + i / 2) % 1;
        _o2(canvas, Offset(fl.center.dx - fl.width * .1 + i * fl.width * .2, fl.top - h * .24 * (1 - p)), h * 0.055);
      }
      drawArrowDown(canvas, Offset(fl.center.dx, fl.top - h * .28), h * .2, kAccent);
      drawLabel(canvas, '空气里的氧气进来了', Offset(fl.right + 8, fl.top - h * .1), size: h * .06, anchor: -1, color: kAccent);
    }
  }

  void _iron(Canvas canvas, Size size, double cx, double panTop) {
    final h = size.height;
    final bw = size.width * .24;
    final bh = h * .46;
    final r = Rect.fromLTWH(cx - bw / 2, panTop - bh, bw, bh);
    drawBeaker(
      canvas,
      r,
      liquidColor: after ? const Color(0xFFCDE8C4) : const Color(0xFF7DB9F0),
      liquid: .6,
    );
    // 铁钉斜插在液体里
    final nailTop = Offset(cx + bw * .18, r.top + bh * .06);
    final nailBot = Offset(cx - bw * .12, r.bottom - bh * .1);
    canvas.drawLine(nailTop, nailBot, strokeP(const Color(0xFF8A94A3), 5));
    if (after) {
      // 表面镀上红色的铜（只在液面下的一段）
      final mid = Offset.lerp(nailTop, nailBot, .35)!;
      canvas.drawLine(mid, nailBot, strokeP(const Color(0xFFC0693A), 6));
      drawLabel(canvas, '铁钉上有红色的铜', Offset(r.left - 8, r.bottom - bh * .35), size: h * .06, anchor: 1);
      drawLabel(canvas, '溶液变成浅绿色', Offset(r.right + 8, r.bottom - bh * .3), size: h * .06, anchor: -1);
    } else {
      drawLabel(canvas, '铁钉', Offset(r.left - 8, r.bottom - bh * .35), size: h * .06, anchor: 1);
      drawLabel(canvas, '硫酸铜溶液（蓝色）', Offset(r.right + 8, r.bottom - bh * .3), size: h * .06, anchor: -1);
    }
  }

  void _magnesium(Canvas canvas, Size size, double cx, double panTop) {
    final h = size.height;
    // 陶土网上的镁条 / 白色氧化镁。
    final net = Rect.fromCenter(center: Offset(cx, panTop - h * .05), width: size.width * .26, height: h * .05);
    canvas.drawRRect(RRect.fromRectAndRadius(net, const Radius.circular(3)), fillP(const Color(0xFFCFCABD)));
    canvas.drawRRect(RRect.fromRectAndRadius(net, const Radius.circular(3)), strokeP(kGlass, 1.2));
    if (!after) {
      canvas.drawLine(Offset(cx - net.width * .3, net.top - 3), Offset(cx + net.width * .3, net.top - 6), strokeP(const Color(0xFFB7C0CC), 4));
      drawLabel(canvas, '镁条（银白色）', Offset(net.left - 8, net.top - h * .03), size: h * .06, anchor: 1);
      if (!sealed) {
        // 空气里的氧气（还没参加反应）
        for (var i = 0; i < 3; i++) {
          _o2(canvas, Offset(cx + net.width * (.6 + i * .12), net.top - h * (.1 + i * .08)), h * 0.051);
        }
        drawLabel(canvas, '空气里的氧气', Offset(cx + net.width * .52, net.top - h * .36), size: h * .06, anchor: -1);
      }
    } else {
      final pile = Path()
        ..moveTo(cx - net.width * .32, net.top)
        ..quadraticBezierTo(cx, net.top - h * .12, cx + net.width * .32, net.top)
        ..close();
      canvas.drawPath(pile, fillP(const Color(0xFFF7F7F2)));
      canvas.drawPath(pile, strokeP(const Color(0xFFB7C0CC), 1.2));
      drawLabel(canvas, '氧化镁（白色）', Offset(net.left - 8, net.top - h * .03), size: h * .06, anchor: 1);
      if (!sealed) {
        for (var i = 0; i < 2; i++) {
          final p = (t + i / 2) % 1;
          _o2(canvas, Offset(cx + net.width * (.65 - .2 * p), net.top - h * (.22 - .14 * p)), h * 0.051);
        }
        drawLabel(canvas, '氧气加入了反应', Offset(cx + net.width * .52, net.top - h * .36), size: h * .06, anchor: -1, color: kAccent);
      }
    }
    if (sealed) {
      // 密闭：罩一个钟罩，里面本来就有氧气。
      final bell = Rect.fromLTWH(net.left - 6, net.top - h * .4, net.width + 12, h * .4 + 2);
      canvas.drawRRect(
        RRect.fromRectAndCorners(bell, topLeft: Radius.circular(bell.width * .4), topRight: Radius.circular(bell.width * .4)),
        strokeP(kGlass, 2),
      );
      drawLabel(canvas, '密闭容器：氧气本来就在里面', Offset(bell.right + 8, bell.top + h * .1), size: h * .06, anchor: -1);
      if (!after) {
        _o2(canvas, Offset(bell.center.dx + bell.width * .15, bell.top + h * .14), h * 0.046);
      }
    }
  }

  @override
  bool shouldRepaint(_BalancePainter o) =>
      o.after != after || o.sealed != sealed || o.t != t || o.reading != reading || o.kase != kase;
}
