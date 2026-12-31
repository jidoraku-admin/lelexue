// 第 6 章密度配图。
// 课本依据：人教版八年级上册第六章第 2 节「密度」：同种物质质量与体积成正比，m-V 图像是过原点的直线；
//  ρ = m / V；密度表（常温常压）：铜 8.9、铁 7.9、铝 2.7、水 1.0、冰 0.9、酒精 0.8、煤油 0.8、干松木 0.5（×10³ kg/m³）；
//  1 g/cm³ = 1×10³ kg/m³。第 4 节「密度的应用」：m = ρV、V = m / ρ，用密度鉴别物质。
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../learn_sim_density_app.dart' show kDensityAppSamples;
import 'ch06_common.dart';

/// 密度表（g/cm³）。
const List<(String, double, Color)> kCh06Density = [
  ('铜', 8.9, Color(0xFFC98A4B)),
  ('铁', 7.9, kCh06Iron),
  ('铝', 2.7, Color(0xFFB0BEC5)),
  ('水', 1.0, Color(0xFF64B5F6)),
  ('冰', 0.9, Color(0xFFB3E5FC)),
  ('酒精', 0.8, Color(0xFFCE93D8)),
  ('煤油', 0.8, Color(0xFFFFE082)),
  ('干松木', 0.5, kCh06Wood),
];

double rhoOf(String name) => kCh06Density.firstWhere((d) => d.$1 == name).$2;

double massOf(double rho, double v) => rho * v;
double volumeOf(double rho, double m) => m / rho;

/// 体积（cm³）→ 正方体边长（cm）。
double cubeSide(double v) => math.pow(v, 1 / 3).toDouble();

// ---------- m-V 图像 ----------

const double _gx = 44, _gy = 204, _gw = 240, _gh = 180;
const double kGraphMaxV = 10, kGraphMaxM = 80;

/// 图像上的点：横轴体积 0～10 cm³，纵轴质量 0～80 g。
Offset graphPoint(double v, double m) =>
    Offset(_gx + _gw * v / kGraphMaxV, _gy - _gh * m / kGraphMaxM);

String graphLine(int v) =>
    '体积 $v cm³ 时：铁 ${massOf(rhoOf('铁'), v * 1.0).toStringAsFixed(1)} g，'
    '铝 ${massOf(rhoOf('铝'), v * 1.0).toStringAsFixed(1)} g，'
    '水 ${massOf(rhoOf('水'), v * 1.0).toStringAsFixed(1)} g。'
    '体积变了，质量 ÷ 体积不变：铁 7.9、铝 2.7、水 1.0 g/cm³。';

/// 6.2 第 3 屏：三种物质的 m-V 图像，拖体积看三点沿直线移动。
class Ch06MassVolumeGraph extends StatefulWidget {
  const Ch06MassVolumeGraph({super.key});

  @override
  State<Ch06MassVolumeGraph> createState() => _GraphState();
}

class _GraphState extends State<Ch06MassVolumeGraph> {
  int _v = 5;

  void _draw(Canvas c) {
    for (var v = 0; v <= 10; v++) {
      final p = graphPoint(v * 1.0, 0);
      c.drawLine(
        p,
        graphPoint(v * 1.0, kGraphMaxM),
        strokeOf(const Color(0xFFDCE2F0), 1),
      );
      if (v.isEven && v > 0) drawLabel(c, '$v', p + const Offset(0, 11));
    }
    for (var m = 0; m <= 80; m += 10) {
      final p = graphPoint(0, m * 1.0);
      c.drawLine(
        p,
        graphPoint(kGraphMaxV, m * 1.0),
        strokeOf(const Color(0xFFDCE2F0), 1),
      );
      if (m % 20 == 0) drawLabel(c, '$m', p + const Offset(-6, 0), align: 1);
    }
    final o = graphPoint(0, 0);
    drawArrow(c, o, o + const Offset(_gw + 14, 0), kCh06Ink);
    drawArrow(c, o, o + const Offset(0, -_gh - 14), kCh06Ink);
    drawLabel(c, 'm / g', const Offset(52, 9), align: -1);
    drawLabel(c, 'V / cm³', const Offset(326, 233), align: 1);
    drawDashed(
      c,
      graphPoint(_v * 1.0, 0),
      graphPoint(_v * 1.0, kGraphMaxM),
      strokeOf(kCh06Accent),
    );
    for (final (name, color) in const [
      ('铁', kCh06Iron),
      ('铝', Color(0xFF8E5BB5)),
      ('水', Color(0xFF1E88E5)),
    ]) {
      final rho = rhoOf(name);
      final end = graphPoint(kGraphMaxV, massOf(rho, kGraphMaxV));
      c.drawLine(o, end, strokeOf(color, 3));
      final p = graphPoint(_v * 1.0, massOf(rho, _v * 1.0));
      c.drawCircle(p, 5, fillOf(color));
      c.drawCircle(p, 5, strokeOf(Colors.white, 1.5));
      drawLabel(
        c,
        name,
        end + const Offset(10, 0),
        size: 14,
        bold: true,
        align: -1,
      );
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Ch06Canvas(
        key: const Key('ch06-graph-canvas'),
        label: '质量随体积变化的图像，铁、铝、水各是一条过原点的直线，铁最陡，水最平',
        height: 242,
        draw: _draw,
      ),
      Slider(
        key: const Key('ch06-graph-v'),
        min: 1,
        max: 10,
        divisions: 9,
        value: _v.toDouble(),
        semanticFormatterCallback: (v) => '体积 ${v.round()} 立方厘米',
        onChanged: (v) => setState(() => _v = v.round()),
      ),
      Ch06Readout(graphLine(_v), key: const Key('ch06-graph-readout')),
    ],
  );
}

