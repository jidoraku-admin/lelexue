// 学习关「sim」屏（PH-IN-15）：把第一章观测关的斜面小车模拟前移为只读学习屏。
// 只读：不判星、不产生掌握事件，不调用任何进度回调；原观测关页面与判星逻辑不变。
import '../core/common_texts.dart';
import '../core/physics_assets.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/animation/animation.dart';

import '../ch01_observation.dart';
import '../ch01_observation_sim.dart';

/// 学习屏可嵌入的模拟 id 对应的观测数据文件；未登记的 id 只显示文字。
Map<String, String> get kLearnSimAssets => {
  'ch01_observation_slope': physicsData('ch01_observation.json'),
};

class LearnSimView extends StatefulWidget {
  LearnSimView({super.key, required this.simId, AnimationService? service})
    : service = service ?? buildPhysicsAnimationService();

  final String simId;
  final AnimationService service;

  @override
  State<LearnSimView> createState() => _LearnSimViewState();
}

class _LearnSimViewState extends State<LearnSimView> {
  Future<(ObservationScenario, Map<String, dynamic>)>? _future;
  int _index = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final path = kLearnSimAssets[widget.simId];
    if (path != null && _future == null) {
      _future = DefaultAssetBundle.of(context)
          .loadString(path)
          .then((s) => (parseObservationScenarios(s).first, parseObservationUi(s)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final f = _future;
    if (f == null) return const SizedBox.shrink();
    return FutureBuilder<(ObservationScenario, Map<String, dynamic>)>(
      future: f,
      builder: (context, snap) {
        if (snap.hasError) {
          return const KeyedSubtree(
            key: Key('learn-sim-error'),
            child: CommonText('learnSimError'),
          );
        }
        final data = snap.data;
        if (data == null) return const LinearProgressIndicator();
        final s = data.$1;
        final ui = data.$2;
        final trial = s.trialAt(_index);
        return Column(
          key: const Key('learn-sim'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CommonText('learnSimHint', args: {'condition': s.conditionLabel}),
            Slider(
              key: const Key('learn-sim-slider'),
              min: 0,
              max: (s.trials.length - 1).toDouble(),
              divisions: s.trials.length - 1,
              value: _index.toDouble(),
              label: ui['levelTemplate'].toString().replaceAll('{n}', '${trial.level}'),
              onChanged: (v) => setState(() => _index = v.round()),
            ),
            KeyedSubtree(
              key: const Key('learn-sim-readout'),
              child: CommonText(
                'learnSimReadout',
                args: {
                  'level': '${trial.level}',
                  'distance': '${trial.distanceM}',
                  'time': '${trial.timeS}',
                  'speed': trial.speedMps.toStringAsFixed(2),
                },
              ),
            ),
            ObservationSimView(
              trial: trial,
              service: widget.service,
              ui: data.$2,
            ),
          ],
        );
      },
    );
  }
}
