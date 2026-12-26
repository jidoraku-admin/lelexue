// T3 量具读数台页面（PH-IN-39，依 round2/briefs/r2-gauge-reading.md）。
// 玩法：拖动物体对准刻线 → 放大看右端 → 读到对准的刻线（读整格，不估读）→ 提交。
// 无倒计时、无扣分；错了只说原因，可再试；连错 2 次降一档。原创内容，CustomPainter 自绘。
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';
import 'package:shared/feedback/feedback.dart' show FeedbackTargetKind;

import '../../feedback_entry.dart';

import '../../core/physics_assets.dart';
import '../../physics_settlement.dart';
import '../template_common.dart';
import 't3_gauge.dart';
import 't3_gauge_data.dart';

class T3GaugePage extends StatefulWidget {
  const T3GaugePage({
    super.key,
    this.sceneId,
    this.mode = TemplateMode.practice,
    this.onDone,
    this.source,
  });

  /// 指定则只玩该场景（只读学习版常用）；为空按数据顺序出一组。
  final String? sceneId;
  final TemplateMode mode;
  final TemplateDone? onDone;

  /// 测试可直接注入 JSON 文本；为空则读取资源文件。
  final String? source;

  @override
  State<T3GaugePage> createState() => _T3GaugePageState();
}

class _T3GaugePageState extends State<T3GaugePage> {
  T3Data? _data;
  Object? _error;
  final Set<String> _played = {};
  T3Scene? _scene;
  double _pos = 0;
  // 拖动时累计的未取整位置：每次移动只有几个像素，直接取整会一直原地不动。
  double _posRaw = 0;
  bool _zoom = false;
  double _base = 0;
  final List<bool> _results = [];
  int _misses = 0;
  int _hits = 0;
  bool _solved = false;
  bool _finished = false;
  String? _tip;

  bool get _readOnly => widget.mode == TemplateMode.readOnly;

  @override
  void initState() {
    super.initState();
    if (widget.source != null) {
      _init(parseT3Data(widget.source!));
    } else {
      loadPhysicsString(physicsData('t3_gauge_ruler.json'))
          .then((s) {
            if (mounted) setState(() => _init(parseT3Data(s)));
          })
          .catchError((Object e) {
            if (mounted) setState(() => _error = e);
          });
    }
  }

  void _init(T3Data d) {
    _data = d;
    final id = widget.sceneId;
    _enter(
      id == null
          ? d.scenes.first
          : d.scenes.firstWhere(
              (s) => s.id == id,
              orElse: () => d.scenes.first,
            ),
    );
  }

  void _enter(T3Scene s) {
    _scene = s;
    _pos = s.objStart;
    _posRaw = s.objStart;
    _base = s.gauge.min;
    _misses = 0;
    _solved = false;
    _zoom = false;
    _tip = null;
  }

  double get _end => _pos + _scene!.objLength;

  void _drag(double dx, double width) {
    final g = _scene!.gauge;
    final hi = g.max - _scene!.objLength;
    final raw = (_posRaw + dx / width * (g.max - g.min)).clamp(g.min, hi);
    _posRaw = raw.toDouble();
    final snapped = (_posRaw / g.division).round() * g.division;
    setState(() {
      _pos = snapped.clamp(g.min, g.max - _scene!.objLength).toDouble();
    });
  }

  void _submit() {
    final d = _data!;
    final s = _scene!;
    final g = s.gauge;
    final end = _base;
    final len = reduceByOffset(end, _pos);
    final misses0 = _misses;
    if (gaugeCorrect(g, len, s.objLength)) {
      setState(() {
        _solved = true;
        _hits++;
        _tip = null;
        _played.add(s.id);
        _results.add(misses0 == 0);
      });
      widget.onDone?.call(
        TemplateResult(
          templateId: 't3',
          sceneId: s.id,
          hit: true,
          misses: _misses,
        ),
      );
      return;
    }
    final misses = _misses + 1;
    final lowered = tierAfterMissesGeneric(s.tier, misses) != s.tier;
    final lo = (_end / g.division).floor() * g.division;
    final hi = lo + g.division;
    setState(() {
      _misses = misses;
      _tip =
          d.text('tipBetween', {
            'lo': lo.toStringAsFixed(1),
            'hi': hi.toStringAsFixed(1),
          }) +
          (_pos > g.min + 1e-9
              ? d.text('tipOffset', {'start': _pos.toStringAsFixed(1)})
              : '') +
          (lowered ? d.text('tipLowered') : '');
    });
  }

