// 第六章「测量液体和固体的密度」观测关整关流程（PH-603）：
// 先做预测小题（提交后不可更改），再逐题排序测量步骤，全对后对照读数，最后结算。
// 答错不扣经验，无计时。
import 'core/common_texts.dart';
import 'core/physics_assets.dart';

import 'package:material_ui/material_ui.dart';

import 'core/catalog.dart';

import 'package:shared/game_kit/engines.dart';
import 'package:shared/game_kit/game_kit.dart';
import 'package:shared/widgets/widgets.dart';
import 'package:shared/feedback/feedback.dart' show FeedbackTargetKind;

import 'feedback_entry.dart';
import 'physics_settlement.dart';

import 'ch06_density_observation.dart';

class Ch06DensityObservationPage extends StatefulWidget {
  const Ch06DensityObservationPage({super.key, this.source, this.onAnswer});

  /// 测试可直接注入 JSON 文本；为空则读取资源文件。
  final String? source;

  /// 每次提交排序后上报（GameAnswer，itemId 为题目 id）。
  final AnswerReporter? onAnswer;

  @override
  State<Ch06DensityObservationPage> createState() =>
      _Ch06DensityObservationPageState();
}

class _Ch06DensityObservationPageState
    extends State<Ch06DensityObservationPage> {
  String get _title => _data == null
      ? PhysicsCatalog.current.unit(6).title
      : _data!.text('pageTitle');
  DensityData? _data;
  Object? _error;
  int _step = 0; // 0..predictions-1 预测；其后每题一个排序步骤；最后结算
  int? _picked;
  final List<bool> _predResults = [];
  SortEngine? _engine;
  bool _sortDone = false;

  @override
  void initState() {
    super.initState();
    if (widget.source != null) {
      _data = parseDensityData(widget.source!);
    } else {
      loadPhysicsString(physicsData('ch06-observation-density.json'))
          .then((s) {
            if (mounted) setState(() => _data = parseDensityData(s));
          })
          .catchError((Object e) {
            if (mounted) setState(() => _error = e);
          });
    }
  }

  void _startSort(DensitySort s) {
    final e = SortEngine();
    e.start(
      s.toConfig(
        onAnswer: (a) => widget.onAnswer?.call(a),
        onResult: (r) {
          if (r.completed) _sortDone = true;
        },
      ),
    );
    _engine = e;
    _sortDone = false;
  }

  void _next(DensityData d) {
    setState(() {
      _step++;
      _picked = null;
      _engine = null;
      _sortDone = false;
    });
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
    final np = d.predictions.length;
    final children = <Widget>[];
    if (_step < np) {
      final p = d.predictions[_step];
      children.addAll([
        Text(d.text('predPrompt', {'n': _step + 1, 'total': np, 'q': p.q})),
        for (var i = 0; i < p.options.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: ChoiceTile(
              key: Key('dens-opt-$i'),
              subject: 'physics',
              label: p.options[i],
              state: i == _picked ? ChoiceState.selected : ChoiceState.normal,
              onTap: _picked != null ? null : () => setState(() => _picked = i),
            ),
          ),
        if (_picked != null) ...[
          Text(
            p.isCorrect(_picked!)
                ? d.text('predRight')
                : d.text('predWrong', {'answer': p.options[p.answer]}),
          ),
          LxButton.primary(
            key: const Key('dens-pred-next'),
            onPressed: () {
              _predResults.add(p.isCorrect(_picked!));
              _next(d);
            },
            label: d.text('next'),
          ),
        ],
      ]);
    } else if (_step < np + d.sorts.length) {
      final s = d.sorts[_step - np];
      if (_engine == null) _startSort(s);
      children.addAll([
        Text(
          d.text('sortPrompt', {
            'n': _step - np + 1,
            'total': d.sorts.length,
            'stars': '★' * s.stars,
            'story': s.story,
          }),
        ),
        Text(d.text('sortHint')),
        SortOrderView(
          key: ValueKey('dens-sort-${s.id}'),
          engine: _engine!,
          onSubmitted: (r) {
            if (r.completed) setState(() {});
          },
        ),
        if (_sortDone) ...[
          const SizedBox(height: 8),
          Text(
            d.text('conclusion', {'text': densityConclusion(s, d)}),
            key: const Key('dens-conclusion'),
          ),
          LxButton.primary(
            key: const Key('dens-sort-next'),
            onPressed: () => _next(d),
            label: d.text('continue'),
          ),
        ],
      ]);
    } else {
      children.add(
        PhysicsSettlement(
          key: const Key('ch6d-settlement'),
          results: _predResults,
          summaryLine: d.text('doneScore', {
            'ok': _predResults.where((r) => r).length,
            'total': np,
            'sorts': d.sorts.length,
          }),
          learned: [
            SettlementLearnedItem(
              title: d.text('doneTitle'),
              explanation: d.text('takeaway'),
            ),
          ],
          onNext: () => Navigator.of(context).maybePop(),
          onBackToLesson: () => Navigator.of(context).maybePop(),
        ),
      );
    }
    return LessonScaffold(
      subject: 'physics',
      title: _title,
      phase: 1,
      onClose: () => Navigator.of(context).maybePop(),
      report: physicsReportButton(
        targetId: 'ch06_density_observation',
        kind: FeedbackTargetKind.game,
        unit: 'u6',
      ),
      body: ListView(padding: const EdgeInsets.all(16), children: children),
    );
  }
}
