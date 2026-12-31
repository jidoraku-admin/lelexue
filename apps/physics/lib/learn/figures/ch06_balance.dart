// 第 6 章托盘天平配图。
// 课本依据：人教版八年级上册第六章第 1 节「质量」中「质量的测量」（托盘天平的结构与使用方法）：
//  放平后把游码移到标尺左端的零刻线处，调节平衡螺母使横梁平衡；左盘放被测物体，右盘加减砝码并移动游码；
//  物体的质量 = 右盘砝码的总质量 + 游码在标尺上所对的刻度值（以游码左侧对齐的刻线为准）。
// 这架天平：标尺 0～5 g，分度值 0.2 g，即 25 小格。质量一律用 0.1 g 的整数计算，避免小数误差。
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'ch06_common.dart';

/// 砝码盒（g）。
const List<int> kTrayWeights = [100, 50, 20, 20, 10, 5];

/// 标尺最大 5.0 g、每小格 0.2 g（单位 0.1 g）。
const int kRiderMax = 50;
const int kRiderStep = 2;

/// 游码左侧所对刻度（0.1 g）→ 标尺上的横坐标；[left]、[width] 为标尺零刻线位置与总长。
double riderX(int tenths, {required double left, required double width}) =>
    left + width * tenths / kRiderMax;

/// 横坐标 → 最近刻线的读数（0.1 g），用来核对刻线与读数互逆。
int riderReadAt(double x, {required double left, required double width}) =>
    (((x - left) / width * kRiderMax / kRiderStep).round() * kRiderStep).clamp(
      0,
      kRiderMax,
    );

/// 右边一侧的总读数（0.1 g）= 砝码 + 游码。
int balanceReading({required int weightsG, required int riderTenths}) =>
    weightsG * 10 + riderTenths;

String gramText(int tenths) => '${(tenths / 10).toStringAsFixed(1)} g';

/// 横梁倾角（弧度）：左边重为正（左盘下沉、指针偏左），平衡为 0；差得多就偏得多，限幅。
double trayAngle(int diffTenths) {
  if (diffTenths == 0) return 0;
  final a = 0.05 + 0.09 * math.min(1, diffTenths.abs() / 200);
  return diffTenths > 0 ? a : -a;
}

String balanceReadLine({
  required int objectTenths,
  required int weightsG,
  required int riderTenths,
}) {
  final sum = balanceReading(weightsG: weightsG, riderTenths: riderTenths);
  final head = '右盘砝码 $weightsG g，游码 ${gramText(riderTenths)}。';
  if (sum == objectTenths) {
    return '$head指针指在中央，天平平衡：'
        '物体质量 = $weightsG g + ${gramText(riderTenths)} = ${gramText(sum)}。';
  }
  return sum < objectTenths
      ? '$head指针偏左，左盘重：加砝码或把游码向右移。'
      : '$head指针偏右，右盘重：减砝码或把游码向左移。';
}

/// 调平：指针偏哪边，平衡螺母就向另一边调。
String levelLine(int diff) => diff == 0
    ? '指针指在分度盘中央，天平调平了，可以开始称量。'
    : diff > 0
    ? '指针偏左，平衡螺母要向右调。'
    : '指针偏右，平衡螺母要向左调。';

typedef PanDraw = void Function(Canvas canvas, Offset panCenter);

enum TrayPart { pan, scale, rider, pointer, nut, weights }

