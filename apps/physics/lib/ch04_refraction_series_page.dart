// 第四章「光的折射」观测关整关流程（PH-405）：先预测偏折方向，再拖拽拼光路，结算 2★。
import 'core/common_texts.dart';
import 'core/catalog.dart';
import 'core/physics_assets.dart';

import 'package:material_ui/material_ui.dart';
import 'package:shared/game_kit/engines.dart';
import 'package:shared/game_kit/game_kit.dart' show BuildResult;
import 'package:shared/widgets/widgets.dart';
import 'package:shared/feedback/feedback.dart' show FeedbackTargetKind;

import 'feedback_entry.dart';
import 'physics_settlement.dart';

import 'build_button_theme.dart';

import 'ch04_refraction_observation.dart';

class Ch04RefractionSeriesPage extends StatefulWidget {
  const Ch04RefractionSeriesPage({super.key, this.source, this.loader});

  /// 测试可直接注入 JSON 文本；为空则读取资源文件。
  final String? source;

  /// 测试可注入读取函数（用于模拟读取失败）；为空则读取资源文件。
  final Future<String> Function()? loader;

  @override
  State<Ch04RefractionSeriesPage> createState() =>
      _Ch04RefractionSeriesPageState();
}

class _Ch04RefractionSeriesPageState extends State<Ch04RefractionSeriesPage> {
  static String get _ttlName => PhysicsCatalog.current.unit(4).lessons[3].title;

  /// 数据读不到时取不到 texts，使用这条兜底提示。
  static String get _title => PhysicsCatalog.current.unit(4).lessons[3].title;
  RefractionData? _data;
  Object? _error;
  int _step = 0; // 0..predictions-1 预测；其后为拖拽；最后结算
  int? _picked;
  int _predOk = 0;
  int _built = 0;
  final List<bool> _results = [];
  DragBuildEngine? _engine;
  bool _buildDone = false;

  @override
  void initState() {
    super.initState();
    if (widget.source != null) {
      _data = parseRefractionData(widget.source!);
    } else {
      (widget.loader?.call() ??
              loadPhysicsString(
                physicsData('ch04-observation-refraction.json'),
              ))
          .then((s) {
            if (!mounted) return;
            try {
              setState(() => _data = parseRefractionData(s));
            } catch (e) {
              setState(() => _error = e);
            }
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
      return LessonScaffold(
        subject: 'physics',
        title: _title,
        phase: 1,
        onClose: () => Navigator.of(context).maybePop(),
        report: physicsReportButton(
          targetId: 'ch04_refraction_series',
          kind: FeedbackTargetKind.game,
          unit: 'u4',
        ),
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
        report: physicsReportButton(
          targetId: 'ch04_refraction_series',
          kind: FeedbackTargetKind.game,
          unit: 'u4',
        ),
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
    return LessonScaffold(
      subject: 'physics',
      title: d.text('settle', {'title': _ttlName}),
      phase: 1,
      onClose: () => Navigator.of(context).maybePop(),
      report: physicsReportButton(
        targetId: 'ch04_refraction_series',
        kind: FeedbackTargetKind.game,
        unit: 'u4',
      ),
      body: PhysicsSettlement(
        key: const Key('refr-series-result'),
        results: _results,
        summaryLine: d.text('result', {
          'predOk': _predOk,
          'predTotal': np,
          'built': _built,
          'buildTotal': nb,
          'stars': stars,
        }),
        learned: [
          for (final p in d.predictions)
            SettlementLearnedItem(
              title: p.q,
              explanation: d.bendOption(d.bendFor(p.from, p.to)),
            ),
        ],
        onNext: () => Navigator.of(context).maybePop(),
        onBackToLesson: () => Navigator.of(context).maybePop(),
      ),
    );
  }

  Widget _predictionView(RefractionData d, RefractionPrediction p) {
    return LessonScaffold(
      subject: 'physics',
      title: d.text('predictTitle', {
        'title': _ttlName,
        'n': _step + 1,
        'total': d.predictions.length,
      }),
      phase: 1,
      onClose: () => Navigator.of(context).maybePop(),
      report: physicsReportButton(
        targetId: 'ch04_refraction_series',
        kind: FeedbackTargetKind.game,
        unit: 'u4',
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(p.q),
          for (final (i, o) in p.options.indexed)
            LxButton.secondary(
              key: Key('refr-opt-$i'),
              onPressed: _picked != null
                  ? null
                  : () => setState(() {
                      _picked = i;
                      if (d.isPredictionCorrect(p, i)) _predOk++;
                      _results.add(d.isPredictionCorrect(p, i));
                    }),
              label: o,
            ),
          if (_picked != null) ...[
            Text(
              d.isPredictionCorrect(p, _picked!)
                  ? d.text('predictRight')
                  : d.text('predictWrong', {'from': p.from, 'to': p.to}),
            ),
            LxButton.primary(
              key: const Key('refr-next'),
              onPressed: () => setState(() {
                _step++;
                _picked = null;
              }),
              label: d.text('nextStep'),
            ),
          ],
        ],
      ),
    );
  }

  String? _buildMsg;

  String _wrongText(RefractionData d, RefractionBuild b, BuildResult r) {
    final wrong = [
      for (final sl in b.slots)
        if (r.perSlot?[sl.id] != true) sl,
    ];
    if (wrong.isEmpty) return d.text('buildWrongGeneric');
    final labels = wrong.map((x) => x.label).join(d.text('slotSep'));
    var msg = d.text('buildWrong', {'slots': labels});
    final placed = _engine?.placements['refracted'];
    if (wrong.any((x) => x.id == 'refracted') && placed != null) {
      final hint = b.parts.firstWhere((p) => p.id == placed).hint;
      if (hint != null) msg = '$msg$hint';
    }
    return msg;
  }

  Widget _buildView(RefractionData d, RefractionBuild b) {
    final idx = _step - d.predictions.length;
    return LessonScaffold(
      subject: 'physics',
      title: d.text('buildTitle', {
        'title': _ttlName,
        'n': idx + 1,
        'total': d.builds.length,
      }),
      phase: 1,
      onClose: () => Navigator.of(context).maybePop(),
      report: physicsReportButton(
        targetId: 'ch04_refraction_series',
        kind: FeedbackTargetKind.game,
        unit: 'u4',
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(b.story),
          Text(
            d.text('slots', {
              'slots': b.slots.map((s) => s.label).join(d.text('slotSep')),
            }),
          ),
          BuildButtonTheme(
            child: DragBuildView(
              engine: _engine!,
              onSubmitted: (r) {
                if (r.completed && !_buildDone) {
                  setState(() {
                    _buildDone = true;
                    _built++;
                    _results.add(true);
                  });
                } else {
                  setState(() => _buildMsg = _wrongText(d, b, r));
                }
              },
            ),
          ),
          if (_buildMsg != null && !_buildDone)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                _buildMsg!,
                key: const Key('refr-build-msg'),
                style: const TextStyle(color: Color(0xFFC62828)),
              ),
            ),
          if (_buildDone)
            LxButton.primary(
              key: const Key('refr-build-next'),
              onPressed: () => setState(() {
                _step++;
                _engine = null;
                _buildMsg = null;
              }),
              label: idx == d.builds.length - 1
                  ? d.text('toSettle')
                  : d.text('next'),
            ),
        ],
      ),
    );
  }
}
