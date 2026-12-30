// R6 火候控制页面（PH-IN-39，依 round2/briefs/r6-heat-control.md）。
// 玩法：用大火/小火/关火实时控制加热，温度曲线随实验时间绘出；走平时问「它在吸热吗」。
// 无倒计时（时间轴是实验时间，不限时）、无扣分；可暂停；连错 2 次自动加提示线。原创内容，自绘。
import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';
import 'package:shared/feedback/feedback.dart' show FeedbackTargetKind;

import '../../feedback_entry.dart';
import '../../physics_settlement.dart';

import '../../core/physics_assets.dart';
import '../template_checks.dart';
import '../template_common.dart';
import 't4_curve.dart';

class T4CurvePage extends StatefulWidget {
  const T4CurvePage({
    super.key,
    this.sceneId,
    this.sceneIds,
    this.mode = TemplateMode.practice,
    this.onDone,
    this.source,
    this.check,
    this.onCheckPassed,
    this.checkSource,
    this.checkMappingSource,
    this.titleOverride,
    this.phase = 1,
    this.checkSeed = 0,
  });

  /// 章 Boss 借用本玩法时，页头换成 Boss 的名字与「闯」阶段；为空用玩法自己的标题。
  final String? titleOverride;
  final int phase;

  /// 过关考验（R10）：给出则一组结束后在结算处接 2–3 道题；为空保持原流程。
  final CheckSpec? check;
  final VoidCallback? onCheckPassed;

  /// 测试注入：考验题库与映射 JSON。
  final String? checkSource;
  final String? checkMappingSource;

  /// 考验抽题种子：同题库的不同控温台入口用不同种子，避免考验题完全相同。
  final int checkSeed;

  final String? sceneId;

  /// 只玩这几个场景，按给出的顺序（如熔化课：先冰、再蜡，对比晶体与非晶体）；为空按数据顺序出一组。
  final List<String>? sceneIds;
  final TemplateMode mode;
  final TemplateDone? onDone;

  /// 测试可直接注入 JSON 文本；为空则读取资源文件。
  final String? source;

  @override
  State<T4CurvePage> createState() => _T4CurvePageState();
}

class _T4CurvePageState extends State<T4CurvePage> {
  HeatControlData? _data;
  Object? _error;
  HeatScene? _scene;
  final Set<String> _played = {};
  final List<double> _powerSeq = [];
  List<CurvePoint> _curve = const [];
  Timer? _timer;
  double _power = 0;
  bool _started = false;
  bool _paused = false;
  bool _asking = false;
  bool _solved = false;
  bool _finished = false;
  int _misses = 0;
  int _hits = 0;
  int _prevBoil = 0;
  final List<bool> _results = [];
  var _checksDone = false;
  final List<SettlementLearnedItem> _learned = [];
  String? _tip;
  String? _reason;

  bool get _readOnly => widget.mode == TemplateMode.readOnly;

