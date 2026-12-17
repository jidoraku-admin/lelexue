// 第四章「光的直线传播」观测关页面：先预测（提交不可改），再调中间挡板孔位，至少 2 档后对照。
import 'package:material_ui/material_ui.dart';

import 'core/catalog.dart';

import 'ch04_straight_light_observation.dart';

class Ch04StraightLightObservationPage extends StatefulWidget {
  const Ch04StraightLightObservationPage({
    super.key,
    required this.scenario,
    this.onCompared,
  });

  final LightScenario scenario;

  /// 对照后回调预测是否正确（一次对照记 1 题）。
  final ValueChanged<bool>? onCompared;

  @override
  State<Ch04StraightLightObservationPage> createState() =>
      _Ch04StraightLightObservationPageState();
}

class _Ch04StraightLightObservationPageState
    extends State<Ch04StraightLightObservationPage> {
  SpotPrediction? _prediction;
  final Set<int> _tried = {};
  int? _level;
  bool _compared = false;

  @override
  Widget build(BuildContext context) {
    final s = widget.scenario;
    final level = _level;
    return Scaffold(
      appBar: AppBar(
        title: Text('${PhysicsCatalog.current.unit(4).title} · ${PhysicsCatalog.current.unit(4).lessons[0].title}（观测）'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('灯灯：${s.name}。光穿过三块挡板，屏上会出现光斑吗？（情境为界面模拟）'),
          Wrap(
            spacing: 8,
            children: [
              for (final p in SpotPrediction.values)
                OutlinedButton(
                  key: Key('light-predict-${p.name}'),
                  onPressed: _prediction != null
                      ? null
                      : () => setState(() => _prediction = p),
                  child: Text(p.label),
                ),
            ],
          ),
          if (_prediction != null) ...[
            const SizedBox(height: 12),
            Text('你的预测：${_prediction!.label}。'),
            const Text('移动中间挡板的孔位（至少试 2 档）：'),
            Wrap(
              spacing: 8,
              children: [
                for (var i = 0; i < holeLevels; i++)
                  ChoiceChip(
                    key: Key('light-level-$i'),
                    label: Text('第 ${i + 1} 档'),
                    selected: _level == i,
                    onSelected: _compared
                        ? null
                        : (_) => setState(() {
                            _level = i;
                            _tried.add(i);
                          }),
                  ),
              ],
            ),
            if (level != null)
              Text(
                s.spotAppearsWithMiddleAt(level)
                    ? '孔在第 ${level + 1} 档：光斑出现'
                    : '孔在第 ${level + 1} 档：光被挡住，没有光斑',
              ),
            ElevatedButton(
              key: const Key('light-compare'),
              onPressed: canCompare(_tried) && !_compared
                  ? () {
                      setState(() => _compared = true);
                      widget.onCompared?.call(
                        isSpotPredictionCorrect(_prediction!, s),
                      );
                    }
                  : null,
              child: const Text('对照预测'),
            ),
            if (_compared) Text(lightConclusion(_prediction!, s)),
          ],
        ],
      ),
    );
  }
}