  void _next() {
    final d = _data!;
    if (widget.sceneId != null || _hits >= d.groupSize) {
      setState(() => _finished = true);
      return;
    }
    final cap = tierAfterMissesGeneric(_scene!.tier, _misses);
    final left = d.scenes.where((s) => !_played.contains(s.id)).toList();
    if (left.isEmpty) {
      setState(() => _finished = true);
      return;
    }
    final pick = left.firstWhere(
      (s) => s.tier <= cap || cap == _scene!.tier,
      orElse: () => left.first,
    );
    setState(() => _enter(pick));
  }

  void _again() {
    final d = _data!;
    setState(() {
      _played.clear();
      _results.clear();
      _hits = 0;
      _finished = false;
      _enter(d.scenes.first);
    });
  }

  @override
  Widget build(BuildContext context) {
    final d = _data;
    if (d == null) {
      return LessonScaffold(
        subject: 'physics',
        title: '',
        phase: 1,
        onClose: () => Navigator.of(context).maybePop(),
        body: Center(
          child: _error != null
              ? const LxEmptyState(message: '题目暂时没有加载出来，请稍后再试。')
              : const CircularProgressIndicator(),
        ),
      );
    }
    final s = _scene!;
    final g = s.gauge;
    final end = _base;
    final len = reduceByOffset(end, _pos);
    final tierKey = const ['tierBasic', 'tierStandard', 'tierAdvanced'][s.tier];
    return LessonScaffold(
      subject: 'physics',
      title: d.text('pageTitle'),
      phase: 1,
      onClose: () => Navigator.of(context).maybePop(),
      report: physicsReportButton(
        targetId: 't3_gauge',
        kind: FeedbackTargetKind.game,
        unit: 'u1',
      ),
      body: _finished
          ? ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  d.text('finished', {'n': _hits}),
                  key: const Key('t3-finished'),
                ),
                const SizedBox(height: 12),
                PhysicsSettlement(
                  key: const Key('t3-settlement'),
                  results: _results,
                  learned: [
                    SettlementLearnedItem(
                      title: d.text('pageTitle'),
                      explanation: d.text('lesson'),
                    ),
                  ],
                  onReplay: _again,
                  onBackToLesson: () => Navigator.of(context).maybePop(),
                ),
              ],
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(d.text('goal')),
                Text(d.text(tierKey), key: const Key('t3-tier')),
                const SizedBox(height: 8),
                Text(d.text('dragHint')),
                const SizedBox(height: 8),
                LayoutBuilder(
                  builder: (context, c) => GestureDetector(
                    key: const Key('t3-ruler'),
                    onHorizontalDragUpdate: _solved
                        ? null
                        : (e) => _drag(e.delta.dx, c.maxWidth),
                    child: CustomPaint(
                      size: Size(c.maxWidth, _zoom ? 140 : 110),
                      painter: _GaugePainter(
                        gauge: g,
                        pos: _pos,
                        length: s.objLength,
                        zoom: _zoom,
                        ink: Theme.of(context).colorScheme.onSurface,
                        object: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  ),
                ),
                Text(
                  d.text('startLine', {'start': _pos.toStringAsFixed(1)}),
                  key: const Key('t3-start'),
                ),
                const SizedBox(height: 8),
                LxButton.secondary(
                  key: const Key('t3-zoom'),
                  label: d.text(_zoom ? 'zoomOff' : 'zoomOn'),
                  onPressed: () => setState(() => _zoom = !_zoom),
                ),
                const SizedBox(height: 8),
                if (_readOnly)
                  Text(
                    d.text('explain', {
                      'end': _end.toStringAsFixed(2),
                      'start': _pos.toStringAsFixed(1),
                      'len': s.objLength.toStringAsFixed(2),
                    }),
                    key: const Key('t3-explain'),
                  )
                else ...[
                  Text(
                    d.text('baseLabel', {
                      'div': g.division,
                      'base': _base.toStringAsFixed(1),
                    }),
                  ),
                  Slider(
                    key: const Key('t3-base'),
                    value: _base,
                    min: g.min,
                    max: g.max,
                    divisions: ((g.max - g.min) / g.division).round(),
                    onChanged: _solved
                        ? null
                        : (x) => setState(() => _base = x),
                  ),
                  Text(
                    d.text('readout', {
                      'end': end.toStringAsFixed(2),
                      'len': math.max(0, len).toStringAsFixed(2),
                    }),
                    key: const Key('t3-readout'),
                  ),
                  const SizedBox(height: 8),
                  if (!_solved)
                    LxButton.primary(
                      key: const Key('t3-submit'),
                      label: d.text('submit'),
                      onPressed: _submit,
                    ),
                  if (_tip != null) Text(_tip!, key: const Key('t3-tip')),
                  if (_solved) ...[
                    Text(d.text('solved'), key: const Key('t3-solved')),
                    Text(d.text('lesson'), key: const Key('t3-lesson')),
                    const SizedBox(height: 8),
                    LxButton.primary(
                      key: const Key('t3-next'),
                      label: d.text('again'),
                      onPressed: _next,
                    ),
                  ],
                ],
              ],
            ),
    );
  }
}