// ---------- 每 1 cm³ 一格 ----------

/// 小检查配图：把体积画成一格格 1 cm³，只给已知量，不给答案。
/// 6.2：20 g 分在 10 格里；6.4：50 格油，每格 0.8 g。
class Ch06UnitCubesFigure extends StatelessWidget {
  const Ch06UnitCubesFigure({
    super.key,
    required this.count,
    required this.columns,
    required this.title,
    required this.readout,
    this.liquid = false,
  });
  final int count;
  final int columns;
  final String title;
  final String readout;
  final bool liquid;

  static const double _cell = 24;

  @override
  Widget build(BuildContext context) {
    final rows = (count / columns).ceil();
    final h = rows * _cell;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Ch06Canvas(
          key: const Key('ch06-cubes-canvas'),
          label: '$title，画成 $count 个 1 立方厘米的小格',
          height: h + 52,
          draw: (c) {
            final left = (kCh06DesignWidth - columns * _cell) / 2;
            drawLabel(
              c,
              title,
              const Offset(kCh06DesignWidth / 2, 9),
              size: 14,
              bold: true,
            );
            for (var i = 0; i < count; i++) {
              final r = Rect.fromLTWH(
                left + (i % columns) * _cell,
                26 + (i ~/ columns) * _cell,
                _cell,
                _cell,
              );
              c.drawRect(
                r,
                fillOf(liquid ? const Color(0xFFFFE082) : kCh06Metal),
              );
              c.drawRect(r, strokeOf(kCh06Line, 1));
            }
            if (liquid) {
              c.drawPath(
                Path()
                  ..moveTo(left - 3, 18)
                  ..lineTo(left - 3, 29 + h)
                  ..lineTo(left + columns * _cell + 3, 29 + h)
                  ..lineTo(left + columns * _cell + 3, 18),
                strokeOf(kCh06Glass, 3),
              );
            }
            drawLabel(
              c,
              '每小格 1 cm³',
              Offset(kCh06DesignWidth / 2, h + 42),
              size: 14.5,
            );
          },
        ),
        Ch06Readout(readout, key: const Key('ch06-cubes-readout')),
      ],
    );
  }
}

// ---------- 密度表条形图 ----------

/// 条长与密度成正比（铜 8.9 对应 200）。
double densityBar(double rho) => 200 * rho / 8.9;

class Ch06DensityTableFigure extends StatefulWidget {
  const Ch06DensityTableFigure({super.key});

  @override
  State<Ch06DensityTableFigure> createState() => _TableState();
}

class _TableState extends State<Ch06DensityTableFigure> {
  int _i = 3;

