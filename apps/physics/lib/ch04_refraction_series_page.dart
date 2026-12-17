// 第四章「光的折射」观测关整关流程（PH-405）：先预测偏折方向，再拖拽拼光路，结算 2★。
import 'core/catalog.dart';
import 'core/physics_assets.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/game_kit/engines.dart';
import 'package:shared/widgets/widgets.dart';

import 'ch04_refraction_observation.dart';

class Ch04RefractionSeriesPage extends StatefulWidget {
  const Ch04RefractionSeriesPage({super.key, this.source});

  /// 测试可直接注入 JSON 文本；为空则读取资源文件。
  final String? source;

  @override
  State<Ch04RefractionSeriesPage> createState() =>
      _Ch04RefractionSeriesPageState();
}

class _Ch04RefractionSeriesPageState extends State<Ch04RefractionSeriesPage> {
  static String get _ttlName => PhysicsCatalog.current.unit(4).lessons[3].title;
  static String get _title => PhysicsCatalog.current.unit(4).lessons[3].title;
  RefractionData? _data;
  Object? _error;
  int _step = 0; // 0..predictions-1 预测；其后为拖拽；最后结算
  int? _picked;
  int _predOk = 0;
  int _built = 0;
  DragBuildEngine? _engine;
  bool _buildDone = false;

  @override
  void initState() {
    super.initState();
    if (widget.source != null) {
      _data = parseRefractionData(widget.source!);
    } else {
      loadPhysicsString(physicsData('ch04-observation-refraction.json'))
          .then((s) {
            if (mounted) setState(() => _data = parseRefractionData(s));
          })
          .catchError((Object e) {
            if (mounted) setState(() => _error = e);
          });
    }
  }

  void _startBuild(RefractionData d, RefractionBuild b) {
    final e = DragBuildEngine();
    e.start(buildRefractionConfig(d, b, onAnswer: (_) {}));
    _engine = e;
    _buildDone = false;
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      return Scaffold(
        appBar: AppBar(title: Text(_title)),
        body: const Center(child: Text('关卡数据读取失败，请稍后再试。')),
      );
    }
    final d = _data;
    if (d == null) {
      return Scaffold(
        appBar: AppBar(title: Text(_title)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    final np = d.predictions.length;
    final nb = d.builds.length;
    if (_step < np) return _predictionView(d, d.predictions[_step]);
    if (_step < np + nb) {
      final b = d.builds[_step - np];
      if (_engine == null) _startBuild(d, b);
      return _buildView(d, b);
    }
    final stars = refractionStars(_predOk, np, _built, nb);
    return Scaffold(
      appBar: AppBar(title: Text('$_ttlName · 结算')),
      body: Center(
        child: Text(
          '预测答对 $_predOk / $np，光路完成 $_built / $nb，获得 $stars★',
          key: const Key('refr-series-result'),
        ),
      ),
    );
  }

  Widget _predictionView(RefractionData d, RefractionPrediction p) {
    return Scaffold(
      appBar: AppBar(title: Text('$_ttlName · 先预测 ${_step + 1}/${d.predictions.length}')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(p.q),
          for (final (i, o) in p.options.indexed)
            OutlinedButton(
              key: Key('refr-opt-$i'),
              onPressed: _picked != null
                  ? null
                  : () => setState(() {
                      _picked = i;
                      if (d.isPredictionCorrect(p, i)) _predOk++;
                    }),
              child: Text(o),
            ),
          if (_picked != null) ...[
            Text(
              d.isPredictionCorrect(p, _picked!)
                  ? '预测正确。光进入折射率更大的介质，向法线偏折。'
                  : '预测与规律不一致。光从${p.from}进入${p.to}，向法线偏折。',
            ),
            ElevatedButton(
              key: const Key('refr-next'),
              onPressed: () => setState(() {
                _step++;
                _picked = null;
              }),
              child: const Text('下一步'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildView(RefractionData d, RefractionBuild b) {
    final idx = _step - d.predictions.length;
    return Scaffold(
      appBar: AppBar(title: Text('$_ttlName · 拖拽光路 ${idx + 1}/${d.builds.length}')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(b.story),
          Text('槽位：${b.slots.map((s) => s.label).join('、')}'),
          DragBuildView(
            engine: _engine!,
            onSubmitted: (r) {
              if (r.completed && !_buildDone) {
                setState(() {
                  _buildDone = true;
                  _built++;
                });
              } else {
                setState(() {});
              }
            },
          ),
          if (_buildDone)
            ElevatedButton(
              key: const Key('refr-build-next'),
              onPressed: () => setState(() {
                _step++;
                _engine = null;
              }),
              child: Text(idx == d.builds.length - 1 ? '结算' : '下一题'),
            ),
        ],
      ),
    );
  }
}
