// 第二章工坊「隔音房间模型」页面（PH-W2）：情境 → 设计 → 预测 → 检验 → 总结。
// 失败可撤回、清空、再挑战，不扣经验；无计时；预测提交后不可更改。
import 'core/physics_assets.dart';
import 'package:material_ui/material_ui.dart';

import 'core/catalog.dart';
import 'package:shared/game_kit/engines.dart';
import 'package:shared/game_kit/game_kit.dart';
import 'package:shared/widgets/widgets.dart';

import 'ch02_workshop_soundproof.dart';

class Ch02WorkshopSoundproofPage extends StatefulWidget {
  const Ch02WorkshopSoundproofPage({super.key, this.source, this.onAnswer});

  /// 测试可直接注入 JSON 文本；为空则读取资源文件。
  final String? source;
  final AnswerReporter? onAnswer;

  @override
  State<Ch02WorkshopSoundproofPage> createState() =>
      _Ch02WorkshopSoundproofPageState();
}

enum _Phase { intro, build, predict, test, sort, summary, done }

class _Ch02WorkshopSoundproofPageState
    extends State<Ch02WorkshopSoundproofPage> {
  static String get _title => '${PhysicsCatalog.current.unit(2).title} · 工坊：隔音房间模型';
  SoundproofData? _data;
  Object? _error;
  _Phase _phase = _Phase.intro;
  DragBuildEngine? _build;
  SortEngine? _sort;
  int _attempt = 0;
  String? _predicted;
  int? _summaryPick;
  bool _summaryOk = false;

  @override
  void initState() {
    super.initState();
    if (widget.source != null) {
      _data = parseSoundproofData(widget.source!);
    } else {
      loadPhysicsString(physicsData('ch02-workshop-soundproof.json'))
          .then((s) {
            if (mounted) setState(() => _data = parseSoundproofData(s));
          })
          .catchError((Object e) {
            if (mounted) setState(() => _error = e);
          });
    }
  }

  void _toBuild(SoundproofData d) {
    _build = DragBuildEngine()
      ..start(
        d.buildConfig(
          onAnswer: (a) => widget.onAnswer?.call(a),
          onResult: (r) {
            _attempt = r.attempt;
            if (r.completed) _phase = _Phase.predict;
          },
        ),
      );
    setState(() => _phase = _Phase.build);
  }

  void _toSort(SoundproofData d) {
    _sort = SortEngine()
      ..start(
        d.sort((a) => widget.onAnswer?.call(a), (r) {
          if (r.completed) _phase = _Phase.summary;
        }),
      );
    setState(() => _phase = _Phase.sort);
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
    final c = <Widget>[];
    switch (_phase) {
      case _Phase.intro:
        c.addAll([
          const Text('情境：房间外有吵闹的音乐，请为房间选材料，让它安静下来。'),
          for (final a in d.analysis) Text('· $a'),
          ElevatedButton(
            key: const Key('w2-start'),
            onPressed: () => _toBuild(d),
            child: const Text('开始设计'),
          ),
          TextButton(
            key: const Key('w2-skip'),
            onPressed: () => _toBuild(d),
            child: const Text('跳过分析'),
          ),
        ]);
      case _Phase.build:
        c.addAll([
          const Text('设计：把材料放进外墙、门、窗、地面、内壁，点「检查」。可撤回、清空，不扣经验，无时间限制。'),
          DragBuildView(
            key: const Key('w2-build'),
            engine: _build!,
            onSubmitted: (_) => setState(() {}),
          ),
        ]);
      case _Phase.predict:
        final p = d.prediction;
        c.addAll([
          Text('预测：${p.q}（提交后不可更改）'),
          for (final (id, label) in p.options)
            OutlinedButton(
              key: Key('w2-pred-$id'),
              onPressed: _predicted != null
                  ? null
                  : () => setState(() => _predicted = id),
              child: Text(label),
            ),
          if (_predicted != null)
            ElevatedButton(
              key: const Key('w2-to-test'),
              onPressed: () => setState(() => _phase = _Phase.test),
              child: const Text('开始检验'),
            ),
        ]);
      case _Phase.test:
        final pl = _build!.placements;
        final ok = _predicted == d.weakest(pl);
        c.addAll([
          Text(
            '检验：房间噪声档位——${noiseLabels[d.noiseLevel(pl)]}',
            key: const Key('w2-noise'),
          ),
          for (final line in d.explain(pl)) Text(line),
          Text(
            ok ? '预测与检验一致。' : '预测与检验不一致。${d.prediction.why}',
            key: const Key('w2-pred-result'),
          ),
          ElevatedButton(
            key: const Key('w2-to-sort'),
            onPressed: () => _toSort(d),
            child: const Text('下一步：总结'),
          ),
        ]);
      case _Phase.sort:
        c.addAll([
          const Text('总结 1：把声音传播路径排好顺序，点「检查」。'),
          SortOrderView(
            key: const Key('w2-sort'),
            engine: _sort!,
            onSubmitted: (r) {
              if (r.completed) setState(() {});
            },
          ),
        ]);
      case _Phase.summary:
        final s = d.summary;
        c.addAll([
          Text('总结 2：${s.q}'),
          for (var i = 0; i < s.options.length; i++)
            OutlinedButton(
              key: Key('w2-sum-$i'),
              onPressed: _summaryOk
                  ? null
                  : () => setState(() {
                      _summaryPick = i;
                      _summaryOk = i == s.answer;
                    }),
              child: Text(s.options[i]),
            ),
          if (_summaryPick != null && !_summaryOk) const Text('再想想，不扣经验。'),
          if (_summaryOk) ...[
            Text(s.why),
            ElevatedButton(
              key: const Key('w2-finish'),
              onPressed: () => setState(() => _phase = _Phase.done),
              child: const Text('完成'),
            ),
          ],
        ]);
      case _Phase.done:
        final predOk = _predicted == d.weakest(_build!.placements);
        final stars = SoundproofData.stars(
          attempt: _attempt,
          predictionOk: predOk,
        );
        c.addAll([
          const Text('工坊完成！'),
          Text(
            '本关 $stars★（设计第 $_attempt 次通过，预测${predOk ? '正确' : '有偏差'}）。',
            key: const Key('w2-stars'),
          ),
          const Text('本关收获：噪声可在声源处、传播途中、人耳处减弱；厚实、松软多孔的材料隔声吸声更好。'),
        ]);
    }
    return Scaffold(
      appBar: AppBar(title: Text(_title)),
      body: ListView(padding: const EdgeInsets.all(16), children: c),
    );
  }
}