  @override
  Widget build(BuildContext context) {
    final (name, rho, _) = kCh06Density[_i];
    final r = rho.toStringAsFixed(1);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Ch06Canvas(
          key: const Key('ch06-table-canvas'),
          label: '常见物质密度的条形图，从大到小是铜、铁、铝、水、冰、酒精和煤油、干松木',
          height: 208,
          draw: (c) {
            drawLabel(c, '密度 / (g/cm³)', const Offset(58, 8), align: -1);
            for (var i = 0; i < kCh06Density.length; i++) {
              final (n, d, color) = kCh06Density[i];
              final y = 32.0 + i * 23;
              final hot = i == _i;
              drawLabel(c, n, Offset(50, y), align: 1, size: 14.5, bold: hot);
              final bar = Rect.fromLTWH(58, y - 8, densityBar(d), 16);
              c.drawRect(bar, fillOf(color));
              c.drawRect(
                bar,
                strokeOf(hot ? kCh06Accent : kCh06Line, hot ? 2.5 : 1),
              );
              drawLabel(
                c,
                d.toStringAsFixed(1),
                Offset(bar.right + 6, y),
                align: -1,
                size: 14.5,
                bold: hot,
              );
            }
          },
        ),
        Ch06Chips(
          id: 'ch06-table',
          labels: [for (final d in kCh06Density) d.$1],
          selected: _i,
          onSelected: (i) => setState(() => _i = i),
        ),
        Ch06Readout(
          '$name的密度是 $r g/cm³，也就是 $r×10³ kg/m³：每 1 cm³ 的$name质量是 $r g。',
          key: const Key('ch06-table-readout'),
        ),
      ],
    );
  }
}

// ---------- 同体积比质量、同质量比体积 ----------

const List<String> kBlockNames = ['铁', '铝', '冰', '干松木'];
const double _pxPerCm = 20;

String blocksLine({required bool sameMass, required int x}) {
  final parts = [
    for (final n in kBlockNames)
      sameMass
          ? '$n ${volumeOf(rhoOf(n), x * 1.0).toStringAsFixed(1)} cm³'
          : '$n ${massOf(rhoOf(n), x * 1.0).toStringAsFixed(1)} g',
  ];
  return sameMass
      ? '质量都是 $x g，由 V = m / ρ：${parts.join('，')}。密度小的体积大。'
      : '体积都是 $x cm³，由 m = ρV：${parts.join('，')}。密度小的质量小。';
}

/// 四种物质的方块，边长按体积的立方根算。
class Ch06BlocksFigure extends StatefulWidget {
  const Ch06BlocksFigure({super.key, this.sameMass = false});
  final bool sameMass;

  @override
  State<Ch06BlocksFigure> createState() => _BlocksState();
}

class _BlocksState extends State<Ch06BlocksFigure> {
  late bool _sameMass = widget.sameMass;
  int _x = 40;

  void _draw(Canvas c) {
    final sides = [
      for (final n in kBlockNames)
        cubeSide(_sameMass ? volumeOf(rhoOf(n), _x * 1.0) : _x * 1.0) *
            _pxPerCm,
    ];
    final total = sides.fold(0.0, (a, b) => a + b);
    // 每块至少占 60，标签不会挤在一起。
    final slots = [for (final s in sides) math.max(60.0, s + 8)];
    final gap = (kCh06DesignWidth - slots.fold(0.0, (a, b) => a + b)) / 5;
    assert(total < kCh06DesignWidth);
    var x = math.max(0.0, gap);
    for (var i = 0; i < 4; i++) {
      final cx = x + slots[i] / 2;
      final n = kBlockNames[i];
      final color = kCh06Density.firstWhere((d) => d.$1 == n).$3;
      drawBlock(
        c,
        Rect.fromLTWH(
          cx - sides[i] / 2 - 2,
          100 - sides[i],
          sides[i],
          sides[i],
        ),
        color,
      );
      drawLabel(c, n, Offset(cx, 113), size: 14.5, bold: true);
      drawLabel(
        c,
        _sameMass
            ? '${volumeOf(rhoOf(n), _x * 1.0).toStringAsFixed(1)} cm³'
            : '${massOf(rhoOf(n), _x * 1.0).toStringAsFixed(1)} g',
        Offset(cx, 130),
        size: 14.5,
      );
      x += slots[i] + math.max(0.0, gap);
    }
    c.drawLine(
      const Offset(4, 101),
      const Offset(324, 101),
      strokeOf(kCh06Line, 1.5),
    );
  }

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Ch06Canvas(
        key: const Key('ch06-blocks-canvas'),
        label: _sameMass
            ? '质量相同的铁、铝、冰、干松木方块，铁块最小，松木块最大'
            : '体积相同的铁、铝、冰、干松木方块，四块一样大，下面写着各自的质量',
        height: 142,
        draw: _draw,
      ),
      Ch06Chips(
        id: 'ch06-blocks',
        labels: const ['体积相同', '质量相同'],
        selected: _sameMass ? 1 : 0,
        onSelected: (i) => setState(() => _sameMass = i == 1),
      ),
      Slider(
        key: const Key('ch06-blocks-x'),
        min: 10,
        max: 40,
        divisions: 6,
        value: _x.toDouble(),
        semanticFormatterCallback: (v) =>
            _sameMass ? '质量 ${v.round()} 克' : '体积 ${v.round()} 立方厘米',
        onChanged: (v) => setState(() => _x = v.round()),
      ),
      Ch06Readout(
        blocksLine(sameMass: _sameMass, x: _x),
        key: const Key('ch06-blocks-readout'),
      ),
    ],
  );
}

