// 学习屏只读天平演示（PH-IN-39 R0）：左盘放物体，右盘加减砝码，看横梁偏向。不判星、不记进度。
import 'package:material_ui/material_ui.dart';

const List<(String, int)> kBalanceObjects = [
  ('小橡皮', 8),
  ('铁钉', 23),
  ('苹果', 130),
];

const List<int> kBalanceWeights = [100, 50, 20, 10, 5, 1];

/// 横梁状态：左重 / 平衡 / 右重。
String balanceState(int objectG, int weightsG) {
  if (objectG > weightsG) return '横梁偏向左盘：物体更重，要加砝码';
  if (objectG < weightsG) return '横梁偏向右盘：砝码太重，要减砝码';
  return '横梁平衡：物体质量等于砝码总质量';
}

/// 横梁倾角（弧度，左重为正），限幅避免画面夸张。
double balanceAngle(int objectG, int weightsG) =>
    ((objectG - weightsG) / 40).clamp(-1.0, 1.0) * 0.25;

class LearnBalanceSim extends StatefulWidget {
  const LearnBalanceSim({super.key, required this.hint});
  final String hint;

  @override
  State<LearnBalanceSim> createState() => _LearnBalanceSimState();
}

class _LearnBalanceSimState extends State<LearnBalanceSim> {
  int _obj = 1;
  final List<int> _added = [];

  int get _sum => _added.fold(0, (a, b) => a + b);

  @override
  Widget build(BuildContext context) {
    final objG = kBalanceObjects[_obj].$2;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(widget.hint),
        Wrap(
          spacing: 6,
          children: [
            for (var i = 0; i < kBalanceObjects.length; i++)
              ChoiceChip(
                key: Key('balance-obj-$i'),
                label: Text(kBalanceObjects[i].$1),
                selected: _obj == i,
                onSelected: (_) => setState(() {
                  _obj = i;
                  _added.clear();
                }),
              ),
          ],
        ),
        SizedBox(
          key: const Key('balance-canvas'),
          height: 40,
          width: double.infinity,
          child: Center(
            child: Transform.rotate(
              angle: -balanceAngle(objG, _sum),
              child: Container(width: 200, height: 6, color: Colors.brown),
            ),
          ),
        ),
        Wrap(
          spacing: 6,
          children: [
            for (final w in kBalanceWeights)
              ActionChip(
                key: Key('balance-add-$w'),
                label: Text('+$w g'),
                onPressed: () => setState(() => _added.add(w)),
              ),
            ActionChip(
              key: const Key('balance-clear'),
              label: const Text('清空砝码'),
              onPressed: () => setState(_added.clear),
            ),
          ],
        ),
        Text(
          key: const Key('balance-readout'),
          '右盘砝码共 $_sum g。${balanceState(objG, _sum)}',
        ),
      ],
    );
  }
}
