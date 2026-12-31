// 3.5 跨学科实践：探索厨房中的物态变化问题。
// 课本依据（人教版八上第三章第 5 节，p.81–83）：观察厨房里的现象并归入对应的物态变化；
//  水蒸气液化放热，揭锅盖要避开蒸汽（p.83）。「白气」是水蒸气遇冷液化成的小水珠（p.74）。
import 'package:material_ui/material_ui.dart';

import 'ch03_draw.dart';

/// (地方, 现象与变化)，与图上的 ①②③ 对应。
const List<(String, String)> kKitchenSpots = [
  ('① 冷冻室的冰', '水放进冷冻室，由液态变成固态的冰：凝固，放热。'),
  ('② 锅上的白气', '白气是小水珠：水蒸气遇冷，由气态变成液态：液化，放热。'),
  ('③ 锅盖的水珠', '水蒸气碰到较冷的锅盖，由气态变成液态：液化，放热。'),
];

void _puff(Canvas c, Offset o, double r) {
  final p = fill(Colors.white);
  final e = line(const Color(0xFF9DB4D0), 1.3);
  var path = Path();
  for (final (dx, dy, k) in const [
    (-1.0, .2, .7),
    (0.0, -.2, 1.0),
    (1.0, .2, .75),
    (.1, .5, .8),
  ]) {
    path = Path.combine(
      PathOperation.union,
      path,
      Path()..addOval(
        Rect.fromCircle(center: o + Offset(dx * r, dy * r), radius: r * k),
      ),
    );
  }
  c.drawPath(path, p);
  c.drawPath(path, e);
}

void _drop(Canvas c, double x, double y, double r) {
  final p = Path()
    ..moveTo(x, y - r)
    ..quadraticBezierTo(x + r * 1.3, y + r * .4, x, y + r)
    ..quadraticBezierTo(x - r * 1.3, y + r * .4, x, y - r);
  c.drawPath(p, fill(const Color(0xFF8CC8F0)));
  c.drawPath(p, line(cWaterEdge, 1.1));
}

void _tag(Canvas c, Offset o, String s, bool on) {
  c.drawCircle(o, 11, fill(on ? cHeat : cSoft));
  label(c, s, o.dx, o.dy, size: 14.5, bold: true, color: Colors.white);
}

/// 斜着揭开的锅盖，内壁挂水珠。左端 a、右端 b。
void _lid(Canvas c, Offset a, Offset b) {
  c.save();
  c.translate(a.dx, a.dy);
  c.rotate((b - a).direction);
  final w = (b - a).distance;
  final dome = Path()
    ..moveTo(0, 0)
    ..quadraticBezierTo(w / 2, -w * .3, w, 0)
    ..close();
  c.drawPath(dome, fill(const Color(0xFFD8E2F2)));
  c.drawPath(dome, line(cSoft, 2.2));
  c.drawRRect(
    RRect.fromLTRBR(
      w / 2 - 9,
      -w * .15 - 12,
      w / 2 + 9,
      -w * .15 - 1,
      const Radius.circular(4),
    ),
    fill(cInk),
  );
  c.restore();
  final n = (w / 15).floor();
  for (var i = 1; i < n; i++) {
    final o = Offset.lerp(a, b, i / n)!;
    _drop(c, o.dx, o.dy + 7, i.isEven ? 5 : 4);
  }
}

void _pot(Canvas c, Rect r) {
  c.drawRRect(
    RRect.fromRectAndCorners(
      r,
      bottomLeft: const Radius.circular(14),
      bottomRight: const Radius.circular(14),
    ),
    fill(const Color(0xFF8FA0BC)),
  );
  c.drawRRect(
    RRect.fromLTRBR(
      r.left - 5,
      r.top - 4,
      r.right + 5,
      r.top + 5,
      const Radius.circular(4),
    ),
    fill(const Color(0xFF6C7C99)),
  );
  for (final x in [r.left - 16, r.right]) {
    c.drawRRect(
      RRect.fromLTRBR(
        x,
        r.top + 14,
        x + 16,
        r.top + 24,
        const Radius.circular(4),
      ),
      fill(cInk),
    );
  }
}

/// 3.5#0（点一点看说明）与 #1（ask：只看图先猜，不写答案）。
class Ch03KitchenFigure extends StatefulWidget {
  const Ch03KitchenFigure({super.key, this.ask = false});
  final bool ask;

  @override
  State<Ch03KitchenFigure> createState() => _Ch03KitchenFigureState();
}

class _Ch03KitchenFigureState extends State<Ch03KitchenFigure> {
  int _i = 0;