// ---------- 样品称一称 ----------

/// 6.4 第 2 屏：四块一样大的样品（10 cm³），点一块放上电子天平。数据与下方演示同源。
class Ch06SamplesFigure extends StatefulWidget {
  const Ch06SamplesFigure({super.key});

  @override
  State<Ch06SamplesFigure> createState() => _SamplesState();
}

class _SamplesState extends State<Ch06SamplesFigure> {
  int _i = 0;

  void _draw(Canvas c) {
    const colors = [
      kCh06Iron,
      Color(0xFFB0BEC5),
      Color(0xFFC98A4B),
      Color(0xFFB3E5FC),
    ];
    // 四块样品的体积相同，按 10 cm³ 的立方根画边长。
    final s = cubeSide(kDensityAppSamples.first.$3) * _pxPerCm;
    for (var i = 0; i < 4; i++) {
      final x = 24.0 + i * 48;
      final slot = Rect.fromLTWH(
        x - 8,
        144 - s,
        s,
        s,
      ).shift(Offset(i * 8.0 - 10, 0));
      if (i == _i) {
        c.drawRect(slot, strokeOf(kCh06Glass, 1));
      } else {
        drawBlock(c, slot, colors[i]);
      }
      drawLabel(
        c,
        '${i + 1}',
        Offset(slot.center.dx, 156),
        size: 14,
        bold: i == _i,
      );
    }
    c.drawLine(
      const Offset(2, 145),
      const Offset(326, 145),
      strokeOf(kCh06Line, 1.5),
    );
    // 电子天平。
    drawBlock(c, Rect.fromLTWH(272 - s / 2, 92 - s, s, s), colors[_i]);
    c.drawRect(const Rect.fromLTRB(236, 93, 310, 98), fillOf(kCh06Metal));
    c.drawRRect(
      RRect.fromLTRBR(230, 98, 316, 144, const Radius.circular(6)),
      fillOf(const Color(0xFF607D8B)),
    );
    c.drawRect(
      const Rect.fromLTRB(240, 108, 306, 134),
      fillOf(const Color(0xFFE6F6EC)),
    );
    drawLabel(
      c,
      '${kDensityAppSamples[_i].$2.toStringAsFixed(0)} g',
      const Offset(273, 121),
      size: 16,
      bold: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final (_, m, v) = kDensityAppSamples[_i];
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Ch06Canvas(
          key: const Key('ch06-samples-canvas'),
          label: '四块大小相同的样品，其中一块放在电子天平上，显示它的质量',
          height: 166,
          draw: _draw,
        ),
        Ch06Chips(
          id: 'ch06-sample',
          labels: const ['称 1 号', '称 2 号', '称 3 号', '称 4 号'],
          selected: _i,
          onSelected: (i) => setState(() => _i = i),
        ),
        Ch06Readout(
          '${_i + 1} 号样品：质量 ${m.toStringAsFixed(0)} g，体积 ${v.toStringAsFixed(0)} cm³。'
          '四块一样大，质量却不同。',
          key: const Key('ch06-sample-readout'),
        ),
      ],
    );
  }
}

// ---------- 摆件与油桶 ----------

/// 6.4 第 1 屏：摆件测密度辨真假；油桶由体积和密度算质量。
class Ch06ApplicationSceneFigure extends StatefulWidget {
  const Ch06ApplicationSceneFigure({super.key});

  @override
  State<Ch06ApplicationSceneFigure> createState() => _AppSceneState();
}

class _AppSceneState extends State<Ch06ApplicationSceneFigure> {
  bool _oil = false;

  void _box(Canvas c, double y, String s) {
    final r = RRect.fromLTRBR(150, y, 322, y + 34, const Radius.circular(6));
    c.drawRRect(r, fillOf(const Color(0xFFFFF6E0)));
    c.drawRRect(r, strokeOf(kCh06Line, 1));
    drawLabel(c, s, Offset(236, y + 17), size: 14.5);
  }

