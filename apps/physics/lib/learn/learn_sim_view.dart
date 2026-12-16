// 学习关里的只读模拟屏（PH-IN-15）：把第一章观测页的小车模拟前移为学习屏。
// 只读：不判星、不产生掌握事件；原观测关页面与判定逻辑不变。
// 未知 simId 或数据读取失败时只显示讲解文字，不拦学习。
import 'package:material_ui/material_ui.dart';
import 'package:shared/animation/animation.dart';

import '../ch01_observation.dart';
import '../ch01_observation_sim.dart';

/// 目前接入只读模拟的 simId。
const kLearnSimIds = {'ch01_observation'};

class LearnSimView extends StatefulWidget {
  LearnSimView({
    super.key,
    required this.simId,
    AnimationService? animationService,
  }) : animationService = animationService ?? buildPhysicsAnimationService();

  final String simId;
  final AnimationService animationService;

  @override
  State<LearnSimView> createState() => _LearnSimViewState();
}

class _LearnSimViewState extends State<LearnSimView> {
  Future<ObservationScenario>? _future;
  int _index = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (kLearnSimIds.contains(widget.simId)) {
      _future ??= DefaultAssetBundle.of(context)
          .loadString('assets/data/ch01_observation.json')
          .then((s) => parseObservationScenarios(s).first);
    }
  }

  @override
  Widget build(BuildContext context) {
    final future = _future;
    if (future == null) return const SizedBox.shrink();
    return FutureBuilder<ObservationScenario>(
      future: future,
      builder: (context, snap) {
        if (!snap.hasData) return const SizedBox.shrink();
        final s = snap.data!;
        final trial = s.trialAt(_index);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 12),
            Text('调节${s.conditionLabel}，看小车用时的变化。'),
            Slider(
              key: const Key('learn-sim-slider'),
              min: 0,
              max: (s.trials.length - 1).toDouble(),
              divisions: s.trials.length - 1,
              value: _index.toDouble(),
              label: '第 ${trial.level} 档',
              onChanged: (v) => setState(() => _index = v.round()),
            ),
            Text(
              key: const Key('learn-sim-readout'),
              '第 ${trial.level} 档：路程 ${trial.distanceM} m，'
              '用时 ${trial.timeS} s，平均速度 ${trial.speedMps.toStringAsFixed(2)} m/s',
            ),
            const SizedBox(height: 8),
            ObservationSimView(trial: trial, service: widget.animationService),
          ],
        );
      },
    );
  }
}
