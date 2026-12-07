// 第一章第 4 节观测关页面（PH-111-a）：先预测，再调节档位，对照时间与平均速度。
// 非模拟部分为 widget（PH-111-a）；模拟部分见 ch01_observation_sim.dart（PH-111-b，经 S-12 封装）。无动画、无闪烁（决定 0043）。
import 'package:material_ui/material_ui.dart';
import 'package:shared/animation/animation.dart';

import 'ch01_observation.dart';
import 'ch01_observation_sim.dart';

class Ch01ObservationPage extends StatefulWidget {
  const Ch01ObservationPage({
    super.key,
    required this.scenario,
    this.animationService,
  });

  final ObservationScenario scenario;

  /// S-12 动画服务；为空或键未登记时用 widget 回退。
  final AnimationService? animationService;

  @override
  State<Ch01ObservationPage> createState() => _Ch01ObservationPageState();
}

class _Ch01ObservationPageState extends State<Ch01ObservationPage> {
  SpeedTrend? _prediction;
  int _index = 0;
  final Set<int> _seen = {0};
  bool _compared = false;
  late final ObservationSimController _sim = ObservationSimController(
    scenario: widget.scenario,
    service: widget.animationService,
  );

  @override
  void dispose() {
    _sim.dispose();
    super.dispose();
  }

  ObservationScenario get _s => widget.scenario;
  bool get _predicted => _prediction != null;

  void _predict(SpeedTrend p) {
    if (_predicted) return;
    setState(() => _prediction = p);
  }

  void _setIndex(double v) {
    setState(() {
      _index = v.round();
      _seen.add(_index);
      _sim.setLevel(_index);
    });
  }

  void _compare() {
    if (_seen.length < 2 || _compared) return;
    setState(() => _compared = true);
  }

  @override
  Widget build(BuildContext context) {
    final trial = _s.trialAt(_index);
    return Scaffold(
      appBar: AppBar(title: const Text('第一章 平均速度 · 观测')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(_s.prompt),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            children: [
              for (final p in SpeedTrend.values)
                OutlinedButton(
                  key: Key('obs-predict-${p.name}'),
                  onPressed: _predicted ? null : () => _predict(p),
                  child: Text(p.label),
                ),
            ],
          ),
          if (_prediction != null) ...[
            const SizedBox(height: 12),
            Text('你的预测：${_prediction!.label}。先不揭晓，调一调再对照。'),
          ],
          if (_predicted) ...[
            const SizedBox(height: 24),
            Text('调节${_s.conditionLabel}，看小车用时的变化。'),
            Slider(
              key: const Key('obs-slider'),
              min: 0,
              max: (_s.trials.length - 1).toDouble(),
              divisions: _s.trials.length - 1,
              value: _index.toDouble(),
              label: '第 ${trial.level} 档',
              onChanged: _compared ? null : _setIndex,
            ),
            Text(
              key: const Key('obs-readout'),
              '第 ${trial.level} 档：路程 ${trial.distanceM} m，'
              '用时 ${trial.timeS} s，平均速度 ${trial.speedMps.toStringAsFixed(2)} m/s',
            ),
            const SizedBox(height: 8),
            ObservationSimView(controller: _sim),
            const SizedBox(height: 16),
            ElevatedButton(
              key: const Key('obs-compare'),
              onPressed: (_seen.length >= 2 && !_compared) ? _compare : null,
              child: const Text('对照预测'),
            ),
            if (_seen.length < 2) const Text('至少看过两个档位后才能对照。'),
            if (_compared) ...[
              const SizedBox(height: 12),
              Text(
                key: const Key('obs-conclusion'),
                _s.conclusion(_prediction!),
              ),
            ],
          ],
        ],
      ),
    );
  }
}
