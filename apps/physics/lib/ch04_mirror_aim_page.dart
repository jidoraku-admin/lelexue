// 第四章「转镜子引光」玩法页（PH-IN-82，原创）：点镜子旋转，点「发射光线」看光路折向目标。
// 光路按反射定律真实计算；画出法线并标出入射角与反射角；不计步数、不计时。
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';
import 'package:shared/feedback/feedback.dart' show FeedbackTargetKind;

import 'feedback_entry.dart';

import 'audio/audio_sfx_player.dart';
import 'audio/sfx_cues.dart';
import 'ch04_mirror_aim_logic.dart';
import 'mastery/physics_settlement.dart';

class Ch04MirrorAimPage extends StatefulWidget {
  const Ch04MirrorAimPage({super.key, this.levels = aimLevels, this.sfx});

  final List<AimLevel> levels;

  /// 音效播放器；为空时用默认的 AudioSfxPlayer（失败静默）。
  final SfxPlayer? sfx;

  @override
  State<Ch04MirrorAimPage> createState() => _Ch04MirrorAimPageState();
}

class _Ch04MirrorAimPageState extends State<Ch04MirrorAimPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _glow = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);
  late final AudioSfxPlayer? _ownSfx = widget.sfx == null
      ? AudioSfxPlayer()
      : null;
  SfxPlayer get _sfx => widget.sfx ?? _ownSfx!;
  bool _rotatedOnce = false;

  @override
  void dispose() {
    _glow.dispose();
    _ownSfx?.dispose();
    super.dispose();
  }

  /// 第一关的一指教学：先指向「转镜子」，转过后指向「发射光线」。
  Widget _guide(String which, Widget child) {
    final show =
        _level == 0 &&
        (which == 'rotate' ? !_rotatedOnce : _rotatedOnce && !_fired);
    if (!show) return child;
    return AnimatedBuilder(
      animation: _glow,
      builder: (_, c) => Container(
        key: Key('aim-guide-$which'),
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: const Color(0xFFFFB300)
                .withValues(alpha: 0.4 + 0.6 * _glow.value),
            width: 3,
          ),
        ),
        child: c,
      ),
      child: child,
    );
  }

  int _level = 0;
  late List<int> _surfaces = _initial();
  bool _fired = false;
  bool _hit = false;
  // 每关第一次发射是否命中（PH-IN-83：结算页星级随首次正确率）。
  final List<bool> _firstTry = [];
  bool _firedThisLevel = false;

  AimLevel get _cur => widget.levels[_level];

  List<int> _initial() => [
    for (final m in widget.levels[_level].mirrors) m.initial,
  ];

  void _rotate(int i) => setState(() {
    _surfaces = [..._surfaces]..[i] = nextOption(_cur.mirrors[i], _surfaces[i]);
    _fired = false;
    _hit = false;
    _rotatedOnce = true;
  });

  void _fire() => setState(() {
    _fired = true;
    _hit = hitsTarget(_cur, _surfaces);
    if (!_firedThisLevel) {
      _firedThisLevel = true;
      _firstTry.add(_hit);
    }
    _sfx.play(_hit ? SfxCue.correct : SfxCue.wrong);
  });

  void _next() => setState(() {
    _level++;
    _firedThisLevel = false;
    if (_level < widget.levels.length) {
      _surfaces = _initial();
    } else {
      _sfx.play(SfxCue.levelPass);
    }
    _fired = false;
    _hit = false;
  });

  @override
  Widget build(BuildContext context) {
    final done = _level >= widget.levels.length;
    return LessonScaffold(
      subject: 'physics',
      title: '转镜子引光',
      phase: 1,
      onClose: () => Navigator.of(context).maybePop(),
      report: physicsReportButton(
        targetId: 'ch04_mirror_aim',
        kind: FeedbackTargetKind.game,
        unit: 'u4',
      ),
      body: done ? _summary() : _play(),
    );
  }

  Widget _summary() => physicsSettlement(
    key: const Key('aim-summary'),
    results: _firstTry,
    learned: [
      for (final l in widget.levels)
        SettlementLearnedItem(title: '转镜子引光', explanation: l.newRule),
    ],
    onBack: Navigator.canPop(context)
        ? () => Navigator.of(context).pop()
        : null,
  );

  Widget _play() {
    final steps = traceRay(_cur, _surfaces);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          '第 ${_level + 1}/${widget.levels.length} 关：${_cur.newRule}',
          key: const Key('aim-rule'),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 240,
          child: CustomPaint(
            key: const Key('aim-canvas'),
            painter: _AimPainter(_cur, _surfaces, _fired ? steps : const []),
            size: Size.infinite,
          ),
        ),
        Wrap(
          spacing: 8,
          children: [
            for (final (i, _) in _cur.mirrors.indexed)
              _guide(
                i == 0 ? 'rotate' : '',
                LxButton.secondary(
                  key: Key('aim-mirror-$i'),
                  onPressed: () => _rotate(i),
                  label: '转镜子${i + 1}（现在 ${_surfaces[i]}°）',
                ),
              ),
            _guide(
              'fire',
              LxButton.primary(
                key: const Key('aim-fire'),
                onPressed: _fire,
                label: '发射光线',
              ),
            ),
          ],
        ),
        if (_fired)
          for (final (i, s) in steps.indexed)
            Text(
              '镜子${i + 1}：入射角 ${s.incidentAngle}°，反射角 ${s.reflectedAngle}°',
              key: Key('aim-angles-$i'),
            ),
        if (_fired && !_hit)
          const Text('光没有到达目标，转转镜子再试一次。', key: Key('aim-miss')),
        if (_hit)
          LxButton.primary(
            key: const Key('aim-next'),
            onPressed: _next,
            label: _level + 1 == widget.levels.length ? '看看学到了什么' : '下一关',
          ),
      ],
    );
  }
}

class _AimPainter extends CustomPainter {
  _AimPainter(this.level, this.surfaces, this.steps);

  final AimLevel level;
  final List<int> surfaces;
  final List<ReflectionStep> steps;

  Offset _dir(int deg) {
    final r = deg * math.pi / 180;
    return Offset(math.cos(r), -math.sin(r));
  }

  @override
  void paint(Canvas canvas, Size size) {
    final ray = Paint()
      ..color = const Color(0xFFFFB300)
      ..strokeWidth = 3;
    final mir = Paint()
      ..color = const Color(0xFF1976D2)
      ..strokeWidth = 5;
    final nor = Paint()
      ..color = const Color(0xFF888888)
      ..strokeWidth = 1.5;
    final n = level.mirrors.length;
    final len = size.shortestSide * 0.3;
    final y = size.height * 0.5;
    var pos = Offset(size.width * 0.1, y);
    for (var i = 0; i < n; i++) {
      final hit = Offset(size.width * (n == 1 ? 0.5 : 0.35 + 0.3 * i), y);
      canvas.drawLine(pos, hit, ray);
      final m = _dir(surfaces[i]) * 30;
      canvas.drawLine(hit - m, hit + m, mir);
      if (i < steps.length) {
        final s = steps[i];
        canvas.drawLine(hit, hit + _dir(s.normalDir) * 40, nor);
        canvas.drawLine(hit, hit + _dir(s.outgoingDir) * len, ray);
      }
      pos = hit;
    }
    final t = pos + _dir(level.targetDir) * len;
    canvas.drawCircle(t, 8, Paint()..color = const Color(0xFF43A047));
  }

  @override
  bool shouldRepaint(_AimPainter old) => true;
}
