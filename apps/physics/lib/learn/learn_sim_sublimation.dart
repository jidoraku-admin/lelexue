// 学习屏只读升华凝华演示（PH-IN-39 R0）：切换加热/冷却，看碘的状态变化。不判星、不记进度。
import 'package:material_ui/material_ui.dart';

/// 碘的状态：加热 → 碘蒸气（升华，吸热）；冷却 → 固态碘（凝华，放热）。
String sublimationState(bool heating) => heating
    ? '固态碘直接变成紫色碘蒸气：升华（吸热），不经过液态'
    : '碘蒸气遇冷直接变回固态碘：凝华（放热），不经过液态';

/// 蒸气浓度 0~1。
double sublimationVapor(bool heating, int steps) =>
    (heating ? steps / 5 : 1 - steps / 5).clamp(0.0, 1.0);

class LearnSublimationSim extends StatefulWidget {
  const LearnSublimationSim({super.key, required this.hint});
  final String hint;

  @override
  State<LearnSublimationSim> createState() => _LearnSublimationSimState();
}

class _LearnSublimationSimState extends State<LearnSublimationSim> {
  bool _heating = true;
  int _steps = 0;

  @override
  Widget build(BuildContext context) {
    final v = sublimationVapor(_heating, _steps);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(widget.hint),
        Wrap(
          spacing: 6,
          children: [
            ChoiceChip(
              key: const Key('subl-heat'),
              label: const Text('加热'),
              selected: _heating,
              onSelected: (_) => setState(() {
                _heating = true;
                _steps = 0;
              }),
            ),
            ChoiceChip(
              key: const Key('subl-cool'),
              label: const Text('冷却'),
              selected: !_heating,
              onSelected: (_) => setState(() {
                _heating = false;
                _steps = 0;
              }),
            ),
            ActionChip(
              key: const Key('subl-step'),
              label: const Text('过一会儿'),
              onPressed: () =>
                  setState(() => _steps = (_steps + 1).clamp(0, 5)),
            ),
          ],
        ),
        Container(
          key: const Key('subl-flask'),
          width: 80,
          height: 60,
          color: Colors.purple.withValues(alpha: v * 0.8),
        ),
        Text(
          key: const Key('subl-readout'),
          '蒸气浓度 ${(v * 100).round()}%。${sublimationState(_heating)}',
        ),
      ],
    );
  }
}
