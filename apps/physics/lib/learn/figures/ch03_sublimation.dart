// 3.4 升华和凝华（六种物态变化图也用于 3.5）。
// 课本依据（人教版八上第三章第 4 节，p.77–79）：p.77 实验「碘的升华与凝华」，密闭玻璃容器里的碘
//  受热直接变成紫色碘蒸气，遇冷又直接变成固态；樟脑片变小是升华，霜、冰花是凝华；
//  p.78 升华吸热、凝华放热；「想想议议」水的三态联系图。熔化、凝固见 p.64、p.68，汽化、液化见 p.70、p.74。
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'ch03_draw.dart';

const Color _iodine = Color(0xFF4A2B6B);
const Color _vapor = Color(0xFF9C4DCC);

void _windowWithFrost(Canvas c, Rect r) {
  c.drawRect(r.inflate(7), fill(const Color(0xFFB98B5E)));
  c.drawRect(r, fill(const Color(0xFFCBE3F5)));
  c.save();
  c.clipRect(r);
  final p = line(Colors.white, 2);
  // 冰花：从窗角、窗边长出的六角枝晶。
  void crystal(Offset o, double s, double turn) {
    for (var k = 0; k < 6; k++) {
      final a = turn + k * math.pi / 3;
      final u = Offset(math.cos(a), math.sin(a));
      c.drawLine(o, o + u * s, p);
      for (final f in const [.45, .7]) {
        for (final side in const [-1, 1]) {
          final b = a + side * math.pi / 3;
          c.drawLine(
            o + u * (s * f),
            o + u * (s * f) + Offset(math.cos(b), math.sin(b)) * (s * .28),
            p,
          );
        }
      }
    }
  }

  final w = r.width, h = r.height;
  for (final (x, y, s, t) in const [
    (.08, .92, 34.0, .1),
    (.34, .86, 24.0, .4),
    (.62, .94, 30.0, .2),
    (.92, .82, 32.0, .5),
    (.06, .56, 24.0, .3),
    (.95, .42, 22.0, .1),
    (.1, .16, 20.0, .5),
    (.88, .1, 22.0, .3),
    (.4, .5, 15.0, .2),
    (.68, .58, 17.0, .4),
  ]) {
    crystal(Offset(r.left + w * x, r.top + h * y), s, t);
  }
  c.restore();
  c.drawLine(
    Offset(r.center.dx, r.top),
    Offset(r.center.dx, r.bottom),
    line(const Color(0xFFB98B5E), 6),
  );
}

/// 樟脑丸放置越久越小（只示意，不标数值）。s 为 0～4。
double camphorRadius(int s) => 25.0 - 4.5 * s;
String camphorLine(int s) => s == 0 ? '刚放进衣柜，樟脑丸最大。' : '放得久一些，樟脑丸变小了，旁边没有出现液体。';

/// 3.4#0：窗玻璃上的冰花、变小的樟脑丸。
class Ch03FrostCamphorFigure extends StatefulWidget {
  const Ch03FrostCamphorFigure({super.key});

  @override
  State<Ch03FrostCamphorFigure> createState() => _Ch03FrostCamphorFigureState();
}

class _Ch03FrostCamphorFigureState extends State<Ch03FrostCamphorFigure> {
  double _s = 2;

