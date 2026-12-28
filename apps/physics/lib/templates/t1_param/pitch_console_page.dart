// R5 调音台页面（PH-IN-39，依 round2/briefs/r5-pitch-console.md）。
// 玩法：拖频率、振幅两个滑杆，正弦波实时流动；调到目标点「对上了」。
// 无倒计时、无扣分；错了只说原因，可再试；连错 2 次放宽判定。
// 声音：本版不发声（brief 的音阶音频待私有库合成后接入，现为静音退化）。原创内容，自绘。
import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';
import 'package:shared/feedback/feedback.dart' show FeedbackTargetKind;

import '../../feedback_entry.dart';

import '../../core/physics_assets.dart';
import '../../physics_settlement.dart';
import '../template_checks.dart';
import '../template_common.dart';
import 't1_pitch.dart';

class PitchConsolePage extends StatefulWidget {
  const PitchConsolePage({
    super.key,
    this.sceneId,
    this.mode = TemplateMode.practice,
    this.onDone,
    this.source,
    this.check,
    this.onCheckPassed,
    this.checkSource,
    this.checkMappingSource,
    this.titleOverride,
    this.phase = 1,
    this.sceneOrder,
  });

  /// 章 Boss 借用本玩法时，页头换成 Boss 的名字与「闯」阶段；为空用玩法自己的标题。
  final String? titleOverride;
  final int phase;

  /// 场景出场顺序（场景编码）；章 Boss 用它换成自己的开场，不再与练习首屏相同。
  /// 未列出的场景排在后面，保持原顺序。
  final List<String>? sceneOrder;

  /// 过关考验（R10）：给出则一组结束后在结算处接 2–3 道题；为空保持原流程。
  final CheckSpec? check;
  final VoidCallback? onCheckPassed;

  /// 测试注入：考验题库与映射 JSON。
  final String? checkSource;
  final String? checkMappingSource;

  final String? sceneId;
  final TemplateMode mode;
  final TemplateDone? onDone;

  /// 测试可直接注入 JSON 文本；为空则读取资源文件。
  final String? source;

  @override
  State<PitchConsolePage> createState() => _PitchConsolePageState();
}