  void _draw(Canvas c) {
    final line = strokeOf(kCh06Ink, 1.5);
    if (_oil) {
      final body = const Rect.fromLTRB(28, 24, 112, 140);
      c.drawRect(body, fillOf(const Color(0xFF6D9DC5)));
      c.drawRect(body, line);
      c.drawOval(
        const Rect.fromLTRB(28, 128, 112, 152),
        fillOf(const Color(0xFF6D9DC5)),
      );
      c.drawArc(
        const Rect.fromLTRB(28, 128, 112, 152),
        0,
        math.pi,
        false,
        line,
      );
      c.drawOval(
        const Rect.fromLTRB(28, 12, 112, 36),
        fillOf(const Color(0xFF9CC3E3)),
      );
      c.drawOval(const Rect.fromLTRB(28, 12, 112, 36), line);
      c.drawArc(const Rect.fromLTRB(28, 48, 112, 72), 0, math.pi, false, line);
      c.drawArc(const Rect.fromLTRB(28, 88, 112, 112), 0, math.pi, false, line);
      drawLabel(
        c,
        '油',
        const Offset(70, 88),
        size: 20,
        bold: true,
        color: Colors.white,
      );
    } else {
      // 金属小奖杯摆件。
      final gold = fillOf(kCh06Brass);
      final cup = Path()
        ..moveTo(42, 28)
        ..lineTo(98, 28)
        ..quadraticBezierTo(96, 84, 70, 88)
        ..quadraticBezierTo(44, 84, 42, 28)
        ..close();
      for (final r in const [
        Rect.fromLTRB(26, 34, 56, 66),
        Rect.fromLTRB(84, 34, 114, 66),
      ]) {
        c.drawOval(r, strokeOf(kCh06Ink, 7));
        c.drawOval(r, strokeOf(kCh06Brass, 4.5));
      }
      c.drawPath(cup, gold);
      c.drawPath(cup, line);
      for (final r in const [
        Rect.fromLTRB(65, 88, 75, 116),
        Rect.fromLTRB(50, 116, 90, 126),
        Rect.fromLTRB(40, 126, 100, 146),
      ]) {
        c.drawRect(r, gold);
        c.drawRect(r, line);
      }
    }
    final steps = _oil
        ? const ['量出油的体积 V', '查密度表得 ρ', '算出质量 m = ρV']
        : const ['测出质量 m 和体积 V', '算出密度 ρ = m / V', '和金的密度比一比'];
    for (var i = 0; i < 3; i++) {
      _box(c, 8.0 + i * 52, steps[i]);
      if (i < 2) {
        drawArrow(
          c,
          Offset(236, 44.0 + i * 52),
          Offset(236, 58.0 + i * 52),
          kCh06Accent,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Ch06Canvas(
        key: const Key('ch06-app-canvas'),
        label: _oil ? '一大桶油，量出体积，查出密度，就能算出质量' : '一个金属摆件，测出质量和体积，算出密度，再和金的密度比较',
        height: 156,
        draw: _draw,
      ),
      Ch06Chips(
        id: 'ch06-app',
        labels: const ['金属摆件', '一桶油'],
        selected: _oil ? 1 : 0,
        onSelected: (i) => setState(() => _oil = i == 1),
      ),
      Ch06Readout(
        _oil ? '不用称：知道体积和密度，就能算出油的质量。' : '不用敲碎：密度和金不一样，就不是纯金的。',
        key: const Key('ch06-app-readout'),
      ),
    ],
  );
}

// ---------- 材料与社会发展 ----------

const List<(String, String)> kMaterials = [
  ('石器', '石器：最早的工具材料。'),
  ('青铜', '青铜：铜的合金，用来铸造器具。'),
  ('铁器', '铁器：做农具和工具，更结实耐用。'),
  ('合金塑料', '合金和塑料：按密度、强度等性能选材。'),
  ('新材料', '碳纤维和半导体：推动交通、能源和信息进步。'),
];

/// 6.4 第 5 屏：材料发展时间轴（只排先后，不标年代）。
class Ch06MaterialsFigure extends StatefulWidget {
  const Ch06MaterialsFigure({super.key});

  @override
  State<Ch06MaterialsFigure> createState() => _MaterialsState();
}

class _MaterialsState extends State<Ch06MaterialsFigure> {
  int _i = 0;

  void _icon(Canvas c, int i, Offset o) {
    final line = strokeOf(kCh06Ink, 1.5);
    void shape(Path p, Color color) {
      c.drawPath(p, fillOf(color));
      c.drawPath(p, line);
    }

    Path poly(List<Offset> pts) =>
        Path()..addPolygon([for (final p in pts) o + p], true);
    switch (i) {
      case 0: // 打制石器
        shape(
          poly(const [
            Offset(-4, -22),
            Offset(12, -8),
            Offset(15, 12),
            Offset(2, 22),
            Offset(-13, 14),
            Offset(-14, -4),
          ]),
          kCh06Stone,
        );
        c.drawLine(o + const Offset(-4, -22), o + const Offset(1, 4), line);
        c.drawLine(o + const Offset(1, 4), o + const Offset(15, 12), line);
        c.drawLine(o + const Offset(1, 4), o + const Offset(-13, 14), line);
      case 1: // 青铜鼎
        const bronze = Color(0xFF7FA58B);
        for (final x in const [-13.0, 9.0]) {
          c.drawRect(Rect.fromLTWH(o.dx + x, o.dy - 20, 5, 9), line);
          shape(
            Path()..addRect(Rect.fromLTWH(o.dx + x, o.dy + 6, 4, 16)),
            bronze,
          );
        }
        shape(
          poly(const [
            Offset(-19, -11),
            Offset(19, -11),
            Offset(15, 8),
            Offset(-15, 8),
          ]),
          bronze,
        );
      case 2: // 铁锄
        c.drawLine(
          o + const Offset(-14, 22),
          o + const Offset(8, -18),
          strokeOf(kCh06Ink, 6),
        );
        c.drawLine(
          o + const Offset(-14, 22),
          o + const Offset(8, -18),
          strokeOf(kCh06Wood, 3.5),
        );
        shape(
          poly(const [
            Offset(2, -21),
            Offset(12, -21),
            Offset(20, 2),
            Offset(9, 5),
          ]),
          kCh06Iron,
        );
      case 3: // 铝合金飞机（俯视）
        shape(
          poly(const [
            Offset(0, -23),
            Offset(4, -16),
            Offset(4, -6),
            Offset(22, 6),
            Offset(22, 10),
            Offset(4, 5),
            Offset(3, 15),
            Offset(9, 20),
            Offset(9, 23),
            Offset(0, 21),
            Offset(-9, 23),
            Offset(-9, 20),
            Offset(-3, 15),
            Offset(-4, 5),
            Offset(-22, 10),
            Offset(-22, 6),
            Offset(-4, -6),
            Offset(-4, -16),
          ]),
          const Color(0xFFCFD8DC),
        );
      default: // 芯片
        for (var k = -1; k <= 1; k++) {
          c.drawLine(
            o + Offset(k * 9.0, -22),
            o + Offset(k * 9.0, 22),
            strokeOf(kCh06Brass, 3),
          );
          c.drawLine(
            o + Offset(-22, k * 9.0),
            o + Offset(22, k * 9.0),
            strokeOf(kCh06Brass, 3),
          );
        }
        shape(
          Path()..addRect(Rect.fromCenter(center: o, width: 32, height: 32)),
          const Color(0xFF455A64),
        );
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Ch06Canvas(
        key: const Key('ch06-materials-canvas'),
        label: '材料发展的先后顺序：石器、青铜、铁器、合金和塑料、碳纤维和半导体等新材料',
        height: 104,
        draw: (c) {
          drawArrow(c, const Offset(8, 74), const Offset(322, 74), kCh06Line);
          for (var i = 0; i < 5; i++) {
            final x = 34.0 + i * 65;
            _icon(c, i, Offset(x, 36));
            c.drawCircle(
              Offset(x, 74),
              i == _i ? 7 : 4.5,
              fillOf(i == _i ? kCh06Accent : kCh06Line),
            );
            drawLabel(
              c,
              kMaterials[i].$1,
              Offset(x, 93),
              size: 14.5,
              bold: i == _i,
            );
          }
        },
      ),
      Ch06Chips(
        id: 'ch06-material',
        labels: [for (final m in kMaterials) m.$1],
        selected: _i,
        onSelected: (i) => setState(() => _i = i),
      ),
      Ch06Readout(kMaterials[_i].$2, key: const Key('ch06-material-readout')),
    ],
  );
}
