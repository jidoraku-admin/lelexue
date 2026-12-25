// 第四章「转镜子引光」玩法页（PH-IN-82，原创）：点镜子旋转，点「发射光线」看光路折向目标。
// 光路按反射定律真实计算；画出法线并标出入射角与反射角；不计步数、不计时。
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';
import 'package:shared/feedback/feedback.dart' show FeedbackTargetKind;

import 'feedback_entry.dart';
import 'physics_settlement.dart';

import 'audio/audio_sfx_player.dart';
import 'audio/sfx_cues.dart';
import 'ch04_mirror_aim_logic.dart';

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
          borderRadius: BorderRadius.circular(16),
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
  bool _firedThisLevel = false;
  final List<bool> _results = [];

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
      _results.add(_hit); // 每关第一次发射是否命中，用于星级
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

  void _replay() => setState(() {
    _level = 0;
    _surfaces = _initial();
    _fired = false;
    _hit = false;
    _firedThisLevel = false;
    _rotatedOnce = false;
    _results.clear();
  });

  Widget _summary() => PhysicsSettlement(
    key: const Key('aim-summary'),
    results: _results,
    summaryLine: '光路按反射定律走：入射角等于反射角。',
    learned: [
      for (final l in widget.levels)
        SettlementLearnedItem(
          title: l.newRule,
          explanation: '反射时，反射角等于入射角；转动镜子，法线跟着转，反射光线的方向就变了。',
        ),
    ],
    onNext: () => Navigator.of(context).maybePop(),
    onReplay: _replay,
    onBackToLesson: () => Navigator.of(context).maybePop(),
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
          child: LayoutBuilder(
            builder: (_, c) {
              final size = Size(c.maxWidth, 240);
              final lay = _AimLayout(size);
              final ring = _level == 0 && !_rotatedOnce;
              final m0 = lay.px(_cur.mirrorPos.first);
              return GestureDetector(
                key: const Key('aim-stage'),
                behavior: HitTestBehavior.opaque,
                onTapUp: (d) {
                  // 取离点击位置最近的镜子（半径 0.8 格），两面镜子靠近时也点得中。
                  int? best;
                  var bestDist = lay.unit * 0.8;
                  for (final (i, p) in _cur.mirrorPos.indexed) {
                    final dist = (lay.px(p) - d.localPosition).distance;
                    if (dist < bestDist) {
                      bestDist = dist;
                      best = i;
                    }
                  }
                  if (best != null) _rotate(best);
                },
                child: Stack(
                  children: [
                    CustomPaint(
                      key: const Key('aim-canvas'),
                      painter: _AimPainter(
                        _cur,
                        _surfaces,
                        _fired ? steps : const [],
                        hit: _hit,
                        glow: ring ? _glow : null,
                      ),
                      size: size,
                    ),
                    if (ring)
                      Positioned(
                        left: m0.dx + 6,
                        top: m0.dy + 10,
                        child: const IgnorePointer(
                          child: Icon(Icons.touch_app, size: 36),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 20,
          runSpacing: 20,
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

/// 逻辑坐标（4×3）到画布像素。
class _AimLayout {
  _AimLayout(Size size)
    : unit = math.min(size.width / 4, size.height / 3),
      _origin = Offset(
        (size.width - 4 * math.min(size.width / 4, size.height / 3)) / 2,
        (size.height - 3 * math.min(size.width / 4, size.height / 3)) / 2,
      );

  final double unit;
  final Offset _origin;

  Offset px(AimPt p) => _origin + Offset(p.x * unit, p.y * unit);
}

class _AimPainter extends CustomPainter {
  _AimPainter(
    this.level,
    this.surfaces,
    this.steps, {
    this.hit = false,
    this.glow,
  }) : super(repaint: glow);

  final AimLevel level;
  final List<int> surfaces;
  final List<ReflectionStep> steps;
  final bool hit;
  final Animation<double>? glow;

  Offset _dir(int deg) {
    final v = aimVec(deg);
    return Offset(v.x, v.y);
  }

  void _label(Canvas canvas, String t, Offset at, Color c) {
    final tp = TextPainter(
      text: TextSpan(
        text: t,
        style: TextStyle(fontFamily: LxTheme.fontFamily, color: c, fontSize: 11),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, at);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final lay = _AimLayout(size);
    final u = lay.unit;
    final ray = Paint()
      ..color = const Color(0xFFFFB300)
      ..strokeWidth = 3;
    final mir = Paint()
      ..color = const Color(0xFF1976D2)
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    final nor = Paint()
      ..color = const Color(0xFF888888)
      ..strokeWidth = 1.5;
    final n = level.mirrors.length;
    final src = lay.px(sourcePos(level));
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    var pos = src;
    canvas.drawCircle(src, 7, Paint()..color = const Color(0xFFFFB300));
    // 光线先走到第一面镜子；发射后才按反射定律往后画。
    for (var i = 0; i < n; i++) {
      final at = lay.px(level.mirrorPos[i]);
      // 只画光真正到达并被反射的镜子之前的线段；没射到的镜子不画连线。
      if (i == 0 || i < steps.length) canvas.drawLine(pos, at, ray);
      final m = _dir(surfaces[i]) * (u * 0.4);
      canvas.drawLine(at - m, at + m, mir);
      if (i < steps.length) {
        final s = steps[i];
        canvas.drawLine(at, at + _dir(s.normalDir) * (u * 0.6), nor);
        _label(
          canvas,
          '入射角 ${s.incidentAngle}° = 反射角 ${s.reflectedAngle}°',
          at + Offset(u * 0.12, u * 0.12 + i * 14),
          const Color(0xFF555555),
        );
      }
      pos = at;
    }
    if (steps.isNotEmpty) {
      final last = steps.last;
      final from = lay.px(level.mirrorPos[steps.length - 1]);
      final reachedAll = steps.length == n;
      canvas.drawLine(
        from,
        from + _dir(last.outgoingDir) * (reachedAll ? u * 1.3 : u * 4),
        ray,
      );
    }
    // 目标：在最后一面镜子的目标方向上。
    final lastAt = lay.px(level.mirrorPos.last);
    final t = lastAt + _dir(level.targetDir) * (u * 1.3);
    if (glow != null) {
      canvas.drawCircle(
        lay.px(level.mirrorPos.first),
        u * 0.5,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = const Color(0xFFFFB300)
              .withValues(alpha: 0.4 + 0.6 * glow!.value),
      );
    }
    canvas.drawCircle(
      t,
      9,
      Paint()..color = hit ? const Color(0xFF2E7D32) : const Color(0xFF43A047),
    );
    canvas.drawCircle(
      t,
      14,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = const Color(0xFF43A047),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_AimPainter old) => true;
}
