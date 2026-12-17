// 第四章「光的直线传播」观测关整关流程（PH-402）：5 道情境依次预测、调节、对照。
import 'core/catalog.dart';
import 'core/physics_assets.dart';
import 'package:material_ui/material_ui.dart';

import 'ch04_straight_light_observation.dart';
import 'ch04_straight_light_observation_page.dart';

class Ch04StraightLightSeriesPage extends StatefulWidget {
  const Ch04StraightLightSeriesPage({super.key, this.source});

  /// 测试可直接注入 JSON 文本；为空则读取资源文件。
  final String? source;

  @override
  State<Ch04StraightLightSeriesPage> createState() =>
      _Ch04StraightLightSeriesPageState();
}

String _straightLightTitle() => PhysicsCatalog.current.unit(4).lessons[0].title;

class _Ch04StraightLightSeriesPageState
    extends State<Ch04StraightLightSeriesPage> {
  List<LightScenario>? _scenarios;
  Object? _error;
  int _round = 0;
  int _correct = 0;
  bool _roundDone = false;

  @override
  void initState() {
    super.initState();
    if (widget.source != null) {
      _scenarios = parseLightScenarios(widget.source!);
    } else {
      loadPhysicsString(physicsData('ch04-straight-light-observation.json'))
          .then((s) {
            if (mounted) setState(() => _scenarios = parseLightScenarios(s));
          })
          .catchError((Object e) {
            if (mounted) setState(() => _error = e);
          });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      return Scaffold(
        appBar: AppBar(title: Text(_straightLightTitle())),
        body: const Center(child: Text('关卡数据读取失败，请稍后再试。')),
      );
    }
    final list = _scenarios;
    if (list == null) {
      return Scaffold(
        appBar: AppBar(title: Text(_straightLightTitle())),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    if (_round >= list.length) {
      final stars = lightStars(_correct, list.length);
      return Scaffold(
        appBar: AppBar(title: Text('${_straightLightTitle()} · 结算')),
        body: Center(
          child: Text(
            '答对 $_correct / ${list.length} 题，获得 $stars★',
            key: const Key('light-series-result'),
          ),
        ),
      );
    }
    return Column(
      children: [
        Expanded(
          child: Ch04StraightLightObservationPage(
            key: ValueKey('light-round-$_round'),
            scenario: list[_round],
            onCompared: (ok) {
              if (ok) _correct++;
              setState(() => _roundDone = true);
            },
          ),
        ),
        if (_roundDone)
          Material(
            child: ElevatedButton(
              key: const Key('light-series-next'),
              onPressed: () => setState(() {
                _round++;
                _roundDone = false;
              }),
              child: Text(_round == list.length - 1 ? '结算' : '下一题'),
            ),
          ),
      ],
    );
  }
}
