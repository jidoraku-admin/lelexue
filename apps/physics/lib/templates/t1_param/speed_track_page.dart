// R3 赛道测速场页面（PH-IN-39，依 round2/briefs/r3-speed-track.md 的测速场部分）。
// 玩法：拖终点旗 → 读路程 s 与秒表 t → 填速度并选单位。无倒计时、无扣分；
// 错了只说原因，可再试；连错 2 次降一档。原创内容，CustomPainter 自绘。
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';
import 'package:shared/feedback/feedback.dart' show FeedbackTargetKind;

import '../../feedback_entry.dart';

import '../../core/physics_assets.dart';
import '../../core/speed_answer.dart';
import '../../physics_settlement.dart';
import '../template_checks.dart';
import '../template_common.dart';
import 'speed_track_data.dart';
import 't1_speed.dart';

class SpeedTrackPage extends StatefulWidget {
  const SpeedTrackPage({
    super.key,
    this.sceneId,
    this.mode = TemplateMode.practice,
    this.onDone,
    this.source,
    this.check,
    this.onCheckPassed,
    this.checkSource,
    this.checkMappingSource,
  });

  /// 过关考验（R10）：给出则一组结束后在结算处接 2–3 道题；为空保持原流程。
  final CheckSpec? check;
  final VoidCallback? onCheckPassed;

  /// 测试注入：考验题库与映射 JSON。
  final String? checkSource;
  final String? checkMappingSource;

  /// 指定则只玩该场景（只读学习版常用）；为空按数据顺序出一组。
  final String? sceneId;
  final TemplateMode mode;
  final TemplateDone? onDone;

  /// 测试可直接注入 JSON 文本；为空则读取资源文件。
  final String? source;

  @override
  State<SpeedTrackPage> createState() => _SpeedTrackPageState();
}