/// 画一架托盘天平（设计区域 328×180）。[pan] 回调的坐标是盘面中心。
void drawTrayBalance(
  Canvas canvas, {
  required double angle,
  int riderTenths = 0,
  double nutShift = 0,
  PanDraw? left,
  PanDraw? right,
  TrayPart? highlight,
}) {
  const c = Offset(164, 138);
  const arm = 100.0;
  final line = strokeOf(kCh06Line);
  Color pick(TrayPart p, Color normal) => highlight == p ? kCh06Accent : normal;

  // 底座与支柱。
  canvas.drawRRect(
    RRect.fromLTRBR(54, 160, 274, 174, const Radius.circular(5)),
    fillOf(const Color(0xFF607D8B)),
  );
  canvas.drawPath(
    Path()
      ..moveTo(150, 160)
      ..lineTo(158, 138)
      ..lineTo(170, 138)
      ..lineTo(178, 160)
      ..close(),
    fillOf(const Color(0xFF607D8B)),
  );
  // 分度盘：固定在支柱上，中央一条长刻线。
  final dial = Rect.fromCenter(
    center: const Offset(164, 62),
    width: 66,
    height: 22,
  );
  canvas.drawLine(
    const Offset(164, 130),
    const Offset(164, 73),
    strokeOf(kCh06Metal, 5),
  );
  canvas.drawRRect(
    RRect.fromRectAndRadius(dial, const Radius.circular(4)),
    fillOf(Colors.white),
  );
  canvas.drawRRect(
    RRect.fromRectAndRadius(dial, const Radius.circular(4)),
    strokeOf(
      pick(TrayPart.pointer, kCh06Line),
      highlight == TrayPart.pointer ? 2.5 : 1.5,
    ),
  );
  for (var i = -5; i <= 5; i++) {
    canvas.drawLine(
      Offset(164 + i * 5.5, 53),
      Offset(164 + i * 5.5, i == 0 ? 64 : 59),
      strokeOf(kCh06Ink, i == 0 ? 2 : 1),
    );
  }

  // 盘：始终水平，随横梁两端升降。
  for (final s in const [-1, 1]) {
    final end =
        c + Offset(s * arm * math.cos(angle), -s * arm * math.sin(angle));
    final pan = end + const Offset(0, -36);
    canvas.drawLine(end, pan, strokeOf(kCh06Metal, 5));
    final r = RRect.fromRectAndRadius(
      Rect.fromCenter(center: pan + const Offset(0, 3), width: 88, height: 6),
      const Radius.circular(3),
    );
    canvas.drawRRect(r, fillOf(pick(TrayPart.pan, kCh06Metal)));
    canvas.drawRRect(r, line);
    (s < 0 ? left : right)?.call(canvas, pan);
  }

  // 横梁、标尺、游码、平衡螺母、指针一起转。
  canvas.save();
  canvas.translate(c.dx, c.dy);
  canvas.rotate(-angle);
  canvas.drawLine(
    const Offset(-134, 0),
    const Offset(134, 0),
    strokeOf(kCh06Line, 3),
  );
  for (final s in const [-1, 1]) {
    final r = Rect.fromCenter(
      center: Offset(s * 122 + nutShift, 0),
      width: 9,
      height: 15,
    );
    canvas.drawRect(r, fillOf(pick(TrayPart.nut, kCh06Brass)));
    canvas.drawRect(r, line);
  }
  final beam = const Rect.fromLTRB(-108, -8, 108, 8);
  canvas.drawRect(beam, fillOf(const Color(0xFFECEFF1)));
  canvas.drawRect(
    beam,
    strokeOf(
      pick(TrayPart.scale, kCh06Line),
      highlight == TrayPart.scale ? 2.5 : 1.5,
    ),
  );
  for (var t = 0; t <= kRiderMax; t += kRiderStep) {
    final x = riderX(t, left: -75, width: 150);
    canvas.drawLine(
      Offset(x, 8),
      Offset(x, t % 10 == 0 ? -1 : 3),
      strokeOf(kCh06Ink, 0.8),
    );
  }
  final rx = riderX(riderTenths, left: -75, width: 150);
  final rider = Rect.fromLTRB(rx, -11, rx + 9, 4);
  canvas.drawRect(rider, fillOf(pick(TrayPart.rider, kCh06Brass)));
  canvas.drawRect(rider, line);
  canvas.drawLine(
    const Offset(0, -8),
    const Offset(0, -76),
    strokeOf(pick(TrayPart.pointer, kCh06Ink), 2),
  );
  canvas.restore();
}

/// 一个砝码；返回它的宽。
double drawWeight(Canvas canvas, int g, Offset bottomLeft, {Color? color}) {
  final (w, h) = switch (g) {
    100 => (26.0, 25.0),
    50 => (22.0, 23.0),
    20 => (19.0, 20.0),
    10 => (18.0, 18.0),
    _ => (14.0, 17.0),
  };
  final body = Rect.fromLTWH(bottomLeft.dx, bottomLeft.dy - h, w, h);
  final knob = Rect.fromLTWH(body.center.dx - 3, body.top - 5, 6, 5);
  for (final r in [body, knob]) {
    canvas.drawRect(r, fillOf(color ?? kCh06Brass));
    canvas.drawRect(r, strokeOf(kCh06Ink, 1));
  }
  drawLabel(canvas, '$g', body.center);
  return w;
}

