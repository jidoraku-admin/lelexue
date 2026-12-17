// 第四章「光的直线传播」观测关整关流程（PH-402）：5 道情境依次预测、调节、对照。
import 'dart:convert';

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

class _Ch04StraightLightSeriesPageState
    extends State<Ch04StraightLightSeriesPage> {
  static String get _ttlName => PhysicsCatalog.current.unit(4).lessons[0].title;
  List<LightScenario>? _scenarios;
  Map<String, dynamic> _ui = const {};
  Object? _error;
  int _round = 0;
  int _correct = 0;
  bool _roundDone = false;

  @override
  void initState() {
    super.initState();
    if (widget.source != null) {
      _apply(widget.source!);
    } else {
      loadPhysicsString(physicsData('ch04-straight-light-observation.json'))
          .then((s) {
            if (mounted) setState(() => _apply(s));
          })
          .catchError((Object e) {
            if (mounted) setState(() => _error = e);
          });
    }
  }

  void _apply(String source) {
    _scenarios = parseLightScenarios(source);
    _ui =
        (jsonDecode(source) as Map<String, dynamic>)['ui']
            as Map<String, dynamic>;
  }

  /// 页面固定文案来自关卡数据（PH-IN-24）。
  String _t(String key) => _ui[key] as String;

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      return Scaffold(
        appBar: AppBar(title: Text(_ttlName)),
        body: Center(child: Text(_ui['loadFailed'] as String? ?? '')),
      );
    }
    final list = _scenarios;
    if (list == null) {
      return Scaffold(
        appBar: AppBar(title: Text(_ttlName)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    if (_round >= list.length) {
      final stars = lightStars(_correct, list.length);
      return Scaffold(
        appBar: AppBar(title: Text('$_ttlName · ${_t('settleTitle')}')),
        body: Center(
          child: Text(
            _t('resultTemplate')
                .replaceAll('{correct}', '$_correct')
                .replaceAll('{total}', '${list.length}')
                .replaceAll('{stars}', '$stars'),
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
              child: Text(
                _round == list.length - 1 ? _t('finish') : _t('next'),
              ),
            ),
          ),
      ],
    );
  }
}
