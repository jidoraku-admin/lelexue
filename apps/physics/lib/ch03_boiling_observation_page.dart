// 第三章第 3 节「汽化和液化」观测关页面（PH-304）：先预测，再逐分钟对照沸腾曲线。
// 仅界面模拟；视觉健康（0043）：曲线逐点平滑绘制，无闪烁，平台段用文字与虚线标注。
import 'core/common_texts.dart';
import 'core/physics_assets.dart';

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';
import 'package:shared/feedback/feedback.dart' show FeedbackTargetKind;

import 'feedback_entry.dart';

import 'core/catalog.dart';

import 'ch03_boiling_observation.dart';
import 'physics_settlement.dart';

class Ch03BoilingObservationPage extends StatefulWidget {
  const Ch03BoilingObservationPage({
    super.key,
    this.observation,
    this.embedded = false,
  });

  /// 学习屏只读嵌入：不带 Scaffold（PH-IN-39 R0）；本页本就不写掌握事件。
  final bool embedded;

  /// 测试可直接注入；为空则读取 assets/data/ch03-boiling-observation.json。
  final BoilingObservation? observation;

  @override
  State<Ch03BoilingObservationPage> createState() =>
      _Ch03BoilingObservationPageState();
}

class _Ch03BoilingObservationPageState
    extends State<Ch03BoilingObservationPage> {
  BoilingObservation? _obs;
  Object? _error;
  BoilingPrediction? _prediction;
  int _minute = 0;
  bool _compared = false;
  // 学生亲手记下的分钟（PH-IN-163：自己按时记温度、自己描点）。
  final Set<int> _recorded = {};
  final Map<int, int> _answers = {};
  // 每道小题首次作答是否答对（统一结算页的星级依据）。
  final Map<int, bool> _firstTry = {};

  @override
  void initState() {
    super.initState();
    _obs = widget.observation;
    if (_obs == null) {
      loadPhysicsString(physicsData('ch03-boiling-observation.json'))
          .then((s) {
            if (mounted) setState(() => _obs = BoilingObservation.parse(s));
          })
          .catchError((Object e) {
            if (mounted) setState(() => _error = e);
          });
    }
  }

  bool get _predicted => _prediction != null;

  void _predict(BoilingPrediction p) {
    if (_predicted) return;
    setState(() => _prediction = p);
  }

  void _next(BoilingObservation obs) {
    if (_minute >= obs.points.length - 1 || _compared) return;
    if (!_recorded.contains(_minute)) return;
    setState(() => _minute++);
  }

  @override
  Widget build(BuildContext context) {
    final obs = _obs;
    if (widget.embedded) {
      return _error != null
          ? const Center(child: LevelLoadFailedText())
          : obs == null
          ? const Center(child: CircularProgressIndicator())
          : _body(context, obs);
    }
    return LessonScaffold(
      subject: 'physics',
      title:
          obs?.text('title', {'unit': PhysicsCatalog.current.unit(3).title}) ??
          PhysicsCatalog.current.unit(3).title,
      phase: 1,
      onClose: () => Navigator.of(context).maybePop(),
      report: physicsReportButton(
        targetId: 'ch03_boiling_observation',
        kind: FeedbackTargetKind.game,
        unit: 'u3',
      ),
      body: _error != null
          ? const Center(child: LevelLoadFailedText())
          : obs == null
          ? const Center(child: CircularProgressIndicator())
          : _body(context, obs),
    );
  }

  Widget _body(BuildContext context, BoilingObservation obs) {
    final boiling = obs.isBoilingAt(_minute);
    // 至少看完沸腾后的一个点才可对照。
    final canCompare =
        _predicted &&
        !_compared &&
        obs.isBoilingAt(_minute) &&
        _recorded.contains(_minute);
    // 对照后的小题：沸点判读（由数据推出）+ 数据文件中的小题。
    final bp = obs.boilingPointQuestion();
    final quiz = <BoilingQuestion>[
      BoilingQuestion(
        id: 'boil-q2',
        prompt: obs.text('boilPointPrompt'),
        options: bp.options,
        correctIndex: bp.correctIndex,
      ),
      ...obs.questions,
    ];
    return ListView(
      padding: const EdgeInsets.all(16),
      shrinkWrap: widget.embedded,
      physics: widget.embedded ? const NeverScrollableScrollPhysics() : null,
      children: [
        Text(obs.prompt),
        const SizedBox(height: 12),
        Row(
          children: [
            for (final p in BoilingPrediction.values)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: KeyedSubtree(
                    key: Key('boil-predict-${p.name}'),
                    child: ChoiceTile(
                      subject: 'physics',
                      label: obs.predictionLabel(p),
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
        if (_predicted) ...[
          const SizedBox(height: 12),
          Text(
            obs.text('yourPrediction', {
              'label': obs.predictionLabel(_prediction!),
            }),
          ),
          const SizedBox(height: 4),
          Text(
            !_compared
                ? obs.text('predictionNoted')
                : (obs.isPredictionCorrect(_prediction!)
                      ? obs.text('feedbackRight')
                      : obs.text('feedbackWrong')),
          ),
          const SizedBox(height: 24),
          Text(
            obs.text('minuteLine', {
              'minute': _minute,
              'temp': obs.points[_minute].temp.round(),
            }),
          ),
          Text(boiling ? obs.bubbleBoiling : obs.bubbleBefore),
          if (boiling) Text(obs.text('plateauNote')),
          const SizedBox(height: 8),
          SizedBox(
            height: 160,
            width: double.infinity,
            child: CustomPaint(
              key: const Key('boil-curve'),
              painter: _CurvePainter(
                [
                  for (final p in obs.revealedPoints(_minute))
                    if (_recorded.contains(p.minute)) p,
                ],
                total: obs.points.length,
                minTemp: obs.points.first.temp,
                maxTemp: obs.points.last.temp,
                plateauStart: obs.plateauStart,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(obs.text('recordHint')),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              LxButton.primary(
                key: const Key('boil-record'),
                expand: false,
                onPressed: (!_recorded.contains(_minute) && !_compared)
                    ? () => setState(() => _recorded.add(_minute))
                    : null,
                label: obs.text('record'),
              ),
              LxButton.secondary(
                key: const Key('boil-next'),
                expand: false,
                onPressed:
                    (_minute < obs.points.length - 1 &&
                        !_compared &&
                        _recorded.contains(_minute))
                    ? () => _next(obs)
                    : null,
                label: obs.text('forward'),
              ),
              LxButton.secondary(
                key: const Key('boil-skip'),
                expand: false,
                onPressed: (_minute < obs.points.length - 1 && !_compared)
                    ? () => setState(() {
                        _minute = obs.points.length - 1;
                        _recorded.addAll(
                          List.generate(obs.points.length, (i) => i),
                        );
                      })
                    : null,
                label: obs.text('skip'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          LxButton.primary(
            key: const Key('boil-compare'),
            onPressed: canCompare
                ? () => setState(() => _compared = true)
                : null,
            label: obs.text('compare'),
          ),
        ],
        if (_compared) ...[
          const SizedBox(height: 12),
          Text(obs.conclusion(_prediction!)),
          Text(obs.pressureHint),
          const SizedBox(height: 16),
          Text(obs.text('quizIntro')),
          for (var qi = 0; qi < quiz.length; qi++) _quiz(obs, qi, quiz[qi]),
          if (!widget.embedded &&
              List.generate(quiz.length, (i) => i).every(
                (i) => _answers[i] != null && quiz[i].judge(_answers[i]!),
              ))
            _settlement(obs, quiz),
        ],
      ],
    );
  }

  Widget _settlement(BoilingObservation obs, List<BoilingQuestion> quiz) {
    final results = <bool>[
      obs.isPredictionCorrect(_prediction!),
      for (var i = 0; i < quiz.length; i++) _firstTry[i] ?? true,
    ];
    final good = results.where((r) => r).length;
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: PhysicsSettlement(
        key: const Key('boil-settlement'),
        results: results,
        summaryLine: '$good / ${results.length}',
        learned: [
          SettlementLearnedItem(
            title: obs.prompt,
            explanation: '${obs.conclusion(_prediction!)}${obs.pressureHint}',
          ),
        ],
        onNext: () => Navigator.of(context).maybePop(),
        onReplay: () => setState(() {
          _prediction = null;
          _minute = 0;
          _recorded.clear();
          _compared = false;
          _answers.clear();
          _firstTry.clear();
        }),
        onBackToLesson: () => Navigator.of(context).maybePop(),
      ),
    );
  }

  Widget _quiz(BoilingObservation obs, int qi, BoilingQuestion q) {
    final chosen = _answers[qi];
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${qi + 1}. ${q.prompt}'),
          for (var oi = 0; oi < q.options.length; oi++)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: ChoiceTile(
                key: Key('boil-q$qi-o$oi'),
                subject: 'physics',
                label: q.options[oi],
                state: oi == chosen ? ChoiceState.selected : ChoiceState.normal,
                onTap: chosen != null && q.judge(chosen)
                    ? null
                    : () => setState(() {
                        _firstTry.putIfAbsent(qi, () => q.judge(oi));
                        _answers[qi] = oi;
                      }),
              ),
            ),
          if (chosen != null)
            Text(
              q.judge(chosen)
                  ? obs.text('answerRight')
                  : obs.text('answerWrong'),
            ),
        ],
      ),
    );
  }
}

class _CurvePainter extends CustomPainter {
  _CurvePainter(
    this.points, {
    required this.total,
    required this.minTemp,
    required this.maxTemp,
    required this.plateauStart,
    required this.color,
  });

  final List<BoilingPoint> points;
  final int total;
  final double minTemp;
  final double maxTemp;
  final int? plateauStart;
  final Color color;

  Offset _at(Size size, BoilingPoint p) {
    final x = size.width * p.minute / (total - 1);
    final span = (maxTemp - minTemp) == 0 ? 1 : (maxTemp - minTemp);
    final y = size.height - 8 - (size.height - 16) * (p.temp - minTemp) / span;
    return Offset(x, y);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final axis = Paint()
      ..color = color.withValues(alpha: 0.3)
      ..strokeWidth = 1;
    canvas.drawLine(
      Offset(0, size.height - 1),
      Offset(size.width, size.height - 1),
      axis,
    );
    final path = Path();
    for (var i = 0; i < points.length; i++) {
      final o = _at(size, points[i]);
      if (i == 0) {
        path.moveTo(o.dx, o.dy);
      } else {
        path.lineTo(o.dx, o.dy);
      }
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    // 平台段用虚线叠加标注，不只依赖颜色。
    final s = plateauStart;
    final si = s == null ? -1 : points.indexWhere((p) => p.minute >= s);
    if (si >= 0 && points.length - 1 > si) {
      final a = _at(size, points[si]);
      final b = _at(size, points.last);
      const dash = 6.0;
      var x = a.dx;
      while (x < b.dx) {
        canvas.drawLine(
          Offset(x, a.dy - 6),
          Offset((x + dash).clamp(0, b.dx), a.dy - 6),
          axis..strokeWidth = 2,
        );
        x += dash * 2;
      }
    }
  }

  @override
  bool shouldRepaint(_CurvePainter old) =>
      old.points.length != points.length ||
      old.color != color ||
      old.points != points;
}