class _GaugePainter extends CustomPainter {
  _GaugePainter({
    required this.gauge,
    required this.pos,
    required this.length,
    required this.zoom,
    required this.ink,
    required this.object,
  });

  final GaugeSpec gauge;
  final double pos;
  final double length;
  final bool zoom;
  final Color ink;
  final Color object;

  @override
  void paint(Canvas canvas, Size size) {
    final end = pos + length;
    // 放大时只看右端附近 ±6 小格，否则看整把尺。
    final lo = zoom ? end - gauge.division * 6 : gauge.min;
    final hi = zoom ? end + gauge.division * 6 : gauge.max;
    double x(double v) => (v - lo) / (hi - lo) * size.width;

    final objRect = Rect.fromLTRB(
      x(pos).clamp(0, size.width),
      8,
      x(end).clamp(0, size.width),
      44,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(objRect, const Radius.circular(4)),
      Paint()..color = object.withValues(alpha: 0.6),
    );
    final baseY = 56.0;
    final line = Paint()
      ..color = ink
      ..strokeWidth = 1;
    canvas.drawLine(Offset(0, baseY), Offset(size.width, baseY), line);
    final n = ((hi - lo) / gauge.division).ceil() + 1;
    final first = (lo / gauge.division).ceil();
    for (var i = 0; i < n; i++) {
      final v = (first + i) * gauge.division;
      if (v < lo - 1e-9 || v > hi + 1e-9) continue;
      final major = ((v / gauge.division).round() % 10 == 0);
      final h = zoom ? (major ? 24.0 : 14.0) : (major ? 20.0 : 9.0);
      canvas.drawLine(Offset(x(v), baseY), Offset(x(v), baseY + h), line);
      final labelHere = zoom ? true : major;
      if (labelHere && (!zoom || i % 2 == 0)) {
        final tp = TextPainter(
          text: TextSpan(
            text: zoom ? v.toStringAsFixed(1) : v.toStringAsFixed(0),
            style: TextStyle(fontFamily: LxTheme.fontFamily, color: ink, fontSize: zoom ? 12 : 11),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset(x(v) - tp.width / 2, baseY + h + 2));
      }
    }
    // 右端指示线。
    if (x(end) >= 0 && x(end) <= size.width) {
      canvas.drawLine(
        Offset(x(end), 8),
        Offset(x(end), baseY),
        Paint()
          ..color = object
          ..strokeWidth = 2,
      );
    }
  }

  @override
  bool shouldRepaint(_GaugePainter old) =>
      old.pos != pos ||
      old.zoom != zoom ||
      old.length != length ||
      old.gauge != gauge;
}