/// 盘里的砝码：每排最多 3 个，重的在下。
void drawWeightsOnPan(Canvas canvas, Offset pan, List<int> ws) {
  for (var row = 0; row * 3 < ws.length; row++) {
    final part = ws.skip(row * 3).take(3).toList();
    final total = part.length * 24.0;
    for (var i = 0; i < part.length; i++) {
      drawWeight(
        canvas,
        part[i],
        pan + Offset(-total / 2 + i * 25, -row * 31.0),
      );
    }
  }
}

void _apple(Canvas canvas, Offset pan) {
  final o = pan + const Offset(0, -19);
  canvas.drawOval(
    Rect.fromCenter(center: o, width: 42, height: 38),
    fillOf(const Color(0xFF9CCC65)),
  );
  canvas.drawOval(
    Rect.fromCenter(center: o, width: 42, height: 38),
    strokeOf(kCh06Ink, 1.2),
  );
  canvas.drawLine(
    o + const Offset(0, -17),
    o + const Offset(4, -27),
    strokeOf(kCh06Wood, 3),
  );
}

/// 放大的标尺：游码左侧对着的刻线就是读数。
void _drawBigScale(Canvas canvas, int rider, double top) {
  const left = 18.0, width = 280.0;
  canvas.drawRect(
    Rect.fromLTRB(6, top, 324, top + 46),
    fillOf(const Color(0xFFFFF6E0)),
  );
  canvas.drawRect(Rect.fromLTRB(6, top, 324, top + 46), strokeOf(kCh06Line, 1));
  for (var t = 0; t <= kRiderMax; t += kRiderStep) {
    final x = riderX(t, left: left, width: width);
    canvas.drawLine(
      Offset(x, top),
      Offset(x, top + (t % 10 == 0 ? 18 : 10)),
      strokeOf(kCh06Ink, 1),
    );
    if (t % 10 == 0) {
      drawLabel(canvas, '${t ~/ 10}', Offset(x, top + 30), size: 14.5);
    }
  }
  drawLabel(canvas, 'g', Offset(314, top + 30), size: 14.5);
  final x = riderX(rider, left: left, width: width);
  final body = Rect.fromLTRB(x, top - 20, x + 22, top);
  canvas.drawRect(body, fillOf(kCh06Brass));
  canvas.drawRect(body, strokeOf(kCh06Ink, 1));
  canvas.drawLine(
    Offset(x, top - 20),
    Offset(x, top + 20),
    strokeOf(kCh06Accent, 2.2),
  );
}

/// 6.1 第 2 屏：认识托盘天平。点部件，图上对应部分变色。
class Ch06BalancePartsFigure extends StatefulWidget {
  const Ch06BalancePartsFigure({super.key});

  @override
  State<Ch06BalancePartsFigure> createState() => _PartsState();
}

const List<(String, String)> kTrayParts = [
  ('托盘', '托盘：左盘放被测物体，右盘放砝码。'),
  ('标尺', '标尺：这架天平的标尺从 0 到 5 g，每小格 0.2 g。'),
  ('游码', '游码：向右移动，相当于往右盘加小砝码；用之前先归零。'),
  ('指针', '指针和分度盘：指针指在分度盘中央，横梁就平衡了。'),
  ('平衡螺母', '平衡螺母：称量前用它把横梁调平，称量时不再动它。'),
  ('砝码盒', '砝码盒：砝码要用镊子夹取，不能用手拿。'),
];

class _PartsState extends State<Ch06BalancePartsFigure> {
  int _i = 0;

