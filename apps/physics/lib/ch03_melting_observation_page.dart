// 第三章「熔化和凝固」观测关页面：先预测，再逐分钟画曲线，看完后对照。
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';
import 'package:shared/feedback/feedback.dart' show FeedbackTargetKind;

import 'feedback_entry.dart';

import 'core/catalog.dart';

import 'ch03_melting_observation.dart';
import 'physics_settlement.dart';

class Ch03MeltingObservationPage extends StatefulWidget {
  const Ch03MeltingObservationPage({
    super.key,
    required this.curve,
    required this.ui,
    this.onCompared,
    this.embedded = false,
  });

  /// 学习屏只读嵌入：不带 Scaffold，对照结果不回调（不判星、不记掌握）。
  final bool embedded;

  final MeltCurve curve;

  /// 页面固定文案，来自关卡数据的 ui 块（PH-IN-24）。
  final Map<String, dynamic> ui;

  /// 对照后回调预测是否正确（一次对照记 1 题）。
  final ValueChanged<bool>? onCompared;

  @override
  State<Ch03MeltingObservationPage> createState() =>
      _Ch03MeltingObservationPageState();
}

class _Ch03MeltingObservationPageState
    extends State<Ch03MeltingObservationPage> {
  MeltTrend? _prediction;
  int _minute = 0;
  bool _compared = false;

  String _t(String key) => widget.ui[key] as String;

  bool get _seenAll => _minute >= widget.curve.points.last[0];

  @override
  Widget build(BuildContext context) {
    final c = widget.curve;
    final body = _buildBody(context, c);
    if (widget.embedded) return body;
    return LessonScaffold(
      subject: 'physics',
      title:
          '${PhysicsCatalog.current.unit(3).lessons[1].title}${_t('observeSuffix')}',
      phase: 1,
      onClose: () => Navigator.of(context).maybePop(),
      report: physicsReportButton(
        targetId: 'ch03_melting_observation',
        kind: FeedbackTargetKind.game,
        unit: 'u3',
      ),
      body: body,
    );
  }

  Widget _buildBody(BuildContext context, MeltCurve c) {
    {
      return ListView(
        shrinkWrap: widget.embedded,
        physics: widget.embedded ? const NeverScrollableScrollPhysics() : null,
        padding: const EdgeInsets.all(16),
        children: [
          Text(_t('promptTemplate').replaceAll('{substance}', c.substance)),
          Wrap(
            spacing: 8,
            children: [
              for (final t in MeltTrend.values)
                LxButton.secondary(
                  key: Key('melt-predict-${t.name}'),
                  onPressed: _prediction != null
                      ? null
                      : () => setState(() => _prediction = t),
                  label: _t(t.textKey),
                ),
            ],
          ),
          if (_prediction != null) ...[
            const SizedBox(height: 12),
            Text(
              _t('predictionTemplate')
                  .replaceAll('{label}', _t(_prediction!.textKey)),
            ),
            Wrap(
              spacing: 8,
              children: [
                LxButton.primary(
                  key: const Key('melt-step'),
                  expand: false,
                  onPressed: _seenAll || _compared
                      ? null
                      : () => setState(() => _minute++),
                  label: _t('step'),
                ),
                LxButton.secondary(
                  key: const Key('melt-skip'),
                  expand: false,
                  onPressed: _seenAll || _compared
                      ? null
                      : () => setState(() => _minute = c.points.last[0]),
                  label: _t('skip'),
                ),
              ],
            ),
            Text(
              _t('minuteTemplate')
                  .replaceAll('{minute}', '$_minute')
                  .replaceAll('{temp}', '${c.temps[_minute]}')
                  .replaceAll('{state}', stateLabel(c, _minute, widget.ui)),
            ),
            SizedBox(
              height: 140,
              width: double.infinity,
              child: CustomPaint(
                key: const Key('melt-curve'),
                painter: _CurvePainter(
                  c.temps.sublist(0, _minute + 1),
                  c.temps,
                  Theme.of(context).colorScheme.primary,
                ),
              ),
            ),
            LxButton.primary(
              key: const Key('melt-compare'),
              onPressed: _seenAll && !_compared
                  ? () {
                      setState(() => _compared = true);
                      if (!widget.embedded) {
                        widget.onCompared?.call(
                          isMeltPredictionCorrect(_prediction!, c),
                        );
                      }
                    }
                  : null,
              label: _t('compare'),
            ),
            if (_compared) ...[
              if (c.plateau != null) Text(_t('plateau')),
              Text(meltConclusion(_prediction!, c, widget.ui)),
              // 单独打开本观测关（不在系列关里）时，对照后给统一结算页。
              if (!widget.embedded && widget.onCompared == null) _settlement(c),
            ],
          ],
        ],
      );
    }
  }

  Widget _settlement(MeltCurve c) {
    final ok = isMeltPredictionCorrect(_prediction!, c);
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: PhysicsSettlement(
        key: const Key('melt-settlement'),
        results: [ok],
        summaryLine: ok ? '1 / 1' : '0 / 1',
        learned: [
          SettlementLearnedItem(
            title: _t('promptTemplate').replaceAll('{substance}', c.substance),
            explanation: meltConclusion(_prediction!, c, widget.ui),
          ),
        ],
        onNext: () => Navigator.of(context).maybePop(),
        onReplay: () => setState(() {
          _prediction = null;
          _minute = 0;
          _compared = false;
        }),
        onBackToLesson: () => Navigator.of(context).maybePop(),
      ),
    );
  }
}

class _CurvePainter extends CustomPainter {
  _CurvePainter(this.shown, this.all, this.color);

  final List<int> shown;
  final List<int> all;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final lo = all.reduce((a, b) => a < b ? a : b).toDouble();
    final hi = all.reduce((a, b) => a > b ? a : b).toDouble();
    final path = Path();
    for (var i = 0; i < shown.length; i++) {
      final x = size.width * i / (all.length - 1);
      final y =
          size.height - (shown[i] - lo) / (hi - lo) * (size.height - 8) - 4;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_CurvePainter old) => old.shown.length != shown.length;
}