class _SpeedTrackPageState extends State<SpeedTrackPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _run = AnimationController(vsync: this)
    ..addStatusListener((st) {
      if (st == AnimationStatus.completed && mounted) {
        setState(() => _ran = true);
      }
    });
  SpeedTrackData? _data;
  Object? _error;
  final Set<String> _played = {};
  SpeedTrackScene? _scene;
  double _flag = 0;
  // 拖动时累计的未取整位置：每次移动只有几个像素，直接取整会一直原地不动。
  double _flagRaw = 0;
  SpeedUnit _unit = SpeedUnit.metersPerSecond;
  final _input = TextEditingController();
  int _misses = 0;
  int _hits = 0;
  final List<bool> _results = [];
  final List<SettlementLearnedItem> _learned = [];
  bool _solved = false;
  bool _finished = false;
  // 小车跑到旗子处、秒表停住后，才显示秒表读数（学生要自己放车、自己读表）。
  bool _ran = false;
  String? _tip;

  bool get _readOnly => widget.mode == TemplateMode.readOnly;

  @override
  void initState() {
    super.initState();
    if (widget.source != null) {
      _init(parseSpeedTrackData(widget.source!));
    } else {
      loadPhysicsString(physicsData('speed_track.json'))
          .then((s) {
            if (mounted) setState(() => _init(parseSpeedTrackData(s)));
          })
          .catchError((Object e) {
            if (mounted) setState(() => _error = e);
          });
    }
  }

  @override
  void dispose() {
    _run.dispose();
    _input.dispose();
    super.dispose();
  }

  void _init(SpeedTrackData d) {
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

  void _enter(SpeedTrackScene s) {
    _scene = s;
    _run.stop();
    _run.value = 0;
    _ran = false;
    _flag = 0;
    _flagRaw = 0;
    _unit = SpeedUnit.metersPerSecond;
    _input.clear();
    _misses = 0;
    _solved = false;
    _tip = null;
  }

  double get _time => stopwatchTime(_flag, _scene!.speed);

  void _drag(double dx, double width) {
    final len = _scene!.trackLength;
    final raw = (_flagRaw + dx / width * len).clamp(0.0, len);
    _flagRaw = raw;
    _run.stop();
    _run.value = 0;
    _ran = false;
    setState(() => _flag = raw.round().clamp(0, len.floor()).toDouble());
  }

  /// 放小车跑一趟：小车从起点跑到旗子处，动画时长随秒表读数缩放（0.6–3 秒）。
  void _runCar() {
    if (_flag <= 0) return _miss(_data!.text('tipFlag'));
    _run.duration = Duration(
      milliseconds: (_time * 400).clamp(600, 3000).round(),
    );
    _run.forward(from: 0);
  }

  void _miss(String tip) {
    final s = _scene!;
    final misses = _misses + 1;
    final lowered = tierAfterMissesGeneric(s.tier, misses) != s.tier;
    setState(() {
      _misses = misses;
      _tip = tip + (lowered ? _data!.text('tipLowered') : '');
    });
  }

  void _submit() {
    final d = _data!;
    final s = _scene!;
    final value = double.tryParse(_input.text.trim());
    if (_flag <= 0) return _miss(d.text('tipFlag'));
    if (value == null) return _miss(d.text('tipValue'));
    final ok = judgeSpeedValue(value, _unit, s.speed) == SpeedJudgement.correct;
    if (ok && _unit == s.askUnit) {
      setState(() {
        _solved = true;
        _hits++;
        _tip = null;
        _played.add(s.id);
        _results.add(_misses == 0);
        _learned.add(
          SettlementLearnedItem(
            title: '测速：小车速度 ${_fmt(s.speed)} m/s',
            explanation: d.text('explain', {
              's': _fmt(_flag),
              't': _fmt(_time),
              'v': _fmt(s.speed),
            }),
          ),
        );
      });
      widget.onDone?.call(
        TemplateResult(
          templateId: 't1',
          sceneId: s.id,
          hit: true,
          misses: _misses,
        ),
      );
    } else if (ok) {
      _miss(d.text('tipUnit'));
    } else {
      _miss(d.text('tipValue'));
    }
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
      _learned.clear();
      _hits = 0;
      _finished = false;
      _enter(d.scenes.first);
    });
  }

  String _fmt(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2);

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
    return LessonScaffold(
      subject: 'physics',
      title: d.text('pageTitle'),
      phase: 1,
      onClose: () => Navigator.of(context).maybePop(),
      report: physicsReportButton(
        targetId: 't1_speed_track',
        kind: FeedbackTargetKind.game,
        unit: 'u1',
      ),
      body: _finished
          ? ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  d.text('finished', {'n': _hits}),
                  key: const Key('st-finished'),
                ),
                if (widget.check != null)
                  TemplateChecks(
                    onFirstTry: (r) {
                    if (mounted) setState(() => _results.addAll(r));
                  },
                  spec: widget.check!,
                    onPassed: widget.onCheckPassed ?? () {},
                    source: widget.checkSource,
                    mappingSource: widget.checkMappingSource,
                  ),
                const SizedBox(height: 12),
                PhysicsSettlement(
                  key: const Key('st-settlement'),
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
                Text(d.text('goal')),
                Text(d.text(tierKey), key: const Key('st-tier')),
                const SizedBox(height: 8),
                Text(d.text('dragHint')),
                const SizedBox(height: 8),
                LayoutBuilder(
                  builder: (context, c) => GestureDetector(
                    key: const Key('st-track'),
                    onHorizontalDragUpdate: _solved
                        ? null
                        : (e) => _drag(e.delta.dx, c.maxWidth),
                    child: AnimatedBuilder(
                      animation: _run,
                      builder: (context, _) => CustomPaint(
                        size: Size(c.maxWidth, 80),
                        painter: _TrackPainter(
                          length: s.trackLength,
                          flag: _flag,
                          car: _flag * _run.value,
                          ink: Theme.of(context).colorScheme.onSurface,
                          accent: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                    ),
                  ),
                ),
                if (!_solved)
                  LxButton.secondary(
                    key: const Key('st-run'),
                    label: d.text('run'),
                    expand: false,
                    onPressed: _runCar,
                  ),
                Text(
                  d.text('progress', {'n': _hits, 'm': d.groupSize}),
                  key: const Key('st-progress'),
                ),
                Text(
                  _ran || _solved
                      ? d.text('measured', {'s': _fmt(_flag), 't': _fmt(_time)})
                      : d.text('measuredWait', {'s': _fmt(_flag)}),
                  key: const Key('st-measured'),
                ),
                const SizedBox(height: 8),
                if (_readOnly)
                  Text(
                    d.text('explain', {
                      's': _fmt(_flag),
                      't': _fmt(_time),
                      'v': _fmt(s.speed),
                    }),
                    key: const Key('st-explain'),
                  )
                else ...[
                  Text(
                    d.text(
                      s.askUnit == SpeedUnit.metersPerSecond
                          ? 'askMps'
                          : 'askKmh',
                    ),
                  ),
                  Text(d.text('answerLabel')),
                  TextField(
                    key: const Key('st-input'),
                    controller: _input,
                    enabled: !_solved,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      for (final u in SpeedUnit.values) ...[
                        _unit == u
                            ? LxButton.primary(
                                key: Key('st-unit-${u.name}'),
                                label: d.text(_unitKey(u)),
                                expand: false,
                                onPressed: _solved ? null : () {},
                              )
                            : LxButton.secondary(
                                key: Key('st-unit-${u.name}'),
                                label: d.text(_unitKey(u)),
                                expand: false,
                                onPressed: _solved
                                    ? null
                                    : () => setState(() => _unit = u),
                              ),
                        const SizedBox(width: 8),
                      ],
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (!_solved)
                    LxButton.primary(
                      key: const Key('st-submit'),
                      label: d.text('submit'),
                      onPressed: _submit,
                    ),
                  if (_tip != null) Text(_tip!, key: const Key('st-tip')),
                  if (_solved) ...[
                    Text(d.text('solved'), key: const Key('st-solved')),
                    Text(d.text('lesson'), key: const Key('st-lesson')),
                    const SizedBox(height: 8),
                    LxButton.primary(
                      key: const Key('st-next'),
                      label: (widget.sceneId != null || _hits >= d.groupSize)
                          ? d.text('toSettle')
                          : d.text('again'),
                      onPressed: _next,
                    ),
                  ],
                ],
              ],
            ),
    );
  }

  String _unitKey(SpeedUnit u) =>
      u == SpeedUnit.metersPerSecond ? 'unitMps' : 'unitKmh';
}

