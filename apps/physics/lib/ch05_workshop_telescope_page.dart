// 第五章工坊「制作望远镜」页面：搭建（DragBuildView）→ 预测物镜成像 → 调间距检验 → 归纳。
// 无计时、答错不扣经验；情境为界面模拟，不做真实器件操作指导。
import 'core/catalog.dart';

import 'package:material_ui/material_ui.dart';

import 'package:shared/game_kit/engines.dart';
import 'package:shared/game_kit/game_kit.dart';
import 'package:shared/widgets/drag_build_view.dart';
import 'package:shared/widgets/widgets.dart';
import 'package:shared/feedback/feedback.dart' show FeedbackTargetKind;

import 'feedback_entry.dart';

import 'build_button_theme.dart';

import 'ch05_workshop_telescope.dart';
import 'physics_settlement.dart';

class Ch05WorkshopTelescopePage extends StatefulWidget {
  const Ch05WorkshopTelescopePage({super.key, required this.data});

  final TelescopeData data;

  @override
  State<Ch05WorkshopTelescopePage> createState() =>
      _Ch05WorkshopTelescopePageState();
}

class _Ch05WorkshopTelescopePageState extends State<Ch05WorkshopTelescopePage> {
  late final DragBuildEngine _engine;
  bool _built = false;
  int? _predict;
  bool _predictSubmitted = false;
  int? _gap;
  int? _summary;
  int _attempt = 0;

  TelescopeData get _d => widget.data;

  @override
  void initState() {
    super.initState();
    _engine = DragBuildEngine()..start(_d.toConfig(onAnswer: (_) {}));
  }

  @override
  void dispose() {
    _engine.dispose();
    super.dispose();
  }

  int get _objFocal => _d.part(_engine.placements['objective']!).focal!;
  int get _eyeFocal => _d.part(_engine.placements['eyepiece']!).focal!;

  void _onBuilt(BuildResult r) {
    _attempt++;
    if (r.completed) {
      setState(() {
        _built = true;
        _buildMsg = null;
      });
      return;
    }
    final pl = _engine.placements;
    final o = pl['objective'] == null ? null : _d.part(pl['objective']!);
    final e = pl['eyepiece'] == null ? null : _d.part(pl['eyepiece']!);
    String msg;
    if (o == null || e == null) {
      msg = _d.text('buildNeedBoth');
    } else if (o.kind != 'convex' || e.kind != 'convex') {
      msg = _d.text('buildNeedConvex');
    } else {
      msg = _d.text('buildNeedBigger');
    }
    setState(() => _buildMsg = msg);
  }

  String? _buildMsg;

