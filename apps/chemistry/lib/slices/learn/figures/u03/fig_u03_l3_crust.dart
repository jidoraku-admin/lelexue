// u03.l3 第 6 屏：地壳中含量前四位的元素（氧、硅、铝、铁，按含量从多到少）。
// 课本依据（元素的分布，P80 附近，书页 73，页码待核）：地壳里含量最多的元素是氧，其次是硅、铝、铁。
// 只画名次台阶，不写具体百分数（本屏讲解没有给数字，不确定的数字不写）。
import 'package:material_ui/material_ui.dart';

import '../atom_draw.dart';
import '../figure_kit.dart';

/// 地壳中含量从多到少的前四种元素。
const List<(String, String)> kCrustTop4 = [
  ('氧', 'O'),
  ('硅', 'Si'),
  ('铝', 'Al'),
  ('铁', 'Fe'),
];

class CrustRankFigure extends StatefulWidget {
  const CrustRankFigure({super.key});

  @override
  State<CrustRankFigure> createState() => _CrustRankFigureState();
}

class _CrustRankFigureState extends State<CrustRankFigure> {
  int? picked;

  @override
  Widget build(BuildContext context) {
    final p = picked;
    return Column(
      key: const Key('fig-crust'),
      mainAxisSize: MainAxisSize.min,
      children: [
        FigurePanel(
          ratio: 1.9,
          caption: p == null
              ? '示意图：地壳里含量最多的元素是氧，其次是硅、铝、铁（只表示名次）'
              : '第 ${p + 1} 名：${kCrustTop4[p].$1}（${kCrustTop4[p].$2}）',
          child: CustomPaint(
            painter: CrustPainter(p),
            child: const SizedBox.expand(),
          ),
        ),
        const SizedBox(height: 4),
        Wrap(
          spacing: 8,
          alignment: WrapAlignment.center,
          children: [
            for (var i = 0; i < kCrustTop4.length; i++)
              ChoiceChip(
                label: Text('${kCrustTop4[i].$1} ${kCrustTop4[i].$2}'),
                selected: picked == i,
                onSelected: (_) =>
                    setState(() => picked = picked == i ? null : i),
              ),
          ],
        ),
      ],
    );
  }
}

class CrustPainter extends CustomPainter {
  CrustPainter(this.picked);
  final int? picked;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final colors = [
      const Color(0xFFE5534B),
      const Color(0xFFB08968),
      const Color(0xFF8FA3B5),
      const Color(0xFF6B6B6B),
    ];
    final bw = w * .16;
    final gap = w * .05;
    final left = (w - (4 * bw + 3 * gap)) / 2;
    final base = h * .84;
    for (var i = 0; i < 4; i++) {
      // 台阶高度只表示名次，一级一级往下
      final bh = h * (.62 - i * .12);
      final r = Rect.fromLTWH(left + i * (bw + gap), base - bh, bw, bh);
      final on = picked == null || picked == i;
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          r,
          topLeft: const Radius.circular(6),
          topRight: const Radius.circular(6),
        ),
        Paint()..color = colors[i].withValues(alpha: on ? 1 : .3),
      );
      drawLabel(
        canvas,
        kCrustTop4[i].$2,
        Offset(r.center.dx, r.top + bh * .32),
        bw * .42,
        weight: FontWeight.w700,
        color: Colors.white,
      );
      drawLabel(canvas, kCrustTop4[i].$1, Offset(r.center.dx, base + 14), 14);
      drawLabel(
        canvas,
        '第 ${i + 1}',
        Offset(r.center.dx, r.top - 11),
        13,
        weight: FontWeight.w700,
        color: const Color(0xFF3D4A5C),
      );
    }
    canvas.drawLine(
      Offset(left - 8, base),
      Offset(left + 4 * bw + 3 * gap + 8, base),
      Paint()
        ..strokeWidth = 1.5
        ..color = const Color(0xFF55707F),
    );
  }

  @override
  bool shouldRepaint(CrustPainter old) => old.picked != picked;
}