  void _draw(Canvas canvas) {
    final part = TrayPart.values[_i];
    drawTrayBalance(canvas, angle: 0, highlight: part);
    void tag(TrayPart p, String s, Offset at) => drawLabel(
      canvas,
      s,
      at,
      size: 14.5,
      color: p == part ? kCh06Accent : kCh06Ink,
      bold: p == part,
    );
    tag(TrayPart.pan, '左盘', const Offset(64, 88));
    tag(TrayPart.pan, '右盘', const Offset(264, 88));
    tag(TrayPart.pointer, '分度盘', const Offset(164, 40));
    tag(TrayPart.pointer, '指针', const Offset(184, 92));
    tag(TrayPart.nut, '平衡螺母', const Offset(302, 156));
    tag(TrayPart.scale, '标尺', const Offset(206, 119));
    tag(TrayPart.rider, '游码', const Offset(98, 119));
    // 砝码盒与镊子。
    final hot = part == TrayPart.weights;
    canvas.drawRRect(
      RRect.fromLTRBR(64, 214, 252, 230, const Radius.circular(3)),
      fillOf(hot ? kCh06Accent : const Color(0xFF8D6E63)),
    );
    var x = 74.0;
    for (final w in kTrayWeights) {
      x += drawWeight(canvas, w, Offset(x, 216)) + 9;
    }
    tag(TrayPart.weights, '砝码盒', const Offset(34, 222));
    final tw = strokeOf(hot ? kCh06Accent : kCh06Line, 2.5);
    canvas.drawLine(const Offset(266, 218), const Offset(312, 192), tw);
    canvas.drawLine(const Offset(266, 218), const Offset(314, 201), tw);
    tag(TrayPart.weights, '镊子', const Offset(304, 226));
  }

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Ch06Canvas(
        key: const Key('ch06-parts-canvas'),
        label: '托盘天平的结构：左右托盘、标尺和游码、指针和分度盘、平衡螺母，旁边是砝码盒和镊子',
        height: 206,
        crop: 28,
        draw: _draw,
      ),
      Ch06Chips(
        id: 'ch06-part',
        labels: [for (final p in kTrayParts) p.$1],
        selected: _i,
        onSelected: (i) => setState(() => _i = i),
      ),
      Ch06Readout(kTrayParts[_i].$2, key: const Key('ch06-part-readout')),
    ],
  );
}

/// 6.1 第 3 屏：左盘物体，加减砝码、拖游码到平衡，再读出质量。
class Ch06BalanceReadFigure extends StatefulWidget {
  const Ch06BalanceReadFigure({super.key});

  /// 被测物体 62.4 g。
  static const int objectTenths = 624;

  @override
  State<Ch06BalanceReadFigure> createState() => _ReadState();
}

class _ReadState extends State<Ch06BalanceReadFigure> {
  /// 砝码盒里第几个砝码在右盘。
  final Set<int> _on = {1, 4};
  int _rider = 0;

  int get _w => _on.fold(0, (a, i) => a + kTrayWeights[i]);

  @override
  Widget build(BuildContext context) {
    final diff =
        Ch06BalanceReadFigure.objectTenths -
        balanceReading(weightsG: _w, riderTenths: _rider);
    final ws = [
      for (var i = 0; i < kTrayWeights.length; i++)
        if (_on.contains(i)) kTrayWeights[i],
    ];
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Ch06Canvas(
          key: const Key('ch06-read-canvas'),
          label: '托盘天平：左盘一个水果，右盘是砝码，下方是放大的标尺，游码左侧对着的刻线就是游码读数',
          height: 222,
          crop: 28,
          draw: (canvas) {
            drawTrayBalance(
              canvas,
              angle: trayAngle(diff),
              riderTenths: _rider,
              left: _apple,
              right: (c, p) => drawWeightsOnPan(c, p, ws),
            );
            _drawBigScale(canvas, _rider, 200);
          },
        ),
        const Text('点砝码，把它放进或拿出右盘：'),
        Wrap(
          spacing: 4,
          children: [
            for (var i = 0; i < kTrayWeights.length; i++)
              FilterChip(
                key: Key('ch06-weight-$i'),
                label: Text('${kTrayWeights[i]} g'),
                showCheckmark: false,
                visualDensity: VisualDensity.compact,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                labelPadding: const EdgeInsets.symmetric(horizontal: 2),
                selected: _on.contains(i),
                onSelected: (v) =>
                    setState(() => v ? _on.add(i) : _on.remove(i)),
              ),
          ],
        ),
        Row(
          children: [
            const Text('拖游码：'),
            Expanded(
              child: Slider(
                key: const Key('ch06-rider'),
                max: kRiderMax.toDouble(),
                divisions: kRiderMax ~/ kRiderStep,
                value: _rider.toDouble(),
                label: gramText(_rider),
                semanticFormatterCallback: (v) =>
                    '游码 ${gramText(v.round())}',
                onChanged: (v) => setState(
                  () => _rider = (v / kRiderStep).round() * kRiderStep,
                ),
              ),
            ),
          ],
        ),
        Ch06Readout(
          balanceReadLine(
            objectTenths: Ch06BalanceReadFigure.objectTenths,
            weightsG: _w,
            riderTenths: _rider,
          ),
          key: const Key('ch06-read-readout'),
        ),
      ],
    );
  }
}

