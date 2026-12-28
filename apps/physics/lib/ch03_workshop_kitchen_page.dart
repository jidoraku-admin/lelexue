// 第三章工坊「厨房中的物态变化」页面（PH-W3，只做界面模拟）：情境 → 排序 → 设计 → 预测 → 检验 → 总结。
// 失败可撤回、清空、再挑战，不扣经验；无计时；预测提交后不可更改；不出现可模仿的真实操作步骤。
import 'core/common_texts.dart';
import 'core/physics_assets.dart';

import 'package:material_ui/material_ui.dart';

import 'core/catalog.dart';

import 'package:shared/game_kit/engines.dart';
import 'package:shared/game_kit/game_kit.dart';
import 'package:shared/widgets/widgets.dart';
import 'package:shared/feedback/feedback.dart' show FeedbackTargetKind;

import 'feedback_entry.dart';

import 'build_button_theme.dart';

import 'ch03_workshop_kitchen.dart';
import 'physics_settlement.dart';
import 'hub_texts.dart';

class Ch03WorkshopKitchenPage extends StatefulWidget {
  const Ch03WorkshopKitchenPage({
    super.key,
    this.source,
    this.onAnswer,
    this.startAtSummary = false,
  });

  /// 仅测试用：直接进入总结步骤（拖拽步骤另有测试覆盖）。
  final bool startAtSummary;

  /// 测试可直接注入 JSON 文本；为空则读取资源文件。
  final String? source;
  final AnswerReporter? onAnswer;

  @override
  State<Ch03WorkshopKitchenPage> createState() =>
      _Ch03WorkshopKitchenPageState();
}

enum _Phase { intro, sort, build, predict, test, summary, done }

/// 工坊结算：换成统一结算页（PH-IN-83）。
class Ch03WorkshopDoneView extends StatelessWidget {
  const Ch03WorkshopDoneView({
    super.key,
    required this.data,
    required this.predictionOk,
    required this.attempt,
  });

  final KitchenData data;
  final bool predictionOk;
  final int attempt;

  @override
  Widget build(BuildContext context) {
    final d = data;
    final stars = KitchenData.stars(
      attempt: attempt,
      predictionOk: predictionOk,
    );
    return PhysicsSettlement(
      key: const Key('w3-settlement'),
      results: [predictionOk, attempt <= 2],
      summaryLine: d.text('doneStars', {
        'stars': stars,
        'attempt': attempt,
        'result': d.text(predictionOk ? 'doneOk' : 'doneOff'),
      }),
      learned: [
        SettlementLearnedItem(
          title: d.text('doneTitle'),
          explanation: d.text('takeaway'),
        ),
      ],
      onBackToLesson: () => Navigator.of(context).maybePop(),
    );
  }
}

class _Ch03WorkshopKitchenPageState extends State<Ch03WorkshopKitchenPage> {
  String get _title => _data == null
      ? PhysicsCatalog.current.unit(3).title
      : _data!.text('workshopTitle');
  KitchenData? _data;
  Object? _error;
  late _Phase _phase = widget.startAtSummary ? _Phase.summary : _Phase.intro;
  DragBuildEngine? _build;
  SortEngine? _sort;
  int _attempt = 0;
  String? _predicted;
  int? _summaryPick;
  bool _summaryOk = false;
  // 总结题序号：0 为锅盖水珠，之后依次是 summaryMore（PH-IN-165）。
  int _sumStep = 0;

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
      return LessonScaffold(
        subject: 'physics',
        title: _title,
        phase: 1,
        onClose: () => Navigator.of(context).maybePop(),
        body: const Center(child: LevelLoadFailedText()),
      );
    }
    final d = _data;
    if (d == null) {
      return LessonScaffold(
        subject: 'physics',
        title: _title,
        phase: 1,
        onClose: () => Navigator.of(context).maybePop(),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    final c = <Widget>[];
    switch (_phase) {
      case _Phase.intro:
        c.addAll([
          Text(d.text('intro')),
          for (final a in d.analysis) Text('$hubBullet$a'),
          LxButton.primary(
            key: const Key('w3-start'),
            onPressed: () => _toSort(d),
            label: d.text('start'),
          ),
        ]);
      case _Phase.sort:
        c.addAll([
          Text(d.text('sortPrompt')),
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
          Text(d.text('buildPrompt')),
          BuildButtonTheme(
            child: DragBuildView(
              key: const Key('w3-build'),
              engine: _build!,
              onSubmitted: (_) => setState(() {}),
            ),
          ),
        ]);
      case _Phase.predict:
        final p = d.prediction;
        c.addAll([
          Text(d.text('predictPrompt', {'q': p.q})),
          for (final (id, label) in p.options)
            LxButton.secondary(
              key: Key('w3-pred-$id'),
              onPressed: _predicted != null
                  ? null
                  : () => setState(() => _predicted = id),
              label: label,
            ),
          if (_predicted != null)
            LxButton.primary(
              key: const Key('w3-to-test'),
              onPressed: () => setState(() => _phase = _Phase.test),
              label: d.text('toTest'),
            ),
        ]);
      case _Phase.test:
        final pl = _build!.placements;
        final ok = _predicted == d.timeChange(pl);
        c.addAll([
          Text(
            d.text('testTime', {
              'minutes': d.boilMinutes(pl),
              'base': kitchenBaseMinutes,
            }),
            key: const Key('w3-time'),
          ),
          for (final line in d.explain(pl)) Text(line),
          Text(
            ok
                ? d.text('predRight')
                : d.text('predWrong', {'why': d.prediction.why}),
            key: const Key('w3-pred-result'),
          ),
          LxButton.primary(
            key: const Key('w3-to-summary'),
            onPressed: () => setState(() => _phase = _Phase.summary),
            label: d.text('toSummary'),
          ),
        ]);
      case _Phase.summary:
        final all = [d.summary, ...d.summaryMore];
        final s = all[_sumStep];
        final last = _sumStep == all.length - 1;
        c.addAll([
          Text(d.text('summaryPrompt', {'q': s.q})),
          for (var i = 0; i < s.options.length; i++)
            LxButton.secondary(
              key: Key(_sumStep == 0 ? 'w3-sum-$i' : 'w3-sum$_sumStep-$i'),
              onPressed: _summaryOk
                  ? null
                  : () => setState(() {
                      _summaryPick = i;
                      _summaryOk = i == s.answer;
                    }),
              label: s.options[i],
            ),
          if (_summaryPick != null && !_summaryOk) Text(d.text('summaryRetry')),
          if (_summaryOk) ...[
            Text(s.why),
            LxButton.primary(
              key: Key(last ? 'w3-finish' : 'w3-sum-next'),
              onPressed: () => setState(() {
                if (last) {
                  _phase = _Phase.done;
                } else {
                  _sumStep++;
                  _summaryPick = null;
                  _summaryOk = false;
                }
              }),
              label: d.text(last ? 'finish' : 'summaryNext'),
            ),
          ],
        ]);
      case _Phase.done:
        final predOk = _predicted == d.timeChange(_build?.placements ?? const {});
        c.add(
          Ch03WorkshopDoneView(
            data: d,
            predictionOk: predOk,
            attempt: _attempt,
          ),
        );
    }
    return LessonScaffold(
      subject: 'physics',
      title: _title,
      phase: 1,
      onClose: () => Navigator.of(context).maybePop(),
      report: physicsReportButton(
        targetId: 'ch03_workshop_kitchen',
        kind: FeedbackTargetKind.game,
        unit: 'u3',
      ),
      body: ListView(padding: const EdgeInsets.all(16), children: c),
    );
  }
}