  @override
  void initState() {
    super.initState();
    if (widget.source != null) {
      _init(parseHeatControlData(widget.source!));
    } else {
      loadPhysicsString(physicsData('heat_control.json'))
          .then((s) {
            if (mounted) setState(() => _init(parseHeatControlData(s)));
          })
          .catchError((Object e) {
            if (mounted) setState(() => _error = e);
          });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _init(HeatControlData d) {
    _data = d;
    final id = widget.sceneId ?? widget.sceneIds?.first;
    _enter(
      id == null
          ? d.scenes.first
          : d.scenes.firstWhere(
              (s) => s.id == id,
              orElse: () => d.scenes.first,
            ),
    );
    if (_readOnly) {
      // 只读学习版：自动大火播放到 autoSteps 步，无提问、无成果回调。
      _power = 2;
      _started = true;
      _syncTimer();
    }
  }

  List<CurvePoint> _simulate(HeatScene s, List<double> seq) => s.cooling
      ? simulateCooling(s.substance, seq, 1)
      : simulateHeating(s.substance, seq, 1);

  /// 降温场景优先用带 Cool 后缀的文案（没有就用加热版）。
  String _tx(
    HeatControlData d,
    HeatScene s,
    String key, [
    Map<String, Object> args = const {},
  ]) => s.cooling && d.texts.containsKey('${key}Cool')
      ? d.text('${key}Cool', args)
      : d.text(key, args);

  void _enter(HeatScene s) {
    _timer?.cancel();
    _timer = null;
    _scene = s;
    _powerSeq.clear();
    _curve = _simulate(s, const []);
    _power = 0;
    _started = false;
    _paused = false;
    _asking = false;
    _solved = false;
    _misses = 0;
    _prevBoil = 0;
    _tip = null;
    _reason = null;
  }

  bool get _shouldRun =>
      _started && !_paused && !_asking && !_solved && _scene != null;

  void _syncTimer() {
    final want = _shouldRun;
    if (!want) {
      _timer?.cancel();
      _timer = null;
    } else {
      _timer ??= Timer.periodic(
        Duration(milliseconds: _data!.tickMs),
        (_) => _tick(),
      );
    }
  }

  void _setPower(double p) {
    setState(() {
      _power = p;
      _started = true;
      _syncTimer();
    });
  }

  void _togglePause() {
    setState(() {
      _paused = !_paused;
      _syncTimer();
    });
  }

  void _tick() {
    if (!mounted || !_shouldRun) return;
    final s = _scene!;
    setState(() {
      _powerSeq.add(_power);
      _curve = _simulate(s, _powerSeq);
      if (_readOnly) {
        if (_powerSeq.length >= s.autoSteps) {
          _started = false;
          _syncTimer();
        }
        return;
      }
      _evaluate(s);
    });
  }

  void _evaluate(HeatScene s) {
    final d = _data!;
    switch (s.kind) {
      case 'plateau':
        if (plateauFound(_curve)) {
          _asking = true;
        }
      case 'noPlateau':
        if (_curve.last.temp >= s.reachTemp) {
          _complete(s, d.text('solved'));
        }
      case 'keepBoiling':
        final now = trailingBoiling(_curve);
        if (now >= s.holdSteps) {
          _complete(s, d.text('solved'));
        } else if (_prevBoil > 0 && now == 0) {
          // 中途关火：沸腾停了，计一次没做成。
          _misses++;
          _tip =
              d.text('tipBoilStopped') +
              (_misses >= 2 ? d.text('tipLowered') : '');
        }
        _prevBoil = now;
    }
    _syncTimer();
  }

  void _complete(HeatScene s, String msg) {
    _solved = true;
    _hits++;
    _played.add(s.id);
    _results.add(_misses == 0);
    _learned.add(
      SettlementLearnedItem(
        title: s.title.isEmpty ? s.substance.name : s.title,
        explanation: s.explain,
      ),
    );
    _tip = null;
    _reason = msg;
    widget.onDone?.call(
      TemplateResult(
        templateId: 't4',
        sceneId: s.id,
        hit: true,
        misses: _misses,
      ),
    );
  }

  void _answer(bool absorbing) {
    final d = _data!;
    final s = _scene!;
    setState(() {
      if (absorbing) {
        _asking = false;
        _complete(s, _tx(d, s, 'askRight'));
      } else {
        _misses++;
        _tip =
            _tx(d, s, 'askWrong') + (_misses >= 2 ? d.text('tipLowered') : '');
      }
      _syncTimer();
    });
  }

  void _next() {
    final d = _data!;
    if (widget.sceneId != null) {
      setState(() => _finished = true);
      return;
    }
    final pool = widget.sceneIds == null
        ? d.scenes
        : [
            for (final id in widget.sceneIds!)
              d.scenes.firstWhere((s) => s.id == id),
          ];
    final left = pool.where((s) => !_played.contains(s.id)).toList();
    setState(() {
      if (left.isEmpty) {
        _finished = true;
      } else {
        _enter(left.first);
      }
    });
  }

  void _again() {
    final d = _data!;
    setState(() {
      _played.clear();
      _results.clear();
      _checksDone = false;
      _learned.clear();
      _hits = 0;
      _finished = false;
      _enter(
        widget.sceneIds == null
            ? d.scenes.first
            : d.scenes.firstWhere((s) => s.id == widget.sceneIds!.first),
      );
    });
  }

  String _phaseText(HeatControlData d, String phase) => d.text(
    const {
      'solid': 'phaseSolid',
      'melting': 'phaseMelting',
      'freezing': 'phaseFreezing',
      'liquid': 'phaseLiquid',
      'boiling': 'phaseBoiling',
      'gas': 'phaseGas',
    }[phase]!,
  );

  /// 非晶体（蜡）没有固定熔点：过了软化参考温度后，按升温过程写「变软 → 变稀 → 全部熔化」，
  /// 不在某个温度突然跳成「液态」。文案键缺失时退回通用说法。
  String _phaseTextFor(HeatControlData d, HeatScene s, CurvePoint p) {
    if (s.substance.crystalline || p.phase != 'liquid') {
      return _phaseText(d, p.phase);
    }
    final rise = p.temp - s.substance.meltPoint;
    final key = rise < 12 ? 'waxSoft' : (rise < 30 ? 'waxThin' : 'waxMelted');
    return d.texts[key] ?? _phaseText(d, p.phase);
  }

  String _goalText(HeatControlData d, HeatScene s) {
    switch (s.kind) {
      case 'noPlateau':
        return d.text('goalNoPlateau', {'t': s.reachTemp.round()});
      case 'keepBoiling':
        return d.text('goalKeepBoiling', {'n': s.holdSteps});
      default:
        return _tx(d, s, 'goalPlateau');
    }
  }

  /// 连错 2 次后的提示线：晶体取熔点/沸点，对应本场景平台所在温度。
  double? _guideTemp(HeatScene s) {
    if (_misses < 2) return null;
    if (s.kind == 'plateau') {
      return s.cooling || s.substance.startTemp < s.substance.meltPoint
          ? s.substance.meltPoint
          : s.substance.boilPoint;
    }
    if (s.kind == 'keepBoiling') return s.substance.boilPoint;
    return null;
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
    final tierKey = const ['tierBasic', 'tierStandard', 'tierAdvanced'][s.tier];
    final last = _curve.last;
    final powerName = _tx(
      d,
      s,
      _power >= 2 ? 'powerBig' : (_power >= 1 ? 'powerSmall' : 'powerOff'),
    );
    final scheme = Theme.of(context).colorScheme;
    return LessonScaffold(
      subject: 'physics',
      title: widget.titleOverride ?? d.text('pageTitle'),
      phase: widget.phase,
      onClose: () => Navigator.of(context).maybePop(),
      report: physicsReportButton(
        targetId: 't4_curve',
        kind: FeedbackTargetKind.game,
        unit: 'u3',
      ),
      body: _finished
          ? ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  d.text('finished', {'n': _hits}),
                  key: const Key('heat-finished'),
                ),
                if (widget.check != null)
                  TemplateChecks(
                    onFirstTry: (r) {
                      if (mounted) {
                        setState(() {
                          _results.addAll(r);
                          _checksDone = true;
                        });
                      }
                    },
                    spec: widget.check!,
                    seed: widget.checkSeed,
                    onPassed: widget.onCheckPassed ?? () {},
                    source: widget.checkSource,
                    mappingSource: widget.checkMappingSource,
                  ),
                const SizedBox(height: 12),
                // 有考验题时，答完才出星级与结算，避免未答先出星。
                if (widget.check == null || _checksDone)
                  PhysicsSettlement(
                    key: const Key('heat-settlement'),
                    results: _results,
                    learned: _learned,
                    onReplay: _again,
                    onBackToLesson: () => Navigator.of(context).maybePop(),
                  ),
              ],
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(_tx(d, s, 'goal')),
                Text(d.text(tierKey), key: const Key('heat-tier')),
                if (!_readOnly)
                  Text(_goalText(d, s), key: const Key('heat-target')),
                const SizedBox(height: 8),
                CustomPaint(
                  key: const Key('heat-curve'),
                  size: const Size(double.infinity, 180),
                  painter: T4CurvePainter(
                    points: _curve,
                    tempMin: s.tempMin,
                    tempMax: s.tempMax,
                    guideTemp: _guideTemp(s),
                    ink: scheme.onSurface,
                    line: scheme.primary,
                    highlight: scheme.tertiary,
                  ),
                ),
                Text(
                  d.text('tempNow', {
                    'name': s.substance.name,
                    'v': last.temp.toStringAsFixed(0),
                    'phase': _phaseTextFor(d, s, last),
                  }),
                  key: const Key('heat-temp'),
                ),
                if (!_started && _powerSeq.isEmpty && !_readOnly)
                  Text(_tx(d, s, 'hintStart'), key: const Key('heat-hint')),
                if (!_readOnly) ...[
                  Text(
                    d.text('powerNow', {'p': powerName}),
                    key: const Key('heat-power'),
                  ),
                  Row(
                    children: [
                      for (final e in [
                        ('heat-big', 'powerBig', 2.0),
                        ('heat-small', 'powerSmall', 1.0),
                        ('heat-off', 'powerOff', 0.0),
                      ])
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: LxButton.secondary(
                              key: Key(e.$1),
                              label: _tx(d, s, e.$2),
                              onPressed: _solved || _asking
                                  ? null
                                  : () => _setPower(e.$3),
                            ),
                          ),
                        ),
                    ],
                  ),
                  LxButton.secondary(
                    key: const Key('heat-pause'),
                    label: d.text(_paused ? 'resume' : 'pause'),
                    expand: false,
                    onPressed: _togglePause,
                  ),
                ],
                const SizedBox(height: 8),
                if (_readOnly)
                  Text(d.text('explain'), key: const Key('heat-explain'))
                else ...[
                  if (_asking) ...[
                    Text(_tx(d, s, 'ask'), key: const Key('heat-ask')),
                    const SizedBox(height: 8),
                    LxButton.secondary(
                      key: const Key('heat-yes'),
                      label: _tx(d, s, 'askYes'),
                      onPressed: () => _answer(true),
                    ),
                    LxButton.secondary(
                      key: const Key('heat-no'),
                      label: _tx(d, s, 'askNo'),
                      onPressed: () => _answer(false),
                    ),
                  ],
                  if (_tip != null) Text(_tip!, key: const Key('heat-tip')),
                  if (_misses >= 2 && _guideTemp(s) != null)
                    Text(d.text('tipHint'), key: const Key('heat-guide-tip')),
                  if (_solved) ...[
                    Text(d.text('solved'), key: const Key('heat-solved')),
                    if (_reason != null && _reason != d.text('solved'))
                      Text(_reason!, key: const Key('heat-reason')),
                    Text(s.explain, key: const Key('heat-lesson')),
                    const SizedBox(height: 8),
                    LxButton.primary(
                      key: const Key('heat-next'),
                      label: d.text('next'),
                      onPressed: _next,
                    ),
                  ],
                ],
              ],
            ),
    );
  }
}

