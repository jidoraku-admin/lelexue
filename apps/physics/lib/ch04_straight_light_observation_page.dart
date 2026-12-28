// 第四章「光的直线传播」观测关页面：先预测（提交不可改），再调中间挡板孔位，至少 2 档后对照。
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';
import 'package:shared/feedback/feedback.dart' show FeedbackTargetKind;

import 'feedback_entry.dart';
import 'physics_settlement.dart';

import 'core/catalog.dart';

import 'ch04_straight_light_figure.dart';
import 'ch04_straight_light_observation.dart';

class Ch04StraightLightObservationPage extends StatefulWidget {
  const Ch04StraightLightObservationPage({
    super.key,
    required this.scenario,
    required this.ui,
    this.onCompared,
    this.embedded = false,
    this.showSettlement = true,
  });

  /// 系列页里每轮只做对照，结算由系列页统一出一次，这里传 false，避免每轮各上报一次。
  final bool showSettlement;

  /// 学习屏只读嵌入：不带 Scaffold（PH-IN-39 R0）；只经 onCompared 回调，不写掌握事件。
  final bool embedded;

  final LightScenario scenario;

  /// 页面固定文案，来自关卡数据的 ui 块（PH-IN-24）。
  final Map<String, dynamic> ui;

  /// 对照后回调预测是否正确（一次对照记 1 题）。
  final ValueChanged<bool>? onCompared;

  @override
  State<Ch04StraightLightObservationPage> createState() =>
      _Ch04StraightLightObservationPageState();
}

class _Ch04StraightLightObservationPageState
    extends State<Ch04StraightLightObservationPage> {
  SpotPrediction? _prediction;
  final Set<int> _tried = {};
  int? _level;
  bool _compared = false;

  String _t(String key) => widget.ui[key] as String;

  /// 对照时先复述学生自己试过的孔位和结果，再给题目原来孔位的结论（PH-IN-173：避免结论与所选孔位对不上）。
  String _triedLine(LightScenario s) {
    final levels = _tried.toList()..sort();
    final parts = [
      for (final l in levels)
        _t(s.spotAppearsWithMiddleAt(l) ? 'triedAppears' : 'triedBlocked')
            .replaceAll('{n}', '${l + 1}'),
    ];
    return _t('triedTemplate').replaceAll('{list}', parts.join('、'));
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.scenario;
    final level = _level;
    final body = ListView(
        padding: const EdgeInsets.all(16),
        shrinkWrap: widget.embedded,
        physics: widget.embedded ? const NeverScrollableScrollPhysics() : null,
        children: [
          Text(_t('promptTemplate').replaceAll('{name}', s.name)),
          const SizedBox(height: 8),
          // 光路图：随中间挡板孔位实时重画（PH-IN-111）。
          StraightLightFigure(
            holes: [s.holes[0], level ?? s.holes[1], s.holes[2]],
            ui: widget.ui,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final p in SpotPrediction.values)
                LxButton.secondary(
                  key: Key('light-predict-${p.name}'),
                  onPressed: _prediction != null
                      ? null
                      : () => setState(() => _prediction = p),
                  label: p.label(widget.ui),
                  expand: false,
                ),
            ],
          ),
          if (_prediction != null) ...[
            const SizedBox(height: 12),
            Text(
              _t('predictionTemplate')
                  .replaceAll('{label}', _prediction!.label(widget.ui)),
            ),
            Text(_t('moveHint')),
            Wrap(
              spacing: 8,
              children: [
                for (var i = 0; i < holeLevels; i++)
                  ChoiceChip(
                    key: Key('light-level-$i'),
                    label: Text(
                      _t('levelTemplate').replaceAll('{n}', '${i + 1}'),
                    ),
                    selected: _level == i,
                    onSelected: _compared
                        ? null
                        : (_) => setState(() {
                            _level = i;
                            _tried.add(i);
                          }),
                  ),
              ],
            ),
            if (level != null)
              Text(
                s.spotAppearsWithMiddleAt(level)
                    ? _t('spotTemplate').replaceAll('{n}', '${level + 1}')
                    : _t('blockedTemplate').replaceAll('{n}', '${level + 1}'),
              ),
            LxButton.primary(
              key: const Key('light-compare'),
              onPressed: canCompare(_tried) && !_compared
                  ? () {
                      setState(() => _compared = true);
                      widget.onCompared?.call(
                        isSpotPredictionCorrect(_prediction!, s),
                      );
                    }
                  : null,
              label: _t('compare'),
            ),
            if (_compared) Text(_triedLine(s)),
            if (_compared) Text(lightConclusion(_prediction!, s, widget.ui)),
            if (_compared && !widget.embedded && widget.showSettlement)
              PhysicsSettlement(
                key: const Key('light-settlement'),
                results: [isSpotPredictionCorrect(_prediction!, s)],
                learned: [
                  SettlementLearnedItem(
                    title: PhysicsCatalog.current.unit(4).lessons[0].title,
                    explanation: lightConclusion(_prediction!, s, widget.ui),
                  ),
                ],
                onNext: () => Navigator.of(context).maybePop(),
                onReplay: () => setState(() {
                  _prediction = null;
                  _level = null;
                  _tried.clear();
                  _compared = false;
                }),
                onBackToLesson: () => Navigator.of(context).maybePop(),
              ),
          ],
        ],
      );
    if (widget.embedded) return body;
    return LessonScaffold(
      subject: 'physics',
      title:
          '${PhysicsCatalog.current.unit(4).lessons[0].title}${_t('observeSuffix')}',
      phase: 1,
      onClose: () => Navigator.of(context).maybePop(),
      report: physicsReportButton(
        targetId: 'ch04_straight_light_observation',
        kind: FeedbackTargetKind.game,
        unit: 'u4',
      ),
      body: body,
    );
  }
}
