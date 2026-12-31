// 第二章「调音台」升级（PH-IN-108）：先自己拖滑块改频率看波形，再听两个音选更高、比响度、辨音色。
// 每关只变一个量；音量有上限；答错小人变愁脸、按钮变红，约 2 秒后可立即再答，不扣分；
// 没有声音时用波形与文字对照代替，不依赖声音通关。数据来自 pitchstudio-ch02.json。
import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared/feedback/feedback.dart' show FeedbackTargetKind;
import 'package:shared/widgets/widgets.dart';

import '../core/physics_assets.dart';
import '../feedback_entry.dart';
import '../physics_settlement.dart';
import 'tone_synth.dart';

class StudioLevel {
  StudioLevel(this.raw);
  final Map<String, dynamic> raw;
  String get kind => raw['kind'] as String;
  String get title => raw['title'] as String;
  String get learn => raw['learn'] as String;
  String get why => raw['why'] as String;
  List<Map<String, dynamic>> get rounds => [
    for (final r in (raw['rounds'] as List? ?? const []))
      (r as Map).cast<String, dynamic>(),
  ];
}

class PitchStudioData {
  PitchStudioData._(this.title, this.texts, this.levels, this.learn);
  final String title;
  final Map<String, dynamic> texts;
  final List<StudioLevel> levels;
  final String learn;

  String text(String k, [Map<String, Object> args = const {}]) {
    var t = texts[k] as String;
    args.forEach((a, v) => t = t.replaceAll('{$a}', '$v'));
    return t;
  }

  factory PitchStudioData.parse(String source) {
    final j = jsonDecode(source) as Map<String, dynamic>;
    final levels = [
      for (final l in (j['levels'] as List).cast<Map<String, dynamic>>())
        StudioLevel(l),
    ];
    for (final l in levels) {
      switch (l.kind) {
        case 'tune':
          if ((l.raw['goalDelta'] as num) <= 0) {
            throw const FormatException('goalDelta 要大于 0');
          }
        case 'pitch':
          for (final r in l.rounds) {
            if (r['a'] == r['b']) throw const FormatException('两个音频率相同，无法比较');
          }
        case 'loud':
          for (final r in l.rounds) {
            if (r['a'] == r['b']) throw const FormatException('两个音振幅相同，无法比较');
          }
        case 'timbre':
          for (final r in l.rounds) {
            Timbre.values.byName(r['target'] as String);
          }
        default:
          throw FormatException('未知关卡类型 ${l.kind}');
      }
    }
    return PitchStudioData._(
      j['title'] as String,
      j['texts'] as Map<String, dynamic>,
      levels,
      j['learn'] as String,
    );
  }
}

class PitchStudioLoader extends StatefulWidget {
  const PitchStudioLoader({super.key});

  @override
  State<PitchStudioLoader> createState() => _PitchStudioLoaderState();
}

class _PitchStudioLoaderState extends State<PitchStudioLoader> {
  Future<PitchStudioData>? _f;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _f ??= DefaultAssetBundle.of(context)
        .loadString(physicsData('pitchstudio-ch02.json'))
        .then(PitchStudioData.parse);
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<PitchStudioData>(
    future: _f,
    builder: (context, s) => s.hasData
        ? PitchStudioPage(data: s.data!)
        : LessonScaffold(
            subject: 'physics',
            title: '',
            phase: 1,
            onClose: () => Navigator.of(context).maybePop(),
            body: Center(
              child: s.hasError
                  ? const Text('关卡数据读取失败，请稍后再试。')
                  : const CircularProgressIndicator(),
            ),
          ),
  );
}

class PitchStudioPage extends StatefulWidget {
  const PitchStudioPage({
    super.key,
    required this.data,
    this.sink,
    this.wrongLock = const Duration(seconds: 2),
  });

  final PitchStudioData data;

  /// 测试注入；为空用 audioplayers（失败静默）。
  final ToneSink? sink;

  /// 答错后锁住答案的时间（约 2 秒）。
  final Duration wrongLock;

  @override
  State<PitchStudioPage> createState() => _PitchStudioPageState();
}

