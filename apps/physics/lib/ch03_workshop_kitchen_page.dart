// 第三章工坊「厨房中的物态变化」页面（PH-W3，只做界面模拟）：情境 → 排序 → 设计 → 预测 → 检验 → 总结。
// 失败可撤回、清空、再挑战，不扣经验；无计时；预测提交后不可更改；不出现可模仿的真实操作步骤。
import 'core/physics_assets.dart';
import 'package:material_ui/material_ui.dart';

import 'core/catalog.dart';
import 'package:shared/game_kit/engines.dart';
import 'package:shared/game_kit/game_kit.dart';
import 'package:shared/widgets/widgets.dart';

import 'ch03_workshop_kitchen.dart';

class Ch03WorkshopKitchenPage extends StatefulWidget {
  const Ch03WorkshopKitchenPage({super.key, this.source, this.onAnswer});

  /// 测试可直接注入 JSON 文本；为空则读取资源文件。
  final String? source;
  final AnswerReporter? onAnswer;

  @override
  State<Ch03WorkshopKitchenPage> createState() =>
      _Ch03WorkshopKitchenPageState();
}

enum _Phase { intro, sort, build, predict, test, summary, done }

class _Ch03WorkshopKitchenPageState extends State<Ch03WorkshopKitchenPage> {
  static String get _title => '${PhysicsCatalog.current.unit(3).title} · 工坊：厨房中的物态变化';
  KitchenData? _data;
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
      _data = parseKitchenData(widget.source!);
    } else {
      loadPhysicsString(physicsData('ch03-workshop-kitchen.json'))
          .then((s) {
            if (mounted) setState(() => _data = parseKitchenData(s));
          })
          .catchError((Object e) {
            if (mounted) setState(() => _error = e);
          });
    }
  }

  void _toSort(KitchenData d) {
    _sort = SortEngine()
      ..start(
        d.sort((a) => widget.onAnswer?.call(a), (r) {
          if (r.completed) _phase = _Phase.build;
        }),
      );
    setState(() => _phase = _Phase.sort);
  }

  void _toBuild(KitchenData d) {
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
          const Text('情境：一锅冰块煮成热汤，盖上锅盖。这里只做界面模拟，请先理清物态变化，再为这锅汤选方案。'),
          for (final a in d.analysis) Text('· $a'),
          ElevatedButton(
            key: const Key('w3-start'),
            onPressed: () => _toSort(d),
            child: const Text('开始'),
          ),
        ]);
      case _Phase.sort:
        c.addAll([
          const Text('观察：把这锅汤里发生的变化按先后排好顺序，点「检查」。'),
          SortOrderView(
            key: const Key('w3-sort'),
            engine: _sort!,
            onSubmitted: (r) {
              if (r.completed) _toBuild(d);
            },
          ),
        ]);
      case _Phase.build:
        c.addAll([
          const Text('设计：为火力、锅盖、食材处理各选一个做法，点「检查」。可撤回、清空，不扣经验，无时间限制。'),
          DragBuildView(
            key: const Key('w3-build'),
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
              key: Key('w3-pred-$id'),
              onPressed: _predicted != null
                  ? null
                  : () => setState(() => _predicted = id),
              child: Text(label),
            ),
          if (_predicted != null)
            ElevatedButton(
              key: const Key('w3-to-test'),
              onPressed: () => setState(() => _phase = _Phase.test),
              child: const Text('开始检验'),
            ),
        ]);
      case _Phase.test:
        final pl = _build!.placements;
        final ok = _predicted == d.timeChange(pl);
        c.addAll([
          Text(
            '检验：示意煮开时间约 ${d.boilMinutes(pl)} 分钟'
            '（常规做法 $kitchenBaseMinutes 分钟，示意值）',
            key: const Key('w3-time'),
          ),
          for (final line in d.explain(pl)) Text(line),
          Text(
            ok ? '预测与检验一致。' : '预测与检验不一致。${d.prediction.why}',
            key: const Key('w3-pred-result'),
          ),
          ElevatedButton(
            key: const Key('w3-to-summary'),
            onPressed: () => setState(() => _phase = _Phase.summary),
            child: const Text('下一步：总结'),
          ),
        ]);
      case _Phase.summary:
        final s = d.summary;
        c.addAll([
          Text('总结：${s.q}'),
          for (var i = 0; i < s.options.length; i++)
            OutlinedButton(
              key: Key('w3-sum-$i'),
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
              key: const Key('w3-finish'),
              onPressed: () => setState(() => _phase = _Phase.done),
              child: const Text('完成'),
            ),
          ],
        ]);
      case _Phase.done:
        final predOk = _predicted == d.timeChange(_build!.placements);
        final stars = KitchenData.stars(
          attempt: _attempt,
          predictionOk: predOk,
        );
        c.addAll([
          const Text('工坊完成！'),
          Text(
            '本关 $stars★（设计第 $_attempt 次通过，预测${predOk ? '正确' : '有偏差'}）。',
            key: const Key('w3-stars'),
          ),
          const Text('本关收获：熔化、汽化吸热，液化、凝固放热；水沸腾后温度不再升高，盖上锅盖能减少热量散失。'),
        ]);
    }
    return Scaffold(
      appBar: AppBar(title: Text(_title)),
      body: ListView(padding: const EdgeInsets.all(16), children: c),
    );
  }
}
