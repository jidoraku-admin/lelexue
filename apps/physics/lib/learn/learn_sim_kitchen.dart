// 学习屏只读厨房物态变化演示（PH-IN-39 R0）：选一个现象，看变化前后的状态与吸放热。不判星、不记进度。
import 'package:material_ui/material_ui.dart';

/// (现象, 变化前, 变化后, 物态变化名, 是否吸热)
const List<(String, String, String, String, bool)> kKitchenCases = [
  ('冰块化成水', '固态', '液态', '熔化', true),
  ('水烧开冒气', '液态', '气态', '汽化', true),
  ('锅盖内壁的水珠', '气态', '液态', '液化', false),
  ('水放进冷冻室变冰', '液态', '固态', '凝固', false),
];

String kitchenSummary(int i) {
  final (name, from, to, kind, heat) = kKitchenCases[i];
  final h = heat ? '吸热' : '放热';
  return '$name：$from→$to，是$kind，$h';
}

class LearnKitchenSim extends StatefulWidget {
  const LearnKitchenSim({super.key, required this.hint});
  final String hint;

  @override
  State<LearnKitchenSim> createState() => _LearnKitchenSimState();
}

class _LearnKitchenSimState extends State<LearnKitchenSim> {
  int _i = 0;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(widget.hint),
        Wrap(
          spacing: 6,
          children: [
            for (var k = 0; k < kKitchenCases.length; k++)
              ChoiceChip(
                key: Key('kitchen-$k'),
                label: Text(kKitchenCases[k].$1),
                selected: _i == k,
                onSelected: (_) => setState(() => _i = k),
              ),
          ],
        ),
        Text(key: const Key('kitchen-readout'), kitchenSummary(_i)),
      ],
    );
  }
}