class _PitchStudioPageState extends State<PitchStudioPage>
    with SingleTickerProviderStateMixin {
  late final ToneSink _sink = widget.sink ?? AudioToneSink();
  late final AnimationController _anim = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 2),
  )..repeat();
  int _li = 0; // 关
  int _ri = 0; // 关内第几题
  double _freq = 0;
  bool _heard = false;
  bool _solved = false;
  bool _wrongOnce = false;
  bool _locked = false;
  String? _wrongId;
  bool _playing = false;
  Timer? _lock;
  Timer? _playTimer;
  final List<bool> _first = [];

  PitchStudioData get _d => widget.data;
  bool get _finished => _li >= _d.levels.length;
  StudioLevel get _lv => _d.levels[_li];
  Map<String, dynamic> get _round => _lv.rounds[_ri];

  @override
  void initState() {
    super.initState();
    _enterLevel();
  }

  @override
  void dispose() {
    _lock?.cancel();
    _playTimer?.cancel();
    _anim.dispose();
    if (widget.sink == null) _sink.dispose();
    super.dispose();
  }

  void _enterLevel() {
    _ri = 0;
    _resetRound();
    if (!_finished && _lv.kind == 'tune') {
      _freq = (_lv.raw['startFreq'] as num).toDouble();
    }
  }

  void _resetRound() {
    _heard = false;
    _solved = false;
    _wrongOnce = false;
    _locked = false;
    _wrongId = null;
  }

  Future<void> _tone(double freq, double amp, Timbre timbre) async {
    setState(() {
      _playing = true;
      _heard = true;
    });
    _playTimer?.cancel();
    _playTimer = Timer(const Duration(milliseconds: 750), () {
      if (mounted) setState(() => _playing = false);
    });
    await _sink.play(synthWav(freq: freq, amp: amp, timbre: timbre));
  }

  void _answer(String id, bool correct, {bool lock = true}) {
    if (_locked || _solved) return;
    setState(() {
      if (correct) {
        _solved = true;
        _wrongId = null;
        _first.add(!_wrongOnce);
      } else {
        _wrongOnce = true;
        _locked = lock;
        _wrongId = id;
      }
    });
    if (!correct && lock) {
      _lock?.cancel();
      _lock = Timer(widget.wrongLock, () {
        if (mounted) setState(() => _locked = false);
      });
    }
  }

  void _checkTune() {
    final lv = _lv.raw;
    final ok = _freq >= (lv['startFreq'] as num) + (lv['goalDelta'] as num);
    if (ok && !_heard) {
      // 调好后要听一下再过关（静音时点「听一听」也算，波形同样会变）。
      setState(() => _wrongId = 'heard');
      return;
    }
    _answer('tune', ok, lock: false); // 滑块题没有答案按钮，不需要等 2 秒
  }

  void _next() {
    setState(() {
      final rounds = _lv.rounds;
      if (_lv.kind != 'tune' && _ri + 1 < rounds.length) {
        _ri++;
        _resetRound();
      } else {
        _li++;
        if (!_finished) _enterLevel();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return LessonScaffold(
      subject: 'physics',
      title: _d.title,
      phase: 1,
      onClose: () => Navigator.of(context).maybePop(),
      report: physicsReportButton(
        targetId: 'ch02_pitch_studio',
        kind: FeedbackTargetKind.game,
        unit: 'u2',
      ),
      body: _finished ? _summary() : _play(),
    );
  }

  Widget _summary() => PhysicsSettlement(
    key: const Key('studio-settlement'),
    results: List.of(_first),
    summaryLine: _d.text('summary', {
      'correct': _first.where((x) => x).length,
      'total': _first.length,
    }),
    learned: [
      for (final l in _d.levels)
        SettlementLearnedItem(title: l.title, explanation: l.why),
    ],
    onNext: () => Navigator.of(context).maybePop(),
    onBackToLesson: () => Navigator.of(context).maybePop(),
  );

  Widget _face() {
    final face = _wrongId != null && _wrongId != 'heard' && !_solved
        ? '😟'
        : (_solved ? '😄' : (_playing ? '😮' : '🙂'));
    return AnimatedContainer(
      key: const Key('studio-face'),
      duration: const Duration(milliseconds: 150),
      width: 64,
      height: 64,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: const Color(0xFFFFF3CD),
        border: Border.all(
          color: _playing ? const Color(0xFFFFB300) : Colors.transparent,
          width: 5,
        ),
      ),
      child: Text(face, style: const TextStyle(fontSize: 32)),
    );
  }

  Widget _wave(double freq, double amp, Timbre timbre, {String? label}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label != null)
          Text(
            label,
            style: const TextStyle(fontSize: 12, color: Color(0xFF757575)),
          ),
        Container(
          height: 80,
          width: double.infinity,
          decoration: BoxDecoration(
            color: const Color(0xFF10223A),
            borderRadius: BorderRadius.circular(10),
          ),
          child: AnimatedBuilder(
            animation: _anim,
            builder: (_, _) => CustomPaint(
              painter: StudioWavePainter(freq, amp, timbre, _anim.value),
            ),
          ),
        ),
      ],
    );
  }

  Widget _play() {
    final lv = _lv;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            _face(),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                '${_d.text('progress', {'n': _li + 1, 'total': _d.levels.length})} · ${lv.title}\n${lv.learn}',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          _d.text('muted'),
          style: const TextStyle(fontSize: 12, color: Color(0xFF757575)),
        ),
        const SizedBox(height: 10),
        switch (lv.kind) {
          'tune' => _tune(),
          'pitch' => _pitch(),
          'loud' => _loud(),
          _ => _timbre(),
        },
        const SizedBox(height: 12),
        if (_wrongId != null &&
            _wrongId != 'heard' &&
            _wrongId != 'tune' &&
            !_solved)
          Text(
            _locked
                ? '${_d.text('wrongTip')}${_d.text('retryWait')}'
                : _d.text('wrongTip'),
            key: const Key('studio-wrong'),
            style: const TextStyle(color: Color(0xFFC62828)),
          ),
        if (_solved)
          Text(
            lv.why,
            key: const Key('studio-right'),
            style: const TextStyle(color: Color(0xFF2E7D32)),
          ),
        const SizedBox(height: 8),
        if (_solved)
          LxButton.primary(
            key: const Key('studio-next'),
            onPressed: _next,
            label: _lv.kind != 'tune' && _ri + 1 < _lv.rounds.length
                ? _d.text('nextRound')
                : _d.text('next'),
          ),
      ],
    );
  }

  Widget _tune() {
    final lv = _lv.raw;
    final min = (lv['minFreq'] as num).toDouble(),
        max = (lv['maxFreq'] as num).toDouble();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(lv['prompt'] as String),
        const SizedBox(height: 8),
        _wave(_freq, 0.7, Timbre.flute),
        Text(
          _d.text('freqLabel', {'v': _freq.round()}),
          key: const Key('studio-freq'),
        ),
        Slider(
          key: const Key('studio-slider'),
          min: min,
          max: max,
          value: _freq.clamp(min, max),
          onChanged: _solved ? null : (v) => setState(() => _freq = v),
        ),
        Row(
          children: [
            Expanded(
              child: LxButton.secondary(
                key: const Key('studio-listen'),
                onPressed: () => _tone(_freq, 0.6, Timbre.flute),
                label: _d.text('listen'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: LxButton.primary(
                key: const Key('studio-check'),
                onPressed: _solved ? null : _checkTune,
                label: _d.text('check'),
              ),
            ),
          ],
        ),
        if (_wrongId == 'heard' && !_solved)
          Semantics(
            liveRegion: true,
            child: Text(
              _d.text('tuneNeedHear'),
              key: const Key('studio-need-hear'),
              style: const TextStyle(color: Color(0xFF1565C0)),
            ),
          ),
        if (_wrongId == 'tune')
          Semantics(
            liveRegion: true,
            child: Text(
              _d.text('tuneTooLow'),
              key: const Key('studio-wrong'),
              style: const TextStyle(color: Color(0xFFC62828)),
            ),
          ),
      ],
    );
  }

  Widget _twoTones({
    required double fa,
    required double aa,
    required double fb,
    required double ab,
    required List<(String id, String label, bool correct)> options,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(_d.text('round', {'n': _ri + 1, 'total': _lv.rounds.length})),
        const SizedBox(height: 6),
        _wave(fa, aa, Timbre.flute, label: '${_d.text('wave')} 1'),
        const SizedBox(height: 6),
        _wave(fb, ab, Timbre.flute, label: '${_d.text('wave')} 2'),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: LxButton.secondary(
                key: const Key('studio-listen-a'),
                onPressed: () => _tone(fa, aa, Timbre.flute),
                label: _d.text('listenA'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: LxButton.secondary(
                key: const Key('studio-listen-b'),
                onPressed: () => _tone(fb, ab, Timbre.flute),
                label: _d.text('listenB'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        for (final o in options)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _answerBtn(o.$1, o.$2, o.$3),
          ),
      ],
    );
  }

  Widget _answerBtn(String id, String label, bool correct) {
    final wrong = _wrongId == id;
    final right = _solved && correct;
    return GestureDetector(
      key: Key('studio-ans-$id'),
      onTap: () => _answer(id, correct),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: right
              ? const Color(0xFFDFF5E1)
              : (wrong ? const Color(0xFFFFE3E0) : const Color(0xFFE3F2FD)),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: wrong ? const Color(0xFFC62828) : const Color(0xFF90A4AE),
            width: wrong ? 2.5 : 1.5,
          ),
        ),
        child: Text(label),
      ),
    );
  }

  Widget _pitch() {
    final r = _round;
    final fa = (r['a'] as num).toDouble(), fb = (r['b'] as num).toDouble();
    return _twoTones(
      fa: fa,
      aa: 0.6,
      fb: fb,
      ab: 0.6,
      options: [
        ('higher', _d.text('higher'), fb > fa),
        ('lower', _d.text('lower'), fb < fa),
      ],
    );
  }

  Widget _loud() {
    final r = _round;
    final f = (_lv.raw['freq'] as num).toDouble();
    final aa = (r['a'] as num).toDouble(), ab = (r['b'] as num).toDouble();
    return _twoTones(
      fa: f,
      aa: aa,
      fb: f,
      ab: ab,
      options: [
        ('first', _d.text('louder'), aa > ab),
        ('second', _d.text('softer'), ab > aa),
      ],
    );
  }

  Widget _timbre() {
    final f = (_lv.raw['freq'] as num).toDouble();
    final target = Timbre.values.byName(_round['target'] as String);
    final names = _d.texts['timbreNames'] as Map<String, dynamic>;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(_d.text('round', {'n': _ri + 1, 'total': _lv.rounds.length})),
        Text(_d.text('tryEach')),
        const SizedBox(height: 6),
        for (final t in Timbre.values)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              children: [
                SizedBox(
                  width: 110,
                  child: LxButton.secondary(
                    key: Key('studio-ref-${t.name}'),
                    onPressed: () => _tone(f, 0.6, t),
                    label: (names[t.name] as String).split('（').first,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(child: SizedBox(height: 44, child: _miniWave(f, t))),
              ],
            ),
          ),
        const Divider(),
        Text(_d.text('mystery')),
        _wave(f, 0.6, target, label: _d.text('wave')),
        const SizedBox(height: 6),
        LxButton.secondary(
          key: const Key('studio-listen-mystery'),
          onPressed: () => _tone(f, 0.6, target),
          label: _d.text('listen'),
        ),
        const SizedBox(height: 8),
        Text(_d.text('pickTimbre')),
        const SizedBox(height: 6),
        for (final t in Timbre.values)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _answerBtn(t.name, names[t.name] as String, t == target),
          ),
      ],
    );
  }

  Widget _miniWave(double f, Timbre t) => Container(
    decoration: BoxDecoration(
      color: const Color(0xFF10223A),
      borderRadius: BorderRadius.circular(8),
    ),
    child: CustomPaint(painter: StudioWavePainter(f, 0.6, t, 0)),
  );
}

/// 波形：横向画出固定时长内的波，频率越高越密，振幅越大越高；流动只用于显示。
class StudioWavePainter extends CustomPainter {
  StudioWavePainter(this.freq, this.amp, this.timbre, this.flow);
  final double freq;
  final double amp;
  final Timbre timbre;
  final double flow;

  /// 画面显示的时间长度（秒），频率 220 时约 4 个周期。
  static const double span = 0.02;

  @override
  void paint(Canvas canvas, Size size) {
    final cy = size.height / 2;
    final path = Path();
    final h = size.height * 0.42 * amp.clamp(0.0, 1.0);
    for (var x = 0.0; x <= size.width; x += 2) {
      final t = x / size.width * span + flow * span;
      final y = cy - waveAt(t, freq, timbre) * h;
      x == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
    }
    canvas.drawLine(
      Offset(0, cy),
      Offset(size.width, cy),
      Paint()..color = const Color(0x44FFFFFF),
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFFFFD54F)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2,
    );
  }

  @override
  bool shouldRepaint(StudioWavePainter old) =>
      old.freq != freq ||
      old.amp != amp ||
      old.timbre != timbre ||
      old.flow != flow;
}