  @override
  Widget build(BuildContext context) {
    final s = _s.round();
    return FigureFrame(
      height: 226,
      canvasKey: const Key('ch03-camphor-canvas'),
      token: s,
      semantics: '左边窗玻璃内侧结着冰花，右边衣柜里的樟脑丸放久了变小，旁边没有水',
      draw: (c) {
        _windowWithFrost(c, const Rect.fromLTRB(18, 22, 148, 184));
        label(c, '窗玻璃内侧的冰花', 83, 208, bold: true);
        // 衣柜
        const box = Rect.fromLTRB(176, 15, 316, 191);
        c.drawRect(box, fill(const Color(0xFFE9D3B4)));
        c.drawRect(box, line(const Color(0xFF9A7448), 4));
        c.drawLine(
          const Offset(178, 34),
          const Offset(314, 34),
          line(const Color(0xFF9A7448), 3),
        );
        for (final (x, col) in const [
          (206.0, Color(0xFF7FA6D9)),
          (246.0, Color(0xFFEFC36A)),
          (286.0, Color(0xFF8CBF9A)),
        ]) {
          c.drawLine(Offset(x, 34), Offset(x, 44), line(cSoft, 2));
          final p = Path()
            ..moveTo(x, 44)
            ..lineTo(x + 18, 56)
            ..lineTo(x + 14, 104)
            ..lineTo(x - 14, 104)
            ..lineTo(x - 18, 56)
            ..close();
          c.drawPath(p, fill(col));
          c.drawPath(p, line(cSoft, 1.2));
        }
        const floor = 184.0;
        final r = camphorRadius(s);
        // 原来的大小（虚线圈）与现在的大小，底部同在柜底。
        for (final (x, rr, now) in [
          (212.0, camphorRadius(0), false),
          (276.0, r, true),
        ]) {
          c.drawCircle(
            Offset(x, floor - rr),
            rr,
            fill(now ? Colors.white : Colors.white.withValues(alpha: .55)),
          );
          c.drawCircle(Offset(x, floor - rr), rr, line(cSoft, now ? 2 : 1.2));
        }
        label(c, '原来', 212, floor - camphorRadius(0));
        label(c, '现在', 276, floor - r * 2 - 11, bold: true);
        label(c, '衣柜里的樟脑丸', 246, 208, bold: true);
      },
      controls: [
        Slider(
          key: const Key('ch03-camphor-slider'),
          min: 0,
          max: 4,
          divisions: 4,
          value: _s,
          label: s == 0 ? '刚放进去' : '放得更久',
          semanticFormatterCallback: (v) => '放置时间第 ${v.round() + 1} 档',
          onChanged: (v) => setState(() => _s = v),
        ),
      ],
      readout: camphorLine(s),
      readoutKey: const Key('ch03-camphor-readout'),
      note: '往右拖：樟脑丸放得更久。',
    );
  }
}

/// 3.4#3 检查屏：室内水蒸气碰到冷玻璃，结成冰花（不写变化名称）。
class Ch03FrostWindowFigure extends StatelessWidget {
  const Ch03FrostWindowFigure({super.key});

  @override
  Widget build(BuildContext context) {
    return FigureFrame(
      height: 206,
      canvasKey: const Key('ch03-frost-canvas'),
      token: 0,
      semantics: '冬天的窗，玻璃内侧结着冰花；室内暖和，空气里有看不见的水蒸气碰到冷玻璃',
      draw: (c) {
        _windowWithFrost(c, const Rect.fromLTRB(20, 20, 164, 184));
        label(c, '室内暖和的空气里\n有看不见的水蒸气', 252, 52);
        for (final y in const [88.0, 112.0, 136.0]) {
          arrow(c, Offset(304, y), Offset(184, y), cHeat, 2);
        }
        label(c, '碰到冷玻璃，结成冰花', 250, 160);
      },
    );
  }
}

/// 碘锤：steps 0～5。加热时固态碘减少、蒸气增多；冷却时相反。
double iodineVapor(bool heating, int step) =>
    ((heating ? step : 5 - step) / 5).clamp(0.0, 1.0);

String iodineLine(bool heating, int step) {
  if (heating) {
    if (step == 0) return '刚放进热水：玻璃容器里是固态碘。';
    return step == 5 ? '固态碘都变成了紫色碘蒸气，中间没有看到液态碘。' : '固态碘变少，紫色碘蒸气变多，没有看到液态碘。';
  }
  if (step == 0) return '刚放进凉水：玻璃容器里是紫色碘蒸气。';
  return step == 5 ? '紫色消失，容器壁上结了一层固态碘，中间没有看到液态碘。' : '紫色变淡，容器壁上出现固态碘，没有看到液态碘。';
}

class Ch03IodineFigure extends StatefulWidget {
  const Ch03IodineFigure({super.key});

  @override
  State<Ch03IodineFigure> createState() => _Ch03IodineFigureState();
}

class _Ch03IodineFigureState extends State<Ch03IodineFigure> {
  int _mode = 0;
  double _step = 0;

