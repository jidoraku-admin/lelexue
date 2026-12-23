// 学习屏只读密度应用演示（PH-IN-39 R0）：选一块样品，用 ρ=m/V 算密度并对照常见物质。不判星、不记进度。
import 'package:material_ui/material_ui.dart';

/// (名称, 质量 g, 体积 cm³)
const List<(String, double, double)> kDensityAppSamples = [
  ('铁块', 78, 10),
  ('铝块', 27, 10),
  ('铜块', 89, 10),
  ('冰块', 9, 10),
];

/// 常见物质密度 g/cm³。
const Map<String, double> kDensityTable = {
  '铁': 7.8,
  '铝': 2.7,
  '铜': 8.9,
  '冰': 0.9,
};

double densityOf(double mass, double volume) => mass / volume;

/// 按密度对照表找最接近的物质。
String densityMatch(double rho) {
  var best = kDensityTable.keys.first;
  for (final k in kDensityTable.keys) {
    if ((kDensityTable[k]! - rho).abs() < (kDensityTable[best]! - rho).abs()) {
      best = k;
    }
  }
  return best;
}

class LearnDensityAppSim extends StatefulWidget {
  const LearnDensityAppSim({super.key, required this.hint});
  final String hint;

  @override
  State<LearnDensityAppSim> createState() => _LearnDensityAppSimState();
}

class _LearnDensityAppSimState extends State<LearnDensityAppSim> {
  int _i = 0;

  @override
  Widget build(BuildContext context) {
    final (name, m, v) = kDensityAppSamples[_i];
    final rho = densityOf(m, v);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(widget.hint),
        Wrap(
          spacing: 6,
          children: [
            for (var k = 0; k < kDensityAppSamples.length; k++)
              ChoiceChip(
                key: Key('densapp-$k'),
                label: Text('样品${k + 1}'),
                selected: _i == k,
                onSelected: (_) => setState(() => _i = k),
              ),
          ],
        ),
        Text(
          key: const Key('densapp-readout'),
          '质量 ${m.toStringAsFixed(0)} g，体积 ${v.toStringAsFixed(0)} cm³，'
          'ρ=m/V=${rho.toStringAsFixed(1)} g/cm³，对照密度表最接近：${densityMatch(rho)}（样品是$name）',
        ),
      ],
    );
  }
}
