// u03.l3 第 5 屏：元素周期表简介（课本 P79–P80 附近，书页 72–73，页码待核）。
// 讲解依据：每个小格里有原子序数、元素符号和元素名称；横行叫周期，共 7 个周期；
// 纵行共 18 个，性质相似的元素排在同一族，第 8、9、10 三个纵行合成一个族，所以共 16 个族；
// 原子序数等于原子的质子数。
// 这里画的是周期表的「外形示意」：只用格子表示元素的位置，不画全部 118 个元素，
// 点下面的元素看它在表里的位置和小格里的内容（原子序数：氢 1、碳 6、氧 8、钠 11、氯 17、钙 20）。
import 'package:material_ui/material_ui.dart';

import '../atom_draw.dart';
import '../figure_kit.dart';

/// 示意用的元素：名称、符号、原子序数、周期（行）、纵行（列，从 1 数）。
const List<({String name, String sym, int z, int period, int col})>
kPeriodicPick = [
  (name: '氢', sym: 'H', z: 1, period: 1, col: 1),
  (name: '碳', sym: 'C', z: 6, period: 2, col: 14),
  (name: '氧', sym: 'O', z: 8, period: 2, col: 16),
  (name: '钠', sym: 'Na', z: 11, period: 3, col: 1),
  (name: '氯', sym: 'Cl', z: 17, period: 3, col: 17),
  (name: '钙', sym: 'Ca', z: 20, period: 4, col: 2),
];

/// 周期表外形：第几周期（1～7）有哪些纵行（1～18）。
bool periodicHasCell(int period, int col) {
  if (period == 1) return col == 1 || col == 18;
  if (period == 2 || period == 3) return col <= 2 || col >= 13;
  return true;
}

class PeriodicTableFigure extends StatefulWidget {
  const PeriodicTableFigure({super.key});

  @override
  State<PeriodicTableFigure> createState() => _PeriodicTableFigureState();
}

class _PeriodicTableFigureState extends State<PeriodicTableFigure> {
  int picked = 1;

  @override
  Widget build(BuildContext context) {
    final e = kPeriodicPick[picked];
    return Column(
      key: const Key('fig-periodic'),
      mainAxisSize: MainAxisSize.min,
      children: [
        FigurePanel(
          ratio: 1.9,
          caption:
              '示意图：${e.name}在第 ${e.period} 周期、第 ${e.col} 纵行，原子序数 ${e.z}，质子数也是 ${e.z}',
          child: CustomPaint(
            painter: PeriodicPainter(picked),
            child: const SizedBox.expand(),
          ),
        ),
        const SizedBox(height: 4),
        Wrap(
          spacing: 8,
          alignment: WrapAlignment.center,
          children: [
            for (var i = 0; i < kPeriodicPick.length; i++)
              ChoiceChip(
                label: Text('${kPeriodicPick[i].name} ${kPeriodicPick[i].sym}'),
                selected: picked == i,
                onSelected: (_) => setState(() => picked = i),
              ),
          ],
        ),
      ],
    );
  }
}

class PeriodicPainter extends CustomPainter {
  PeriodicPainter(this.picked);
  final int picked;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final e = kPeriodicPick[picked];
    // 左侧：周期表外形，右侧：小格放大
    final gridW = w * .66;
    final cell = (gridW - 24) / 18;
    final gx = 22.0;
    final gy = h * .16;
    for (var p = 1; p <= 7; p++) {
      for (var c = 1; c <= 18; c++) {
        if (!periodicHasCell(p, c)) continue;
        final r = Rect.fromLTWH(
          gx + (c - 1) * cell + .5,
          gy + (p - 1) * cell + .5,
          cell - 1,
          cell - 1,
        );
        final on = p == e.period && c == e.col;
        final inRow = p == e.period;
        canvas.drawRRect(
          RRect.fromRectAndRadius(r, const Radius.circular(2)),
          Paint()
            ..color = on
                ? const Color(0xFFE5502B)
                : inRow
                ? const Color(0xFFFFD8A8)
                : const Color(0xFFFFFFFF).withValues(alpha: .85),
        );
      }
    }
    // 第 8、9、10 纵行合成一个族：用括线标出
    canvas.drawRect(
      Rect.fromLTWH(gx + 7 * cell, gy + 3 * cell, 3 * cell, 4 * cell),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = const Color(0xFF3F8F5B),
    );
    drawLabel(
      canvas,
      '8、9、10 纵行合成一族',
      Offset(gx + 8.5 * cell, gy + 7.7 * cell),
      11,
      color: const Color(0xFF3F8F5B),
    );
    // 周期编号（横行）
    for (var p = 1; p <= 7; p++) {
      drawLabel(
        canvas,
        '$p',
        Offset(10, gy + (p - .5) * cell),
        11,
        color: const Color(0xFF3D4A5C),
      );
    }
    drawLabel(canvas, '周期', Offset(14, gy - 10), 11, weight: FontWeight.w700);
    drawLabel(
      canvas,
      '纵行 1～18（共 18 个）',
      Offset(gx + 9 * cell, gy - 10),
      11,
      weight: FontWeight.w700,
    );
    // 右侧：小格放大
    final bx = w * .72;
    final bw = w * .24;
    final box = Rect.fromLTWH(bx, h * .2, bw, bw * 1.1);
    canvas.drawRRect(
      RRect.fromRectAndRadius(box, const Radius.circular(10)),
      Paint()..color = Colors.white,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(box, const Radius.circular(10)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = const Color(0xFFE5502B),
    );
    drawLabel(
      canvas,
      '${e.z}',
      Offset(box.left + bw * .18, box.top + 16),
      15,
      weight: FontWeight.w700,
    );
    drawLabel(
      canvas,
      e.sym,
      Offset(box.center.dx, box.center.dy - 2),
      bw * .38,
      weight: FontWeight.w700,
      color: const Color(0xFF3D4A5C),
    );
    drawLabel(canvas, e.name, Offset(box.center.dx, box.bottom - 16), 15);
    drawLabel(
      canvas,
      '原子序数',
      Offset(box.center.dx, box.top - 12),
      12,
      color: const Color(0xFF6B7885),
    );
    drawLabel(
      canvas,
      '＝ 质子数',
      Offset(box.center.dx, box.bottom + 16),
      12,
      color: const Color(0xFF6B7885),
    );
  }

  @override
  bool shouldRepaint(PeriodicPainter old) => old.picked != picked;
}
