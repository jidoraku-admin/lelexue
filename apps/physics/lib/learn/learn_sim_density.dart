// 学习屏只读密度演示（PH-IN-39 R0）：拖体积，质量随之变化，m/V 不变；不判星、不记进度。
import 'package:material_ui/material_ui.dart';

import '../ch06_density_observation.dart';

class LearnDensitySim extends StatefulWidget {
  const LearnDensitySim({super.key, required this.data, required this.hint});
  final DensityData data;
  final String hint;

  @override
  State<LearnDensitySim> createState() => _LearnDensitySimState();
}

class _LearnDensitySimState extends State<LearnDensitySim> {
  double _v = 20;
  int _which = 0;

  @override
  Widget build(BuildContext context) {
    final reads = [for (final s in widget.data.sorts.take(2)) s.reading];
    final rho = reads[_which.clamp(0, reads.length - 1)].density;
    final v = _v.round();
    final m = rho * v;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(widget.hint),
        Wrap(
          spacing: 8,
          children: [
            for (var i = 0; i < reads.length; i++)
              ChoiceChip(
                key: Key('density-sim-pick-$i'),
                label: Text(i == 0 ? '石块' : '盐水'),
                selected: _which == i,
                onSelected: (_) => setState(() => _which = i),
              ),
          ],
        ),
        Slider(
          key: const Key('density-sim-volume'),
          min: 10,
          max: 60,
          divisions: 50,
          value: _v,
          onChanged: (x) => setState(() => _v = x),
        ),
        Text(
          key: const Key('density-sim-readout'),
          'V = $v cm³，m = ${m.toStringAsFixed(1)} g，'
          'm/V = ${(m / v).toStringAsFixed(2)} g/cm³',
        ),
      ],
    );
  }
}
