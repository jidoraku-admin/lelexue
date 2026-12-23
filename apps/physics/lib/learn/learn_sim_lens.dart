// 学习屏只读凸透镜成像演示（PH-IN-39 R0）：拖物距，看像的性质与位置变化；不判星、不记进度。
import 'package:material_ui/material_ui.dart';

import '../ch05_lens_image_observation.dart';

class LearnLensSim extends StatefulWidget {
  const LearnLensSim({super.key, required this.data, required this.hint});
  final LensData data;
  final String hint;

  @override
  State<LearnLensSim> createState() => _LearnLensSimState();
}

class _LearnLensSimState extends State<LearnLensSim> {
  late double _u = widget.data.stages.first.object.toDouble();

  @override
  Widget build(BuildContext context) {
    final d = widget.data;
    final u = _u.round();
    final r = computeLens(u, d.focal);
    final where = !r.imaged
        ? d.text('noImage')
        : r.virtual
        ? d.text('whereVirtual', {'image': r.image!})
        : d.text('whereReal', {'image': r.image!});
    final scheme = Theme.of(context).colorScheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(widget.hint),
        SizedBox(
          height: 100,
          width: double.infinity,
          child: CustomPaint(
            key: const Key('lens-sim-diagram'),
            painter: _LensSimPainter(
              u,
              r,
              d.focal,
              scheme.primary,
              scheme.outline,
            ),
          ),
        ),
        Slider(
          key: const Key('lens-sim-object'),
          min: 4,
          max: 3.0 * d.focal,
          divisions: 3 * d.focal - 4,
          value: _u,
          onChanged: (v) => setState(() => _u = v),
        ),
        Text(
          key: const Key('lens-sim-readout'),
          d.text('reading', {
            'object': u,
            'result': d.describe(r),
            'where': where,
          }),
        ),
      ],
    );
  }
}

class _LensSimPainter extends CustomPainter {
  _LensSimPainter(this.object, this.result, this.focal, this.color, this.axis);
  final int object;
  final LensResult result;
  final int focal;
  final Color color;
  final Color axis;

  @override
  void paint(Canvas canvas, Size size) {
    final mid = size.width / 2;
    final y = size.height / 2;
    final unit = (size.width / 2 - 16) / (3 * focal);
    canvas.drawLine(Offset(0, y), Offset(size.width, y), Paint()..color = axis);
    canvas.drawLine(
      Offset(mid, 4),
      Offset(mid, size.height - 4),
      Paint()
        ..color = color
        ..strokeWidth = 3,
    );
    for (final k in [focal, 2 * focal]) {
      for (final s in [-1, 1]) {
        canvas.drawCircle(
          Offset(mid + s * k * unit, y),
          2.5,
          Paint()..color = axis,
        );
      }
    }
    canvas.drawCircle(
      Offset(mid - object * unit, y),
      8,
      Paint()..color = color,
    );
    final img = result.image;
    if (result.imaged && img != null) {
      final x = result.virtual ? mid - img * unit : mid + img * unit;
      final radius = switch (result.size!) {
        LensSize.smaller => 5.0,
        LensSize.same => 8.0,
        LensSize.larger => 12.0,
      };
      canvas.drawCircle(
        Offset(x.clamp(8, size.width - 8), y),
        radius,
        Paint()
          ..color = color
          ..style = result.virtual ? PaintingStyle.stroke : PaintingStyle.fill
          ..strokeWidth = 2,
      );
    }
  }

  @override
  bool shouldRepaint(_LensSimPainter o) =>
      o.object != object || o.result.image != result.image;
}