/// 温度—时间曲线：横轴自适应实验时间（不限时），相变平台段加粗高亮。
class T4CurvePainter extends CustomPainter {
  T4CurvePainter({
    required this.points,
    required this.tempMin,
    required this.tempMax,
    required this.ink,
    required this.line,
    required this.highlight,
    this.guideTemp,
  });

  final List<CurvePoint> points;
  final double tempMin;
  final double tempMax;
  final double? guideTemp;
  final Color ink;
  final Color line;
  final Color highlight;

  @override
  void paint(Canvas canvas, Size size) {
    final frame = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawRect(Offset.zero & size, frame);
    canvas.clipRect(Offset.zero & size);
    // 坐标说明：加热前图框是空的，用文字标出纵轴温度、横轴时间（走查：图表空白）。
    void label(String text, Offset at, {bool center = false}) {
      final tp = TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(
            fontFamily: LxTheme.fontFamily,
            color: ink.withValues(alpha: 0.7),
            fontSize: 12,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: size.width - 8);
      tp.paint(canvas, center ? at - Offset(tp.width / 2, tp.height / 2) : at);
    }

    label('${tempMax.round()} ℃', const Offset(6, 4));
    label('${tempMin.round()} ℃', Offset(6, size.height - 18));
    label('时间 →', Offset(size.width - 50, size.height - 18));
    if (points.length < 2) {
      label('点一个火力，温度曲线就从这里画出来', size.center(Offset.zero), center: true);
    }
    final xMax = points.last.t < 30 ? 30.0 : points.last.t + 5;
    Offset at(double t, double temp) => Offset(
      t / xMax * size.width,
      size.height -
          ((temp - tempMin) / (tempMax - tempMin)).clamp(0.0, 1.0) *
              size.height,
    );
    final g = guideTemp;
    if (g != null) {
      final y = at(0, g).dy;
      final p = Paint()
        ..color = highlight
        ..strokeWidth = 1;
      for (var x = 0.0; x < size.width; x += 10) {
        canvas.drawLine(Offset(x, y), Offset(x + 5, y), p);
      }
    }
    for (var i = 1; i < points.length; i++) {
      final plateau =
          points[i].phase == 'melting' ||
          points[i].phase == 'boiling' ||
          points[i].phase == 'freezing';
      canvas.drawLine(
        at(points[i - 1].t, points[i - 1].temp),
        at(points[i].t, points[i].temp),
        Paint()
          ..color = plateau ? highlight : line
          ..strokeWidth = plateau ? 5 : 3
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(T4CurvePainter old) =>
      old.points != points || old.guideTemp != guideTemp;
}
