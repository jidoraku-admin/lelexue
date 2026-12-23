// 学习屏只读透镜会聚/发散演示（PH-IN-39 R0）：切换透镜类型，看平行光束的去向；不判星、不记进度。
import 'package:material_ui/material_ui.dart';

/// 平行光穿过透镜后的走向描述：凸透镜会聚，凹透镜发散。
String lensBeamEffect(bool convex) =>
    convex ? '平行光穿过后向中间靠拢，会聚到焦点' : '平行光穿过后向外散开，反向延长线交于虚焦点';

/// 光线离开透镜后的相对位置：凸透镜向轴靠拢，凹透镜远离轴。
double lensRayY(bool convex, double y0, double t) =>
    convex ? y0 * (1 - t) : y0 * (1 + t);

class LearnLensConceptSim extends StatefulWidget {
  const LearnLensConceptSim({super.key, required this.hint});
  final String hint;

  @override
  State<LearnLensConceptSim> createState() => _LearnLensConceptSimState();
}

class _LearnLensConceptSimState extends State<LearnLensConceptSim> {
  bool? _convex;

  @override
  Widget build(BuildContext context) {
    final c = _convex;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(widget.hint),
        Wrap(
          spacing: 6,
          children: [
            ChoiceChip(
              key: const Key('lens-concept-convex'),
              label: const Text('凸透镜'),
              selected: c == true,
              onSelected: (_) => setState(() => _convex = true),
            ),
            ChoiceChip(
              key: const Key('lens-concept-concave'),
              label: const Text('凹透镜'),
              selected: c == false,
              onSelected: (_) => setState(() => _convex = false),
            ),
          ],
        ),
        if (c != null)
          SizedBox(
            key: const Key('lens-concept-canvas'),
            height: 120,
            width: double.infinity,
            child: CustomPaint(painter: _BeamPainter(c)),
          ),
        Text(
          key: const Key('lens-concept-readout'),
          c == null ? '选一种透镜，看平行光怎么走' : lensBeamEffect(c),
        ),
      ],
    );
  }
}

class _BeamPainter extends CustomPainter {
  _BeamPainter(this.convex);
  final bool convex;

  @override
  void paint(Canvas canvas, Size size) {
    final mid = size.height / 2;
    final lx = size.width / 2;
    final ray = Paint()
      ..color = const Color(0xFFE6A100)
      ..strokeWidth = 2;
    final lens = Paint()
      ..color = const Color(0xFF3B7DD8)
      ..strokeWidth = 4;
    canvas.drawLine(Offset(lx, 8), Offset(lx, size.height - 8), lens);
    for (final y0 in [-30.0, -15.0, 15.0, 30.0]) {
      canvas.drawLine(Offset(0, mid + y0), Offset(lx, mid + y0), ray);
      canvas.drawLine(
        Offset(lx, mid + y0),
        Offset(size.width, mid + lensRayY(convex, y0, 1.0)),
        ray,
      );
    }
  }

  @override
  bool shouldRepaint(_BeamPainter o) => o.convex != convex;
}