class _TrackPainter extends CustomPainter {
  _TrackPainter({
    required this.length,
    required this.flag,
    required this.car,
    required this.ink,
    required this.accent,
  });

  final double length;
  final double flag;
  final double car;
  final Color ink;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    double x(double m) => m / length * size.width;
    const y = 56.0;
    final line = Paint()
      ..color = ink
      ..strokeWidth = 1;
    canvas.drawLine(const Offset(0, y), Offset(size.width, y), line);
    // 刻度每隔 step 米一格并标数字（至少 4 格、至多 8 格），旗位置才读得出来。
    var step = 1;
    for (final c in const [1, 2, 5, 10, 20, 25, 50]) {
      step = c;
      if (length / c <= 8) break;
    }
    for (var m = 0; m <= length.floor(); m += step) {
      final tx = x(m.toDouble());
      canvas.drawLine(Offset(tx, y), Offset(tx, y + 8), line);
      final tp = TextPainter(
        text: TextSpan(
          text: '$m',
          style: TextStyle(
            fontFamily: LxTheme.fontFamily,
            color: ink,
            fontSize: 11,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final dx = (tx - tp.width / 2).clamp(0.0, size.width - tp.width);
      tp.paint(canvas, Offset(dx, y + 10));
    }
    // 小车（起点处的小方块）与终点旗。
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x(car), y - 22, 28, 18),
        const Radius.circular(4),
      ),
      Paint()..color = accent.withValues(alpha: 0.7),
    );
    final fx = x(flag);
    final pole = Paint()
      ..color = accent
      ..strokeWidth = 2;
    canvas.drawLine(Offset(fx, y), Offset(fx, 8), pole);
    canvas.drawPath(
      Path()
        ..moveTo(fx, 8)
        ..lineTo(fx + 16, 14)
        ..lineTo(fx, 20)
        ..close(),
      Paint()..color = accent,
    );
  }

  @override
  bool shouldRepaint(_TrackPainter old) =>
      old.flag != flag || old.car != car || old.length != length;
}
