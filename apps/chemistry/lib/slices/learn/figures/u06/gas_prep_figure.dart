// 气体制取装置演示：选气体，看它用哪种发生装置；选收集方法，看收得满不满；拖动滑块看气体慢慢集满。
// 依据：课本 P152–P154（书页 145–147）二氧化碳的实验室制取；P50–P51（书页 43–44）氧气；P174（书页 167）氢气。
// 示意图，原子球与分子取自 atom_palette / micro_models。
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../micro_models.dart';
import '../draw_kit_u4_7.dart';
import '../figure_kit.dart';
import 'gas_prep_model.dart';

const List<GasInfo> kGasMenu = [gasCo2, gasO2, gasO2Heat, gasH2];
const List<String> kGasMenuLabels = ['二氧化碳', '氧气（过氧化氢）', '氧气（高锰酸钾）', '氢气'];

class GasPrepFigure extends StatefulWidget {
  const GasPrepFigure({
    super.key,
    this.gases = const [0],
    this.initialFill = 0.6,
    this.showTest = false,
    this.funnelAbove = false,
    this.chooseCollector = true,
    this.showFunnelChoice = false,
  });

  /// 菜单里可选的气体序号（对应 kGasMenu）。
  final List<int> gases;
  final double initialFill;

  /// 显示「验满」按钮：把燃着的木条放到瓶口。
  final bool showTest;
  final bool funnelAbove;
  final bool chooseCollector;

  /// 显示「长颈漏斗下端」的选择（实验活动：下端要伸入液面以下）。
  final bool showFunnelChoice;

  @override
  State<GasPrepFigure> createState() => _GasPrepFigureState();
}

class _GasPrepFigureState extends State<GasPrepFigure> {
  late int _gas = widget.gases.first;
  Collector? _col;
  late double _fill = widget.initialFill;
  bool _splint = false;
  late bool _funnelAbove = widget.funnelAbove;

  GasInfo get _g => kGasMenu[_gas];
  Collector get _c => _col ?? _g.validCollectors.first;

  String _note() {
    final g = _g;
    final b = StringBuffer('${g.reaction}：${generatorName(g.generator)}装置。')
      ..write(collectorVerdict(g, _c));
    if (widget.showFunnelChoice) {
      b.write(
        _funnelAbove
            ? ' 长颈漏斗下端在液面以上，气体会从漏斗跑掉！'
            : ' 长颈漏斗下端伸入液面以下，气体出不去，只能走导管。',
      );
    }
    if (_splint && widget.showTest) {
      b.write(
        _fill >= .95 && g.validCollectors.contains(_c)
            ? ' 木条熄灭了：已集满。'
            : ' 木条还在燃烧：还没集满。',
      );
    }
    return b.toString();
  }

  @override
  Widget build(BuildContext context) {
    final g = _g;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        FigurePanel(
          caption: '示意图：发生装置选「固液常温型」还是「固体加热型」，由反应物状态和条件决定',
          child: CustomPaint(
            size: Size.infinite,
            painter: _GasPainter(
              gas: g,
              collector: _c,
              fill: _fill,
              splint: _splint && widget.showTest,
              funnelAbove: _funnelAbove,
            ),
          ),
        ),
        if (widget.gases.length > 1) ...[
          const SizedBox(height: 6),
          FigureChips(
            keyPrefix: 'gas-gas',
            labels: [for (final i in widget.gases) kGasMenuLabels[i]],
            selected: widget.gases.indexOf(_gas),
            onSelected: (i) => setState(() {
              _gas = widget.gases[i];
              _col = null;
            }),
          ),
        ],
        if (widget.chooseCollector) ...[
          const SizedBox(height: 4),
          FigureChips(
            keyPrefix: 'gas-col',
            labels: [for (final c in Collector.values) collectorName(c)],
            selected: Collector.values.indexOf(_c),
            onSelected: (i) => setState(() => _col = Collector.values[i]),
          ),
        ],
        if (widget.showFunnelChoice) ...[
          const SizedBox(height: 4),
          FigureChips(
            keyPrefix: 'gas-funnel',
            labels: const ['漏斗下端在液面以下', '漏斗下端在液面以上'],
            selected: _funnelAbove ? 1 : 0,
            onSelected: (i) => setState(() => _funnelAbove = i == 1),
          ),
        ],
        FigureSlider(
          label: '收集',
          value: _fill,
          display: '${(_fill * 100).round()}%',
          onChanged: (v) => setState(() => _fill = v),
        ),
        if (widget.showTest)
          FigureChips(
            keyPrefix: 'gas-test',
            labels: const ['不验满', '验满：燃着的木条放瓶口'],
            selected: _splint ? 1 : 0,
            onSelected: (i) => setState(() => _splint = i == 1),
          ),
        FigureNote(_note()),
      ],
    );
  }
}