  @override
  Widget build(BuildContext context) {
    final heating = _mode == 0;
    final step = _step.round();
    final v = iodineVapor(heating, step);
    return FigureFrame(
      height: 256,
      canvasKey: const Key('ch03-iodine-canvas'),
      token: (_mode, step),
      semantics: heating
          ? '密闭玻璃容器放在热水里，深紫色固态碘颗粒变少，紫色碘蒸气变多'
          : '密闭玻璃容器放在凉水里，紫色碘蒸气变淡，容器壁上结出固态碘',
      draw: (c) {
        const o = Offset(120, 148);
        const r = 50.0;
        beaker(
          c,
          const Rect.fromLTRB(26, 92, 214, 234),
          108,
          water: heating ? cHotWater : cWater,
          edge: heating ? cHeat : cWaterEdge,
        );
        // 碘锤：圆球接一段封口的玻璃柄。
        final flask = Path.combine(
          PathOperation.union,
          Path()..addOval(Rect.fromCircle(center: o, radius: r)),
          Path()..addRRect(
            RRect.fromLTRBR(
              o.dx - 11,
              22,
              o.dx + 11,
              112,
              const Radius.circular(11),
            ),
          ),
        );
        c.drawPath(flask, fill(Colors.white));
        c.drawPath(flask, fill(_vapor.withValues(alpha: .75 * v)));
        final solid = fill(_iodine);
        final n = ((1 - v) * 20).round();
        final rnd = math.Random(3);
        for (var i = 0; i < 20; i++) {
          final jx = rnd.nextDouble(), jy = rnd.nextDouble();
          if (i >= n) continue;
          if (heating) {
            // 固态碘堆在球底。
            final x = o.dx - 26 + 52 * ((i * 13 % 20) / 19);
            final yb = o.dy + math.sqrt(r * r - math.pow(x - o.dx, 2)) - 5;
            _grain(c, Offset(x, yb - jy * 9), 4 + jx * 2, i * .9, solid);
          } else {
            // 凝华：晶体贴在容器内壁上。
            final a = .15 + (i * 13 % 20) / 20 * (math.pi - .3);
            _grain(
              c,
              o + Offset(math.cos(a), math.sin(a)) * (r - 6),
              3.4 + jx * 1.6,
              i * .9,
              solid,
            );
          }
        }
        c.drawPath(flask, line(cGlass, 2.2));
        label(c, heating ? '热水' : '凉水', 44, 218, ax: 0, size: 14, bold: true);
        void lead(Offset to, double y, String s) {
          c.drawLine(to, Offset(224, y), line(cCool, 1));
          label(c, s, 228, y, ax: 0, maxWidth: 96);
        }

        lead(const Offset(131, 44), 44, '密闭的\n玻璃容器');
        if (v > 0) lead(Offset(o.dx + 24, 138), 128, '紫色碘蒸气');
        if (v < 1) {
          lead(
            heating ? Offset(o.dx + 18, 188) : Offset(o.dx + 40, 170),
            186,
            '固态碘',
          );
        }
      },
      controls: [
        figChips(
          keyPrefix: 'ch03-iodine',
          labels: const ['放进热水', '放进凉水'],
          selected: _mode,
          onSelected: (i) => setState(() {
            _mode = i;
            _step = 0;
          }),
        ),
        Slider(
          key: const Key('ch03-iodine-slider'),
          min: 0,
          max: 5,
          divisions: 5,
          value: _step,
          semanticFormatterCallback: (v) => '过了一会儿，第 ${v.round()} 步',
          onChanged: (x) => setState(() => _step = x),
        ),
      ],
      readout: iodineLine(heating, step),
      readoutKey: const Key('ch03-iodine-readout'),
      note: '往右拖：时间更久。',
    );
  }
}

void _grain(Canvas c, Offset o, double s, double a, Paint p) {
  c.save();
  c.translate(o.dx, o.dy);
  c.rotate(a);
  c.drawRect(
    Rect.fromCenter(center: Offset.zero, width: s * 1.6, height: s),
    p,
  );
  c.restore();
}

