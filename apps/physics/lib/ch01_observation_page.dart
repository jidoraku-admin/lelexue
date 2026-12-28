// 第一章第 4 节观测关页面（PH-111-a）：先预测，再调节档位，对照时间与平均速度。
// 模拟部分（PH-111-b）经 S-12 封装接入，见 ch01_observation_sim.dart；点击才播放，无闪烁（决定 0043）。
import 'package:material_ui/material_ui.dart';

import 'core/catalog.dart';

import 'package:shared/animation/animation.dart';
import 'package:shared/widgets/widgets.dart';

import 'ch01_observation.dart';
import 'physics_settlement.dart';
import 'feedback_entry.dart';
import 'package:shared/feedback/feedback.dart' show FeedbackTargetKind;
import 'ch01_observation_sim.dart';

class Ch01ObservationPage extends StatefulWidget {
  Ch01ObservationPage({
    super.key,
    required this.scenario,
    required this.ui,
    AnimationService? animationService,
    this.embedded = false,
  }) : animationService = animationService ?? buildPhysicsAnimationService();

  final ObservationScenario scenario;

  /// 页面固定文案，来自 ch01_observation.json 的 ui 块（PH-IN-24）。
  final Map<String, dynamic> ui;

  /// 只读嵌入模式（PH-IN-15）：用作学习屏，不带 Scaffold，不产生掌握事件。
  final bool embedded;

  /// 动画封装（S-12）；默认只登记键，无引擎时自动回退 widget（PH-111-b）。
  final AnimationService animationService;

  @override
  State<Ch01ObservationPage> createState() => _Ch01ObservationPageState();
}

class _Ch01ObservationPageState extends State<Ch01ObservationPage> {
  SpeedTrend? _prediction;
  int _index = 0;
  final Set<int> _seen = {0};
  // 亲手放过小车的档位（PH-IN-163）。
  final Set<int> _played = {};
  bool _compared = false;

  ObservationScenario get _s => widget.scenario;
  String _t(String key) => widget.ui[key] as String;
  bool get _predicted => _prediction != null;

  void _predict(SpeedTrend p) {
    if (_predicted) return;
    setState(() => _prediction = p);
  }

  void _setIndex(double v) {
    setState(() {
      _index = v.round();
      _seen.add(_index);
    });
  }

  void _compare() {
    if (_played.length < 2 || _compared) return;
    setState(() => _compared = true);
  }

  @override
  Widget build(BuildContext context) {
    final trial = _s.trialAt(_index);
    final children = <Widget>[
      Text(_s.prompt),
      const SizedBox(height: 12),
      Row(
        children: [
          for (final p in SpeedTrend.values)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: KeyedSubtree(
                  key: Key('obs-predict-${p.name}'),
                  child: ChoiceTile(
                    subject: 'physics',
                    label: p.label(widget.ui),
                    state: _prediction == p
                        ? ChoiceState.selected
                        : ChoiceState.normal,
                    onTap: _predicted ? null : () => _predict(p),
                  ),
                ),
              ),
            ),
        ],
      ),
      if (_prediction != null) ...[
        const SizedBox(height: 12),
        Text(_t('predictionTemplate').replaceAll('{label}', _prediction!.label(widget.ui))),
      ],
      if (_predicted) ...[
        const SizedBox(height: 24),
        Text(_t('adjustTemplate').replaceAll('{condition}', _s.conditionLabel)),
        Slider(
          key: const Key('obs-slider'),
          min: 0,
          max: (_s.trials.length - 1).toDouble(),
          divisions: _s.trials.length - 1,
          value: _index.toDouble(),
          label: _t('levelTemplate').replaceAll('{n}', '${trial.level}'),
          onChanged: _compared ? null : _setIndex,
        ),
        Text(
          key: const Key('obs-readout'),
          _t('readoutTemplate')
              .replaceAll('{n}', '${trial.level}')
              .replaceAll('{distance}', '${trial.distanceM}')
              .replaceAll('{time}', '${trial.timeS}')
              .replaceAll('{speed}', trial.speedMps.toStringAsFixed(2)),
        ),
        const SizedBox(height: 8),
        ObservationSimView(
          trial: trial,
          service: widget.animationService,
          ui: widget.ui,
          onPlayed: () => setState(() => _played.add(trial.level)),
        ),
        const SizedBox(height: 8),
        LxButton.primary(
          key: const Key('obs-compare'),
          onPressed: (_played.length >= 2 && !_compared) ? _compare : null,
          label: _t('compare'),
        ),
        if (_played.length < 2) Text(_t('needTwoLevels')),
        if (_compared) ...[
          const SizedBox(height: 12),
          Text(key: const Key('obs-conclusion'), _s.conclusion(_prediction!, widget.ui)),
          if (!widget.embedded) ...[
            const SizedBox(height: 12),
            PhysicsSettlement(
              key: const Key('ch1o-settlement'),
              results: [_s.isPredictionCorrect(_prediction!)],
              learned: [
                SettlementLearnedItem(
                  title: _s.prompt,
                  explanation: _s.conclusion(_prediction!, widget.ui),
                ),
              ],
              onNext: () => Navigator.of(context).maybePop(),
              onReplay: () => setState(() {
                _prediction = null;
                _index = 0;
                _seen
                  ..clear()
                  ..add(0);
                _played.clear();
                _compared = false;
              }),
              onBackToLesson: () => Navigator.of(context).maybePop(),
            ),
          ],
        ],
      ],
    ];
    if (widget.embedded) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      );
    }
    return LessonScaffold(
      subject: 'physics',
      title: '${PhysicsCatalog.current.unit(1).chapterLabel}${_t('titleSuffix')}',
      phase: 1,
      onClose: () => Navigator.of(context).maybePop(),
      report: physicsReportButton(
        targetId: 'ch01_observation',
        kind: FeedbackTargetKind.game,
        unit: 'u1',
      ),
      body: ListView(padding: const EdgeInsets.all(16), children: children),
    );
  }
}
