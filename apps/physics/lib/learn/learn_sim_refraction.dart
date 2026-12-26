// 学习屏只读折射演示（PH-IN-39 R0）：拖入射角、切换介质，看折射角随之变化；不判星、不记进度。
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../ch04_refraction_observation.dart';

/// 折射角（度）：只按教材口径表现「折射角小于／大于入射角」，不涉及折射率与斯涅尔定律。
/// 档位差每升一档，折射角约为入射角的 0.8 倍；反向则放大，最大取 89°。
double refractionAngleDeg(double incidentDeg, int rankFrom, int rankTo) {
  final k = rankTo >= rankFrom
      ? math.pow(0.8, rankTo - rankFrom).toDouble()
      : math.pow(1.25, rankFrom - rankTo).toDouble();
  return math.min(89, incidentDeg * k);
}

class LearnRefractionSim extends StatefulWidget {
  const LearnRefractionSim({super.key, required this.data, required this.hint});
  final RefractionData data;
  final String hint;

  @override
  State<LearnRefractionSim> createState() => _LearnRefractionSimState();
}

class _LearnRefractionSimState extends State<LearnRefractionSim> {
  int _pair = 0;
  double _angle = 40;

  @override
  Widget build(BuildContext context) {
    final d = widget.data;
    final pairs = d.predictions;
    final p = pairs[_pair];
    final n1 = d.bendRank[p.from]!;
    final n2 = d.bendRank[p.to]!;
    final r = refractionAngleDeg(_angle, n1, n2);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(widget.hint),
        Wrap(
          spacing: 8,
          children: [
            for (var i = 0; i < pairs.length; i++)
              ChoiceChip(
                key: Key('refraction-pair-$i'),
                label: Text('${pairs[i].from}→${pairs[i].to}'),
                selected: i == _pair,
                onSelected: (_) => setState(() => _pair = i),
              ),
          ],
        ),
        SizedBox(
          height: 180,
          child: CustomPaint(
            key: const Key('refraction-diagram'),
            size: const Size(double.infinity, 180),
            painter: _RefractionPainter(
              _angle,
              r,
              Theme.of(context).colorScheme.primary,
              Theme.of(context).colorScheme.outline,
            ),
          ),
        ),
        Slider(
          key: const Key('refraction-angle'),
          min: 5,
          max: 80,
          divisions: 75,
          value: _angle,
          onChanged: (v) => setState(() => _angle = v),
        ),
        Text(
          key: const Key('refraction-readout'),
          '入射角 ${_angle.round()}°，折射角 ${r.round()}°，'
          '${d.bendOption(d.bendFor(p.from, p.to))}',
        ),
      ],
    );
  }
}

class _RefractionPainter extends CustomPainter {
  _RefractionPainter(this.inc, this.refr, this.ray, this.line);
  final double inc;
  final double? refr;
  final Color ray;
  final Color line;

  @override
  void paint(Canvas c, Size s) {
    final o = Offset(s.width / 2, s.height / 2);
    final len = s.height / 2 - 6;
    final base = Paint()
      ..color = line
      ..strokeWidth = 1.5;
    c.drawLine(Offset(0, o.dy), Offset(s.width, o.dy), base);
    c.drawLine(Offset(o.dx, 0), Offset(o.dx, s.height), base);
    final p = Paint()
      ..color = ray
      ..strokeWidth = 3;
    final a = inc * math.pi / 180;
    c.drawLine(o + Offset(-len * math.sin(a), -len * math.cos(a)), o, p);
    final r = refr;
    if (r == null) {
      c.drawLine(o, o + Offset(len * math.sin(a), -len * math.cos(a)), p);
    } else {
      final b = r * math.pi / 180;
      c.drawLine(o, o + Offset(len * math.sin(b), len * math.cos(b)), p);
    }
  }

  @override
  bool shouldRepaint(_RefractionPainter o) => o.inc != inc || o.refr != refr;
}