class _PitchConsolePageState extends State<PitchConsolePage>
    with SingleTickerProviderStateMixin {
  PitchConsoleData? _data;
  Object? _error;
  final Set<String> _played = {};
  // 每个音第一次提交是否就对上（统一结算的星级依据）与讲解。
  final List<bool> _results = [];
  final List<SettlementLearnedItem> _learned = [];
  PitchScene? _scene;
  double _freq = 0;
  double _amp = 0;
  int _misses = 0;
  int _hits = 0;
  bool _solved = false;
  bool _finished = false;
  bool _quizStep = false;
  bool _quizDone = false;
  bool _playing = true;
  String? _tip;
  late final Ticker _ticker;
  double _phase = 0;

  bool get _readOnly => widget.mode == TemplateMode.readOnly;

  @override
  void initState() {
    super.initState();
    // 波形流动只用于显示，循环、不累计、可暂停。
    _ticker = createTicker((e) {
      if (mounted) setState(() => _phase = e.inMilliseconds / 1000.0);
    })..start();
    if (widget.source != null) {
      _init(parsePitchConsoleData(widget.source!));
    } else {
      loadPhysicsString(physicsData('pitch_console.json'))
          .then((s) {
            if (mounted) setState(() => _init(parsePitchConsoleData(s)));
          })
          .catchError((Object e) {
            if (mounted) setState(() => _error = e);
          });
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  List<PitchScene> _scenes(PitchConsoleData d) {
    final order = widget.sceneOrder;
    if (order == null) return d.scenes;
    int rank(PitchScene s) {
      final i = order.indexOf(s.id);
      return i < 0 ? order.length : i;
    }

    return [...d.scenes]..sort((a, b) => rank(a).compareTo(rank(b)));
  }

  void _init(PitchConsoleData d) {
    _data = d;
    final id = widget.sceneId;
    _enter(
      id == null
          ? _scenes(d).first
          : d.scenes.firstWhere(
              (s) => s.id == id,
              orElse: () => _scenes(d).first,
            ),
    );
  }

  void _enter(PitchScene s) {
    _scene = s;
    _freq = s.startFreq;
    _amp = s.startAmp;
    _misses = 0;
    _solved = false;
    _tip = null;
  }

  void _togglePlay() {
    setState(() {
      _playing = !_playing;
      _ticker.muted = !_playing;
    });
  }

  double get _widen => _misses >= 2 ? 1.5 : 1;

  void _submit() {
    final d = _data!;
    final s = _scene!;
    if (pitchSceneHit(s, _freq, _amp, widen: _widen)) {
      setState(() {
        _solved = true;
        _hits++;
        _tip = null;
        _played.add(s.id);
        _results.add(_misses == 0);
        // 同一知识点（如两个「音调」场景）只列一次。
        if (!_learned.any((l) => l.title == s.goalTitle)) {
          _learned.add(
            SettlementLearnedItem(title: s.goalTitle, explanation: s.explain),
          );
        }
      });
      widget.onDone?.call(
        TemplateResult(
          templateId: 't1',
          sceneId: s.id,
          hit: true,
          misses: _misses,
        ),
      );
      return;
    }
    final changed = changedWhat(s.startFreq, s.startAmp, _freq, _amp);
    String tip;
    if (changed == 'none') {
      tip = d.text('tipNone');
    } else if (s.goal == 'pitch' && changed == 'loudness') {
      tip = d.text('tipPitchOnlyLoud');
    } else if (s.goal == 'loudness' && changed == 'pitch') {
      tip = d.text('tipLoudOnlyPitch');
    } else {
      tip = d.text('tipOff');
    }
    final misses = _misses + 1;
    setState(() {
      _misses = misses;
      _tip = tip + (misses >= 2 ? d.text('tipLowered') : '');
    });
  }

  void _next() {
    final d = _data!;
    if (widget.sceneId != null || _hits >= d.groupSize) {
      setState(() {
        _finished = true;
        _quizStep = widget.check != null && !_quizDone;
      });
      return;
    }
    final left = _scenes(d).where((s) => !_played.contains(s.id)).toList();
    if (left.isEmpty) {
      setState(() {
        _finished = true;
        _quizStep = widget.check != null && !_quizDone;
      });
      return;
    }
    setState(() => _enter(left.first));
  }

  void _again() {
    final d = _data!;
    setState(() {
      _played.clear();
      _results.clear();
      _learned.clear();
      _hits = 0;
      _finished = false;
      _quizStep = false;
      _quizDone = false;
      _enter(_scenes(d).first);
    });
  }

  String _goalText(PitchConsoleData d, PitchScene s) {
    final args = <String, Object>{
      'f': s.targetFreq.round(),
      'lo': (s.ampLo * 100).round(),
      'hi': (s.ampHi * 100).round(),
    };
    return d.text(
      const {
        'pitch': 'goalPitch',
        'loudness': 'goalLoudness',
        'both': 'goalBoth',
      }[s.goal]!,
      args,
    );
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
    return LessonScaffold(
      subject: 'physics',
      title: widget.titleOverride ?? d.text('pageTitle'),
      phase: widget.phase,
      onClose: () => Navigator.of(context).maybePop(),
      report: physicsReportButton(
        targetId: 't1_pitch_console',
        kind: FeedbackTargetKind.game,
        unit: 'u2',
      ),
      body: _finished && _quizStep
          ? ListView(
              padding: const EdgeInsets.all(16),
              children: [
                TemplateChecks(
                  onFirstTry: (r) {
                    if (mounted) setState(() => _results.addAll(r));
                  },
                  spec: widget.check!,
                  seed: widget.check!.seed,
                  onPassed: () {
                    widget.onCheckPassed?.call();
                    if (mounted) setState(() => _quizDone = true);
                  },
                  source: widget.checkSource,
                  mappingSource: widget.checkMappingSource,
                ),
                if (_quizDone) ...[
                  const SizedBox(height: 12),
                  LxButton.primary(
                    key: const Key('pitch-quiz-next'),
                    label: '看结算',
                    onPressed: () => setState(() => _quizStep = false),
                  ),
                ],
              ],
            )
          : _finished
          ? ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  d.text('finished', {'n': _hits}),
                  key: const Key('pitch-finished'),
                ),
                const SizedBox(height: 12),
                PhysicsSettlement(
                  key: const Key('pitch-settlement'),
                  results: _results,
                  learned: _learned,
                  summaryLine: d.text('lesson'),
                  nextLabel: '下一步',
                  onNext: () => Navigator.of(context).maybePop(),
                  onReplay: _again,
                  onBackToLesson: () => Navigator.of(context).maybePop(),
                ),
              ],
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(d.text('goal')),
                Text(d.text(tierKey), key: const Key('pitch-tier')),
                if (!_readOnly)
                  Text(_goalText(d, s), key: const Key('pitch-target')),
                const SizedBox(height: 8),
                CustomPaint(
                  key: const Key('pitch-wave'),
                  size: const Size(double.infinity, 120),
                  painter: PitchWavePainter(
                    freq: _freq,
                    amp: _amp,
                    phase: _phase,
                    ink: Theme.of(context).colorScheme.onSurface,
                    accent: Theme.of(context).colorScheme.primary,
                    targetFreq: (_readOnly || s.goal == 'loudness')
                        ? null
                        : s.targetFreq,
                  ),
                ),
                LxButton.secondary(
                  key: const Key('pitch-pause'),
                  label: d.text(_playing ? 'pause' : 'resume'),
                  expand: false,
                  onPressed: _togglePlay,
                ),
                const SizedBox(height: 8),
                Text(
                  d.text('freqLabel', {'v': _freq.round()}),
                  key: const Key('pitch-freq-readout'),
                ),
                Slider(
                  key: const Key('pitch-freq'),
                  min: s.freqMin,
                  max: s.freqMax,
                  value: _freq.clamp(s.freqMin, s.freqMax),
                  onChanged: _solved ? null : (v) => setState(() => _freq = v),
                ),
                Text(
                  d.text('ampLabel', {'p': (_amp * 100).round()}),
                  key: const Key('pitch-amp-readout'),
                ),
                Slider(
                  key: const Key('pitch-amp'),
                  min: 0,
                  max: 1,
                  value: _amp.clamp(0.0, 1.0),
                  onChanged: _solved ? null : (v) => setState(() => _amp = v),
                ),
                const SizedBox(height: 8),
                if (_readOnly)
                  Text(d.text('explain'), key: const Key('pitch-explain'))
                else ...[
                  if (!_solved)
                    LxButton.primary(
                      key: const Key('pitch-submit'),
                      label: d.text('submit'),
                      onPressed: _submit,
                    ),
                  if (_tip != null) Text(_tip!, key: const Key('pitch-tip')),
                  if (_solved) ...[
                    Text(d.text('solved'), key: const Key('pitch-solved')),
                    Text(s.explain, key: const Key('pitch-reason')),
                    Text(d.text('lesson'), key: const Key('pitch-lesson')),
                    const SizedBox(height: 8),
                    LxButton.primary(
                      key: const Key('pitch-next'),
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

/// 正弦波：频率越高越密，振幅越大越高；[phase]（秒）只用于流动显示。
class PitchWavePainter extends CustomPainter {
  PitchWavePainter({
    required this.freq,
    required this.amp,
    required this.phase,
    required this.ink,
    required this.accent,
    this.targetFreq,
  });

  /// 目标音的频率：给出则画一条淡色参照波，让学生看着「对齐」。
  final double? targetFreq;
  final double freq;
  final double amp;
  final double phase;
  final Color ink;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    canvas.clipRect(Offset.zero & size);
    final mid = size.height / 2;
    final cycles = freq / 100; // 示意：每 100 Hz 画面里一个完整波
    final tf = targetFreq;
    if (tf != null) {
      final ghost = Path();
      for (var x = 0.0; x <= size.width; x += 2) {
        final t = x / size.width;
        final y =
            mid -
            math.sin(2 * math.pi * ((tf / 100) * t - phase * 0.5)) *
                0.5 *
                (size.height / 2 - 6);
        x == 0 ? ghost.moveTo(x, y) : ghost.lineTo(x, y);
      }
      canvas.drawPath(
        ghost,
        Paint()
          ..color = ink.withValues(alpha: 0.25)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
    final path = Path();
    for (var x = 0.0; x <= size.width; x += 2) {
      final t = x / size.width;
      final y =
          mid -
          math.sin(2 * math.pi * (cycles * t - phase * 0.5)) *
              amp *
              (size.height / 2 - 6);
      x == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
  }

  @override
  bool shouldRepaint(PitchWavePainter old) =>
      old.freq != freq ||
      old.amp != amp ||
      old.phase != phase ||
      old.targetFreq != targetFreq;
}
