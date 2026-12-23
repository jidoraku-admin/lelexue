// 学习屏只读隔音材料演示（PH-IN-39 R0）：换一种材料，看传到屋里的噪声变化。不判星、不记进度。
import 'package:material_ui/material_ui.dart';

/// (材料, 隔声档 0 低 1 中 2 高)
const List<(String, int)> kSoundproofMaterials = [
  ('薄玻璃', 0),
  ('木板', 1),
  ('松软多孔的吸音棉', 2),
];

const double kOutsideDb = 80;

/// 隔声档越高，传入的噪声越小。
double soundInside(int tier) => kOutsideDb - 15.0 * (tier + 1);

class LearnSoundproofSim extends StatefulWidget {
  const LearnSoundproofSim({super.key, required this.hint});
  final String hint;

  @override
  State<LearnSoundproofSim> createState() => _LearnSoundproofSimState();
}

class _LearnSoundproofSimState extends State<LearnSoundproofSim> {
  int _i = 0;

  @override
  Widget build(BuildContext context) {
    final (name, tier) = kSoundproofMaterials[_i];
    final db = soundInside(tier);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(widget.hint),
        Wrap(
          spacing: 6,
          children: [
            for (var k = 0; k < kSoundproofMaterials.length; k++)
              ChoiceChip(
                key: Key('soundproof-$k'),
                label: Text(kSoundproofMaterials[k].$1),
                selected: _i == k,
                onSelected: (_) => setState(() => _i = k),
              ),
          ],
        ),
        LinearProgressIndicator(value: db / kOutsideDb),
        Text(
          key: const Key('soundproof-readout'),
          '墙外 ${kOutsideDb.toStringAsFixed(0)} dB，用$name隔音后屋里约 ${db.toStringAsFixed(0)} dB',
        ),
      ],
    );
  }
}