/// 6.1 要点屏：称量前调平。游码在零刻线，拖平衡螺母让指针回到中央。
class Ch06BalanceLevelFigure extends StatefulWidget {
  const Ch06BalanceLevelFigure({super.key});

  @override
  State<Ch06BalanceLevelFigure> createState() => _LevelState();
}

class _LevelState extends State<Ch06BalanceLevelFigure> {
  /// 螺母位置（格），调到 +2 格时平衡。
  int _nut = -1;

  int get _diff => 2 - _nut;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Ch06Canvas(
        key: const Key('ch06-level-canvas'),
        label: '空的托盘天平，游码在零刻线，看指针在分度盘上偏向哪边，再调平衡螺母',
        height: 134,
        crop: 46,
        draw: (c) => drawTrayBalance(
          c,
          angle: _diff * 0.03,
          nutShift: _nut * 1.6,
          highlight: TrayPart.nut,
        ),
      ),
      const Text('盘里什么都不放，游码归零。拖一拖平衡螺母：'),
      Slider(
        key: const Key('ch06-nut'),
        min: -3,
        max: 5,
        divisions: 8,
        value: _nut.toDouble(),
        semanticFormatterCallback: (v) => '平衡螺母第 ${v.round() + 4} 个位置',
        onChanged: (v) => setState(() => _nut = v.round()),
      ),
      Ch06Readout(levelLine(_diff), key: const Key('ch06-level-readout')),
    ],
  );
}

/// 6.1、6.2 第 1 屏：两个物体放上天平比质量。
/// 6.1：一块铁和一块棉花；6.2：同样大小的铁块和木块（课本 6.2 开头的比较）。
class Ch06BalanceCompareFigure extends StatefulWidget {
  const Ch06BalanceCompareFigure({super.key, required this.withWood});

  /// true：同样大小的铁块和木块；false：铁块和棉花。
  final bool withWood;

  @override
  State<Ch06BalanceCompareFigure> createState() => _CompareState();
}

class _CompareState extends State<Ch06BalanceCompareFigure> {
  bool _placed = false;

  String get _other => widget.withWood ? '木块' : '棉花';

  void _iron(Canvas c, Offset p) {
    drawBlock(
      c,
      Rect.fromLTRB(p.dx - 18, p.dy - 36, p.dx + 18, p.dy),
      kCh06Iron,
    );
    drawLabel(c, '铁块', p + const Offset(0, -18), color: Colors.white, size: 14.5);
  }

  void _second(Canvas c, Offset p) {
    if (widget.withWood) {
      drawBlock(
        c,
        Rect.fromLTRB(p.dx - 18, p.dy - 36, p.dx + 18, p.dy),
        kCh06Wood,
      );
    } else {
      const puffs = [
        (-18.0, -13.0),
        (0.0, -13.0),
        (18.0, -13.0),
        (-10.0, -27.0),
        (10.0, -27.0),
      ];
      for (final pass in [strokeOf(kCh06Glass, 2.5), fillOf(Colors.white)]) {
        for (final (x, y) in puffs) {
          c.drawCircle(p + Offset(x, y), 13, pass);
        }
      }
    }
    drawLabel(c, _other, p + const Offset(0, -18), size: 14.5);
  }