/// 六种物态变化：(名称, 变化前, 变化后, 是否吸热, 常见例子, 厨房里的例子)
const List<(String, String, String, bool, String, String)> kSixChanges = [
  ('熔化', '固态', '液态', true, '冰化成水', '冰块化成水'),
  ('凝固', '液态', '固态', false, '水结成冰', '水放进冷冻室结成冰'),
  ('汽化', '液态', '气态', true, '湿衣服变干', '锅里的水烧开'),
  ('液化', '气态', '液态', false, '草叶上的露珠', '锅盖内壁结水珠'),
  ('升华', '固态', '气态', true, '樟脑丸变小', '冷冻室里的冰放久了会变小'),
  ('凝华', '气态', '固态', false, '窗玻璃上的冰花', '冷冻室内壁结霜'),
];

String sixChangeLine(int i, {bool kitchen = false}) {
  final (name, from, to, heat, a, b) = kSixChanges[i];
  return '$name：$from变成$to，${heat ? '吸热' : '放热'}。例如${kitchen ? b : a}。';
}

/// 3.4#2、#4 与 3.5#2、#4：固、液、气三态之间的六个箭头。
class Ch03SixChangesFigure extends StatefulWidget {
  const Ch03SixChangesFigure({
    super.key,
    this.initial = 4,
    this.kitchen = false,
  });
  final int initial;
  final bool kitchen;

  @override
  State<Ch03SixChangesFigure> createState() => _Ch03SixChangesFigureState();
}

class _Ch03SixChangesFigureState extends State<Ch03SixChangesFigure> {
  late int _i = widget.initial;

  static const Map<String, Offset> _pos = {
    '气态': Offset(164, 34),
    '固态': Offset(48, 204),
    '液态': Offset(280, 204),
  };

  @override
  Widget build(BuildContext context) {
    return FigureFrame(
      height: 252,
      canvasKey: const Key('ch03-six-canvas'),
      token: _i,
      semantics:
          '物态变化图：固态到液态是熔化，液态到气态是汽化，固态到气态是升华，这三种吸热；'
          '反过来的凝固、液化、凝华放热',
      draw: (c) {
        const center = Offset(164, 148);
        for (var i = 0; i < kSixChanges.length; i++) {
          final (name, from, to, heat, _, _) = kSixChanges[i];
          final a = _pos[from]!, b = _pos[to]!;
          final u = (b - a) / (b - a).distance;
          var n = Offset(-u.dy, u.dx);
          final mid = (a + b) / 2;
          // 吸热的箭头画在三角形外侧，放热的画在内侧，两条平行不相交。
          final outward =
              (mid - center).dx * n.dx + (mid - center).dy * n.dy > 0;
          if (outward != heat) n = -n;
          final horizontal = u.dy.abs() < .1;
          final off = n * 9;
          final color = heat ? cHeat : cCool;
          final on = i == _i;
          final p = a + u * 40 + off, q = b - u * 40 + off;
          if (on) {
            c.drawLine(p, q, line(color.withValues(alpha: .18), 14));
          }
          arrow(c, p, q, color, on ? 4 : 2);
          final at = mid + n * (horizontal ? 24 : (heat ? 38 : 40));
          label(
            c,
            horizontal
                ? '$name ${heat ? '吸热' : '放热'}'
                : '$name\n${heat ? '吸热' : '放热'}',
            at.dx,
            at.dy,
            size: 14,
            bold: on,
            color: color,
          );
        }
        for (final e in _pos.entries) {
          final sel =
              kSixChanges[_i].$2 == e.key || kSixChanges[_i].$3 == e.key;
          final r = RRect.fromRectAndRadius(
            Rect.fromCenter(center: e.value, width: 62, height: 36),
            const Radius.circular(12),
          );
          c.drawRRect(
            r,
            fill(sel ? const Color(0xFFFFF0C9) : const Color(0xFFEFF3FB)),
          );
          c.drawRRect(r, line(cSoft, sel ? 2.4 : 1.4));
          label(c, e.key, e.value.dx, e.value.dy, size: 16, bold: true);
        }
        label(c, '橙色：吸热', 10, 16, ax: 0, color: cHeat);
        label(c, '蓝色：放热', 10, 34, ax: 0, color: cCool);
      },
      controls: [
        figChips(
          keyPrefix: 'ch03-six',
          compact: true,
          labels: [for (final e in kSixChanges) e.$1],
          selected: _i,
          onSelected: (i) => setState(() => _i = i),
        ),
      ],
      readout: sixChangeLine(_i, kitchen: widget.kitchen),
      readoutKey: const Key('ch03-six-readout'),
    );
  }
}
