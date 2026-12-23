// 学习屏只读温度计演示（PH-IN-39 R0）：拖滑杆看液柱升降并读数；不判星、不记进度。
import 'package:material_ui/material_ui.dart';

class LearnThermometerSim extends StatefulWidget {
  const LearnThermometerSim({super.key, required this.hint});
  final String hint;

  @override
  State<LearnThermometerSim> createState() => _LearnThermometerSimState();
}

class _LearnThermometerSimState extends State<LearnThermometerSim> {
  double _t = 20;

  @override
  Widget build(BuildContext context) {
    final t = _t.round();
    final frac = (t + 20) / 120;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(widget.hint),
        SizedBox(
          height: 120,
          width: 28,
          child: Stack(
            alignment: Alignment.bottomCenter,
            children: [
              Container(color: const Color(0xFFE0E0E0)),
              FractionallySizedBox(
                key: const Key('thermo-sim-column'),
                heightFactor: frac,
                child: Container(color: const Color(0xFFE53935)),
              ),
            ],
          ),
        ),
        Slider(
          key: const Key('thermo-sim-temp'),
          min: -20,
          max: 100,
          divisions: 120,
          value: _t,
          onChanged: (x) => setState(() => _t = x),
        ),
        Text(key: const Key('thermo-sim-readout'), '液柱上表面对准 $t ℃'),
      ],
    );
  }
}