  @override
  Widget build(BuildContext context) {
    final same = widget.withWood ? '同样大小的' : '';
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Ch06Canvas(
          key: const Key('ch06-compare-canvas'),
          label: _placed
              ? '天平左盘放铁块，右盘放$same$_other，左盘下沉，指针偏左'
              : '桌上有$same铁块和$_other，中间是一架空的、平衡的托盘天平',
          height: 190,
          crop: 34,
          draw: (c) {
            drawTrayBalance(
              c,
              angle: _placed ? 0.14 : 0,
              left: _placed ? _iron : null,
              right: _placed ? _second : null,
            );
            c.drawLine(
              const Offset(6, 220),
              const Offset(322, 220),
              strokeOf(kCh06Line, 2),
            );
            if (!_placed) {
              _iron(c, const Offset(110, 219));
              _second(c, const Offset(218, 219));
            }
          },
        ),
        Ch06Chips(
          id: 'ch06-compare',
          labels: const ['放在桌上', '放上天平'],
          selected: _placed ? 1 : 0,
          onSelected: (i) => setState(() => _placed = i == 1),
        ),
        Ch06Readout(
          _placed
              ? widget.withWood
                    ? '左盘下沉，指针偏左：体积相同，铁块的质量比木块大。'
                    : '左盘下沉，指针偏左：这块铁的质量比这块棉花大。'
              : widget.withWood
              ? '铁块和木块的体积相同。先猜一猜，放上天平会偏向哪边？'
              : '棉花看起来更大。先猜一猜，放上天平会偏向哪边？',
          key: const Key('ch06-compare-readout'),
        ),
      ],
    );
  }
}

/// 6.1 小检查：1 kg = 1000 g 的换算尺。上排千克、下排克，刻线对齐；初始停在 1 kg，不直接给出题目答案。
String kilogramLine(int tenthsKg) =>
    '${(tenthsKg / 10).toStringAsFixed(1)} kg = ${tenthsKg * 100} g';

class Ch06MassUnitFigure extends StatefulWidget {
  const Ch06MassUnitFigure({super.key});

  @override
  State<Ch06MassUnitFigure> createState() => _UnitState();
}

class _UnitState extends State<Ch06MassUnitFigure> {
  int _t = 10;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Ch06Canvas(
        key: const Key('ch06-unit-canvas'),
        label: '千克和克的对照尺，上排是千克，下排是克，1 千克对着 1000 克',
        height: 84,
        draw: (c) {
          double x(int t) => 40 + 254.0 * t / 30;
          c.drawRect(
            const Rect.fromLTRB(40, 30, 294, 54),
            fillOf(const Color(0xFFFFF6E0)),
          );
          c.drawRect(Rect.fromLTRB(40, 30, x(_t), 54), fillOf(kCh06Brass));
          c.drawRect(const Rect.fromLTRB(40, 30, 294, 54), strokeOf(kCh06Line));
          for (var t = 0; t <= 30; t++) {
            final h = t % 10 == 0 ? 9.0 : (t % 5 == 0 ? 7.0 : 4.0);
            c.drawLine(
              Offset(x(t), 30),
              Offset(x(t), 30 + h),
              strokeOf(kCh06Ink, 1),
            );
            c.drawLine(
              Offset(x(t), 54),
              Offset(x(t), 54 - h),
              strokeOf(kCh06Ink, 1),
            );
            if (t % 10 == 0) {
              drawLabel(c, '${t ~/ 10}', Offset(x(t), 18), size: 14.5);
              drawLabel(c, '${t * 100}', Offset(x(t), 66), size: 14.5);
            }
          }
          drawLabel(c, 'kg', const Offset(14, 18), size: 14.5);
          drawLabel(c, 'g', const Offset(14, 66), size: 14.5);
          c.drawLine(
            Offset(x(_t), 26),
            Offset(x(_t), 58),
            strokeOf(kCh06Accent, 2.5),
          );
        },
      ),
      Slider(
        key: const Key('ch06-unit'),
        max: 30,
        divisions: 30,
        value: _t.toDouble(),
        semanticFormatterCallback: (v) => kilogramLine(v.round()),
        onChanged: (v) => setState(() => _t = v.round()),
      ),
      Ch06Readout(kilogramLine(_t), key: const Key('ch06-unit-readout')),
    ],
  );
}