  @override
  Widget build(BuildContext context) {
    final ask = widget.ask;
    return FigureFrame(
      height: 250,
      canvasKey: const Key('ch03-kitchen-canvas'),
      token: (_i, ask),
      semantics: '厨房：冷冻室里有冰块，灶上的锅冒着白气，揭开的锅盖内壁挂着水珠',
      draw: (c) {
        c.save();
        c.clipRRect(RRect.fromLTRBR(1, 1, 327, 249, const Radius.circular(15)));
        c.drawRect(
          const Rect.fromLTRB(0, 0, 328, 206),
          fill(const Color(0xFFDCE9F8)),
        );
        c.drawRect(
          const Rect.fromLTRB(0, 206, 328, 250),
          fill(const Color(0xFFE8D9C3)),
        );
        c.restore();
        // 冰箱：上面冷冻室打开着看得见冰块。
        final body = RRect.fromLTRBR(
          16,
          20,
          116,
          226,
          const Radius.circular(10),
        );
        c.drawRRect(body, fill(Colors.white));
        c.drawRRect(body, line(cSoft, 2));
        const inner = Rect.fromLTRB(26, 32, 106, 98);
        c.drawRect(inner, fill(const Color(0xFFC6E2F6)));
        c.drawRect(inner, line(cSoft, 1.4));
        label(c, '冷冻室', 66, 44);
        for (var k = 0; k < 3; k++) {
          final r = RRect.fromRectAndRadius(
            Rect.fromLTWH(33.0 + k * 23, 68, 19, 19),
            const Radius.circular(3),
          );
          c.drawRRect(r, fill(cIce));
          c.drawRRect(r, line(cWaterEdge, 1.4));
        }
        c.drawLine(
          const Offset(28, 90),
          const Offset(104, 90),
          line(cSoft, 2.5),
        );
        c.drawLine(
          const Offset(18, 108),
          const Offset(114, 108),
          line(cSoft, 2),
        );
        c.drawLine(
          const Offset(104, 126),
          const Offset(104, 160),
          line(cSoft, 4),
        );
        label(c, '冷藏室', 62, 166);
        // 灶与锅
        c.drawRect(
          const Rect.fromLTRB(144, 206, 318, 240),
          fill(const Color(0xFFB9C3D6)),
        );
        for (final x in const [196.0, 212.0, 228.0, 244.0]) {
          c.drawPath(
            Path()
              ..moveTo(x, 194)
              ..quadraticBezierTo(x + 7, 203, x, 206)
              ..quadraticBezierTo(x - 7, 203, x, 194),
            fill(const Color(0xFFFF9A3D)),
          );
        }
        _pot(c, const Rect.fromLTRB(170, 134, 270, 192));
        _puff(c, const Offset(196, 104), 12);
        _puff(c, const Offset(184, 76), 15);
        _puff(c, const Offset(196, 44), 17);
        _lid(c, const Offset(228, 98), const Offset(308, 64));
        _tag(c, const Offset(116, 66), '1', !ask && _i == 0);
        _tag(c, const Offset(158, 58), '2', !ask && _i == 1);
        _tag(c, const Offset(306, 98), '3', !ask && _i == 2);
      },
      controls: [
        if (!ask)
          figChips(
            keyPrefix: 'ch03-kitchen',
            labels: [for (final e in kKitchenSpots) e.$1],
            selected: _i,
            onSelected: (i) => setState(() => _i = i),
          ),
      ],
      readout: ask ? null : kKitchenSpots[_i].$2,
      readoutKey: const Key('ch03-kitchen-readout'),
      note: ask ? '看图上的 1、2、3：变化前后各是什么状态？' : null,
    );
  }
}

/// 3.5#3 检查屏：锅盖上的小水珠（只画水蒸气碰到锅盖，不写变化名称）。
class Ch03PotLidFigure extends StatelessWidget {
  const Ch03PotLidFigure({super.key});

  @override
  Widget build(BuildContext context) {
    return FigureFrame(
      height: 230,
      canvasKey: const Key('ch03-lid-canvas'),
      token: 0,
      semantics: '锅里的热水上方有水蒸气升起，碰到锅盖，锅盖内壁挂着小水珠',
      draw: (c) {
        _pot(c, const Rect.fromLTRB(60, 140, 200, 212));
        // 剖开一块看锅里的水。
        c.drawRect(const Rect.fromLTRB(70, 160, 190, 202), fill(cHotWater));
        c.drawLine(
          const Offset(70, 160),
          const Offset(190, 160),
          line(cHeat, 1.5),
        );
        label(c, '热水', 130, 182, size: 14, bold: true);
        for (final x in const [88.0, 116.0, 144.0, 172.0]) {
          wavyUp(c, x, 130, 92, cHeat);
        }
        _lid(c, const Offset(54, 66), const Offset(206, 66));
        for (final (from, y, s) in const [
          (Offset(200, 74), 74.0, '小水珠'),
          (Offset(178, 112), 112.0, '看不见的\n水蒸气'),
        ]) {
          c.drawLine(from, Offset(228, y), line(cCool, 1));
          label(c, s, 232, y, ax: 0);
        }
      },
    );
  }
}