  @override
  Widget build(BuildContext context) {
    return LessonScaffold(
      subject: 'physics',
      title:
          '${PhysicsCatalog.current.unit(5).chapterLabel} ${_d.text('workshopTitle', {'title': _d.title})}',
      phase: 1,
      onClose: () => Navigator.of(context).maybePop(),
      report: physicsReportButton(
        targetId: 'ch05_workshop_telescope',
        kind: FeedbackTargetKind.game,
        unit: 'u5',
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(_d.text('intro')),
          const SizedBox(height: 8),
          if (_built)
            Text(_d.text('builtNote'))
          else
            BuildButtonTheme(
              child: DragBuildView(engine: _engine, onSubmitted: _onBuilt),
            ),
          if (!_built && _buildMsg != null)
            Text(
              _buildMsg!,
              key: const Key('w5-build-msg'),
              style: const TextStyle(color: Color(0xFFC62828)),
            ),
          if (!_built) Text(_d.text('buildHint')),
          if (_built) ..._predictSection(),
          if (_built && _predictSubmitted) ..._testSection(),
          if (_gap != null) ..._summarySection(),
          const SizedBox(height: 12),
          Text(_d.safetyTip),
        ],
      ),
    );
  }

  List<Widget> _predictSection() {
    final r = objectiveImage(_d, _objFocal);
    final ok = _predict != null && predictionMatches(_predict!, r);
    return [
      const Divider(),
      Text(
        _d.text('predictPrompt', {
          'object': _d.objectName,
          'distance': _d.objectDistance,
          'focal': _objFocal,
        }),
      ),
      for (var i = 0; i < _d.predictOptions.length; i++)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: ChoiceTile(
            key: ValueKey('predict-$i'),
            subject: 'physics',
            label: _d.predictOptions[i],
            state: _predict == i ? ChoiceState.selected : ChoiceState.normal,
            onTap: _predictSubmitted
                ? null
                : () => setState(() => _predict = i),
          ),
        ),
      if (!_predictSubmitted)
        LxButton.primary(
          onPressed: _predict == null
              ? null
              : () => setState(() => _predictSubmitted = true),
          label: _d.text('submitPredict'),
        )
      else
        Text(
          ok
              ? _d.text('predictRight', {'result': _d.describe(r)})
              : _d.text('predictWrong', {'result': _d.describe(r)}),
        ),
    ];
  }

  List<Widget> _testSection() {
    return [
      const Divider(),
      Text(_d.text('testPrompt', {'object': _d.objectName})),
      Wrap(
        spacing: 8,
        children: [
          for (final o in _d.gapOffsets)
            SizedBox(
              width: 120,
              child: ChoiceTile(
                key: ValueKey('gap-$o'),
                subject: 'physics',
                label: _d.text('gapChip', {
                  'gap': gapCm(_objFocal, _eyeFocal, o),
                }),
                state: _gap == o ? ChoiceState.selected : ChoiceState.normal,
                onTap: () => setState(() => _gap = o),
              ),
            ),
        ],
      ),
      if (_gap != null)
        Text(
          '${_d.text('gapResult', {'gap': gapCm(_objFocal, _eyeFocal, _gap!), 'quality': gapText(_d, gapQuality(_gap!))})}'
          '${_gap == 0 ? _d.text('gapBest') : ''}',
        ),
    ];
  }

  List<Widget> _summarySection() {
    return [
      const Divider(),
      Text(_d.summaryQuestion),
      for (var i = 0; i < _d.summaryOptions.length; i++)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: ChoiceTile(
            key: ValueKey('summary-$i'),
            subject: 'physics',
            label: _d.summaryOptions[i],
            state: _summary == i ? ChoiceState.selected : ChoiceState.normal,
            onTap: () => setState(() => _summary = i),
          ),
        ),
      if (_summary != null)
        Text(
          _summary == _d.summaryAnswer
              ? _d.text('summaryRight')
              : _d.text('summaryWrong'),
        ),
      if (_summary == _d.summaryAnswer) _starsText(),
    ];
  }

  Widget _starsText() {
    final r = objectiveImage(_d, _objFocal);
    final ok = _predict != null && predictionMatches(_predict!, r);
    return Ch05WorkshopDoneView(data: _d, predictionOk: ok, attempt: _attempt);
  }
}

/// 工坊结算：换成统一结算页（PH-IN-83）。
class Ch05WorkshopDoneView extends StatelessWidget {
  const Ch05WorkshopDoneView({
    super.key,
    required this.data,
    required this.predictionOk,
    required this.attempt,
  });

  final TelescopeData data;
  final bool predictionOk;
  final int attempt;

  @override
  Widget build(BuildContext context) {
    final d = data;
    final stars = telescopeStars(attempt: attempt, predictionOk: predictionOk);
    return PhysicsSettlement(
      key: const Key('w5-settlement'),
      results: [predictionOk, attempt <= 2],
      summaryLine: d.text('doneStars', {
        'stars': stars,
        'attempt': attempt,
        'predict': d.text(predictionOk ? 'predictOk' : 'predictOff'),
      }),
      learned: [
        SettlementLearnedItem(
          title: d.summaryQuestion,
          explanation: d.text('summaryRight'),
        ),
      ],
      onBackToLesson: () => Navigator.of(context).maybePop(),
    );
  }
}