class _GasPainter extends CustomPainter {
  _GasPainter({
    required this.gas,
    required this.collector,
    required this.fill,
    required this.splint,
    required this.funnelAbove,
  });

  final GasInfo gas;
  final Collector collector;
  final double fill;
  final bool splint;
  final bool funnelAbove;

  MolSpec get _mol => switch (gas.formula) {
    'CO₂' => MolSpec.co2(),
    'O₂' => MolSpec.diatomic('O', 'O'),
    _ => MolSpec.diatomic('H', 'H'),
  };

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final Offset outlet;
    if (gas.generator == Generator.solidLiquidCold) {
      outlet = _flaskGenerator(canvas, w, h);
    } else {
      outlet = _heatGenerator(canvas, w, h);
    }
    _collectorScene(canvas, w, h, outlet);
    drawLabel(canvas, gas.name, Offset(w * .04, h * .07), size: h * .07, bold: true, anchor: -1);
  }

  Offset _flaskGenerator(Canvas canvas, double w, double h) {
    final fl = Rect.fromLTWH(w * .1, h * .52, w * .24, h * .4);
    drawConical(canvas, fl, liquid: .42);
    // 固体药品
    // 块状固体（石灰石、锌粒）：几块不规则的碎块，带描边
    final chunk = gas.formula == 'H₂' ? const Color(0xFF8C98A8) : const Color(0xFFE9E4D6);
    final cy = fl.bottom - fl.height * .075;
    final u = fl.width * .09;
    for (final (dx, dy, sc) in const [(-2.2, 0.0, 1.0), (-.8, -.5, 1.2), (.7, 0.0, 1.0), (2.1, .1, .85), (-.1, .45, .8)]) {
      final c = Offset(fl.center.dx + dx * u, cy + dy * u);
      final path = Path()
        ..moveTo(c.dx - u * sc, c.dy + u * .5 * sc)
        ..lineTo(c.dx - u * .7 * sc, c.dy - u * .6 * sc)
        ..lineTo(c.dx + u * .2 * sc, c.dy - u * .8 * sc)
        ..lineTo(c.dx + u * sc, c.dy - u * .1 * sc)
        ..lineTo(c.dx + u * .8 * sc, c.dy + u * .6 * sc)
        ..close();
      canvas.drawPath(path, fillP(chunk));
      canvas.drawPath(path, strokeP(const Color(0xFF8A8576), 1.2));
    }
    // 气泡
    for (var i = 0; i < 4; i++) {
      canvas.drawCircle(Offset(fl.center.dx + (i - 1.5) * fl.width * .1, fl.bottom - fl.height * (.14 + .06 * i)), 2.5, strokeP(Colors.white, 1.2));
    }
    // 橡胶塞
    final neckW = fl.width * .26;
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(fl.center.dx, fl.top + 2), width: neckW * 1.25, height: neckW * .5), const Radius.circular(3)),
      fillP(const Color(0xFFB07A4F)),
    );
    // 长颈漏斗：下端在液面以下（或以上）
    final fx = fl.center.dx - neckW * .22;
    final liquidTop = fl.bottom - fl.height * .42;
    final endY = funnelAbove ? liquidTop - fl.height * .12 : fl.bottom - fl.height * .1;
    canvas.drawLine(Offset(fx, h * .2), Offset(fx, endY), strokeP(kGlass, 2.2));
    final cone = Path()
      ..moveTo(fx - w * .035, h * .2 - h * .09)
      ..lineTo(fx + w * .035, h * .2 - h * .09)
      ..lineTo(fx + 3, h * .2)
      ..lineTo(fx - 3, h * .2)
      ..close();
    canvas.drawPath(cone, fillP(const Color(0x55A9D8F2)));
    canvas.drawPath(cone, strokeP(kGlass, 2));
    drawLabel(canvas, '长颈漏斗', Offset(fx + w * .05, h * .17), size: h * .052, anchor: -1);
    if (funnelAbove) {
      // 气体从漏斗里跑出去
      for (var i = 0; i < 3; i++) {
        _gasBall(canvas, Offset(fx + w * .06 + i * 16, h * .2 - i * h * .045), h * .00034);
      }
    }
    // 导管：从塞子右侧出来
    final o = Offset(fl.center.dx + neckW * .2, h * .44);
    // 导管只在塞子下面露出一小段（课本图 6-19），向上穿出塞子再弯向集气瓶
    canvas.drawLine(Offset(o.dx, fl.top + neckW * .25 + h * .03), o, strokeP(kGlass, 2.2));
    return o;
  }

  Offset _heatGenerator(Canvas canvas, double w, double h) {
    // 试管斜放，管口略向下。
    canvas.save();
    canvas.translate(w * .22, h * .58);
    canvas.rotate(.2);
    final tube = RRect.fromRectAndCorners(
      Rect.fromLTWH(-w * .14, -h * .08, w * .28, h * .16),
      topLeft: const Radius.circular(3),
      topRight: const Radius.circular(3),
      bottomLeft: Radius.circular(h * .08),
      bottomRight: const Radius.circular(3),
    );
    canvas.drawRRect(tube, fillP(const Color(0x22A9D8F2)));
    canvas.drawRRect(tube, strokeP(kGlass, 2));
    canvas.drawRect(Rect.fromLTWH(-w * .12, h * .01, w * .1, h * .055), fillP(const Color(0xFF5B2A6E)));
    // 棉花
    canvas.drawOval(Rect.fromCenter(center: Offset(w * .08, 0), width: w * .04, height: h * .1), fillP(Colors.white));
    // 塞子
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(w * .13, -h * .045, w * .03, h * .09), const Radius.circular(3)),
      fillP(const Color(0xFFB07A4F)),
    );
    canvas.restore();
    drawLamp(canvas, Offset(w * .1, h * .93), h * .13);
    drawLabel(canvas, '棉花', Offset(w * .27, h * .4), size: h * .05);
    final o = Offset(w * .36, h * .62);
    canvas.drawLine(Offset(w * .22 + w * .15, h * .58 + .2 * w * .15), o, strokeP(kGlass, 2.2));
    return o;
  }

  void _gasBall(Canvas canvas, Offset c, double scale) =>
      drawMol(canvas, _mol, c, scale);

  void _collectorScene(Canvas canvas, double w, double h, Offset outlet) {
    final tubeP = strokeP(kGlass, 2.2);
    final jarX = w * .76;
    final jarW = w * .18;
    final ok = gas.validCollectors.contains(collector);
    final down = collector == Collector.downAir;
    final jarTop = down ? h * .27 : h * .46;
    final jarBot = down ? h * .67 : h * .86;
    final jar = Rect.fromLTWH(jarX - jarW / 2, jarTop, jarW, jarBot - jarTop);
    final mol = _mol;
    final ms = h * .00034; // 分子的 pm → 像素
    switch (collector) {
      case Collector.upAir:
        canvas.drawLine(outlet, Offset(jarX, outlet.dy), tubeP);
        canvas.drawLine(Offset(jarX, outlet.dy), Offset(jarX, jarBot - h * .06), tubeP);
        // 水平段中间接一节乳胶管（深色），课本图 6-19 如此画
        final hoseX = (outlet.dx + jarX) / 2;
        canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(hoseX, outlet.dy), width: w * .06, height: 7), const Radius.circular(3)),
          fillP(const Color(0xFF4A5A6E)),
        );
        _jarOpenUp(canvas, jar);
        // 玻璃片只盖住一部分瓶口，留出导管的位置
        canvas.drawLine(
          Offset(jarX + jarW * .1, jarTop - 1.5),
          Offset(jar.right + jarW * .05, jarTop - 1.5),
          strokeP(const Color(0xFF9FB4C8), 3),
        );
        _airDots(canvas, jar, fill, fromBottom: true);
        _stack(canvas, jar, mol, ms, ok ? fill : 0, fromBottom: true);
        if (!ok) _escape(canvas, Offset(jarX, jarTop), up: true);
        _splintAt(canvas, Offset(jarX, jarTop), fill, ok);
      case Collector.downAir:
        final under = h * .9;
        canvas.drawLine(outlet, Offset(w * .6, outlet.dy), tubeP);
        canvas.drawLine(Offset(w * .6, outlet.dy), Offset(w * .6, under), tubeP);
        canvas.drawLine(Offset(w * .6, under), Offset(jarX, under), tubeP);
        canvas.drawLine(Offset(jarX, under), Offset(jarX, jarTop + h * .05), tubeP);
        _jarOpenDown(canvas, jar);
        _airDots(canvas, jar, fill, fromBottom: false);
        _stack(canvas, jar, mol, ms, ok ? fill : 0, fromBottom: false);
        if (!ok) _escape(canvas, Offset(jarX, jarBot + h * .01), up: false);
        _splintAt(canvas, Offset(jarX, jarBot), fill, ok, below: true);
      case Collector.water:
        final trough = Rect.fromLTWH(w * .58, h * .74, w * .38, h * .18);
        canvas.drawRRect(RRect.fromRectAndRadius(trough, const Radius.circular(6)), fillP(kWater));
        canvas.drawRRect(RRect.fromRectAndRadius(trough, const Radius.circular(6)), strokeP(kGlass, 2));
        canvas.drawLine(outlet, Offset(w * .6, outlet.dy), tubeP);
        canvas.drawLine(Offset(w * .6, outlet.dy), Offset(w * .6, h * .86), tubeP);
        canvas.drawLine(Offset(w * .6, h * .86), Offset(jarX, h * .86), tubeP);
        canvas.drawLine(Offset(jarX, h * .86), Offset(jarX, jarTop + h * .1), tubeP);
        // 倒扣的集气瓶，瓶里原来是水，气体把水排出去。
        final jr = Rect.fromLTWH(jarX - jarW / 2, h * .38, jarW, h * .42);
        final f = ok ? fill : fill * .25;
        canvas.save();
        canvas.clipRect(jr);
        canvas.drawRect(jr, fillP(const Color(0x33A9D8F2)));
        final waterTop = jr.top + jr.height * f;
        canvas.drawRect(Rect.fromLTRB(jr.left, waterTop, jr.right, jr.bottom), fillP(kWater));
        canvas.restore();
        canvas.drawPath(
          Path()
            ..moveTo(jr.left, jr.bottom)
            ..lineTo(jr.left, jr.top + 6)
            ..quadraticBezierTo(jr.left, jr.top, jr.left + 6, jr.top)
            ..lineTo(jr.right - 6, jr.top)
            ..quadraticBezierTo(jr.right, jr.top, jr.right, jr.top + 6)
            ..lineTo(jr.right, jr.bottom),
          strokeP(kGlass, 2),
        );
        // 瓶顶集到的气体
        var n = 0;
        for (var y = jr.top + h * .07; y < waterTop - h * .04 && n < 12; y += h * .1) {
          for (final dx in [-.3, .3]) {
            drawMol(canvas, mol, Offset(jarX + dx * jarW, y), ms);
            n++;
          }
        }
        if (!ok) {
          // 气体溶进水里：水里没有多少气泡，也收不到气
          drawLabel(canvas, '溶于水，收不到', Offset(jarX, h * .3), size: h * .05, color: kAccent);
        }
        _splintAt(canvas, Offset(jarX, jr.bottom), fill, ok, below: true);
    }
    final label = collectorName(collector);
    drawLabel(canvas, label, Offset(w * .76, h * .12 + h * .02), size: h * .06, bold: true);
  }

  void _jarOpenUp(Canvas canvas, Rect r) {
    canvas.drawPath(
      Path()
        ..moveTo(r.left, r.top)
        ..lineTo(r.left, r.bottom - 8)
        ..quadraticBezierTo(r.left, r.bottom, r.left + 8, r.bottom)
        ..lineTo(r.right - 8, r.bottom)
        ..quadraticBezierTo(r.right, r.bottom, r.right, r.bottom - 8)
        ..lineTo(r.right, r.top),
      strokeP(kGlass, 2),
    );
    canvas.drawLine(Offset(r.left - 4, r.top), Offset(r.right + 4, r.top), strokeP(kGlass, 2));
  }

  void _jarOpenDown(Canvas canvas, Rect r) {
    canvas.drawPath(
      Path()
        ..moveTo(r.left, r.bottom)
        ..lineTo(r.left, r.top + 8)
        ..quadraticBezierTo(r.left, r.top, r.left + 8, r.top)
        ..lineTo(r.right - 8, r.top)
        ..quadraticBezierTo(r.right, r.top, r.right, r.top + 8)
        ..lineTo(r.right, r.bottom),
      strokeP(kGlass, 2),
    );
  }

  /// 瓶里原有的空气：浅灰小点，被气体挤走的部分不画。
  void _airDots(Canvas canvas, Rect jar, double f, {required bool fromBottom}) {
    final rnd = math.Random(3);
    for (var i = 0; i < 26; i++) {
      final x = jar.left + 6 + rnd.nextDouble() * (jar.width - 12);
      final yy = rnd.nextDouble();
      // yy=0 在瓶口一侧；气体从另一侧（fromBottom=向上排 → 瓶底）往口一侧填。
      final frac = fromBottom ? 1 - yy : yy; // 离气体起点的比例
      if (frac < f) continue;
      final y = jar.top + 8 + yy * (jar.height - 16);
      canvas.drawCircle(Offset(x, y), 2, fillP(const Color(0x66808C9A)));
    }
  }

  void _stack(Canvas canvas, Rect jar, MolSpec mol, double s, double f, {required bool fromBottom}) {
    final rows = 4;
    final shown = (rows * f.clamp(0, 1)).ceil();
    for (var r = 0; r < shown; r++) {
      for (final dx in [-.26, .26]) {
        final y = fromBottom
            ? jar.bottom - jar.height * (.1 + r * .2)
            : jar.top + jar.height * (.1 + r * .2);
        drawMol(canvas, mol, Offset(jar.center.dx + dx * jar.width, y), s * .62);
      }
    }
  }

  void _escape(Canvas canvas, Offset mouth, {required bool up}) {
    for (var i = 0; i < 3; i++) {
      drawMol(canvas, _mol, Offset(mouth.dx + (i - 1) * 16, mouth.dy + (up ? -1 : 1) * (14 + i * 18)), 0.09);
    }
  }

  void _splintAt(Canvas canvas, Offset mouth, double f, bool ok, {bool below = false}) {
    if (!splint) return;
    final full = f >= .95 && ok;
    final dy = below ? 18.0 : -18.0;
    canvas.drawLine(mouth.translate(18, dy * 2.4), mouth.translate(-2, dy), strokeP(const Color(0xFF8B5E3C), 3));
    if (!full) {
      final p = mouth.translate(-4, dy - (below ? -6 : 8));
      canvas.drawOval(Rect.fromCenter(center: p, width: 9, height: 14), fillP(const Color(0xFFFFB02E)));
    }
  }

  @override
  bool shouldRepaint(_GasPainter o) =>
      o.gas != gas || o.collector != collector || o.fill != fill || o.splint != splint || o.funnelAbove != funnelAbove;
}
