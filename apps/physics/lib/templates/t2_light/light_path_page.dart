// R8 光路台页面（PH-IN-39，依 round2/briefs/r8-mirror-light-path.md）。
// 玩法：拖动小灯/光源，看光线与虚像实时变化；松手判定；不限时间，连错放大靶点。
// 原创内容，自绘；玩法类型只借「光束引导类解谜」。
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../../core/physics_assets.dart';
import '../template_common.dart';
import 't2_optics.dart';

class LightPathPage extends StatefulWidget {
  const LightPathPage({
    super.key,
    this.sceneId,
    this.mode = TemplateMode.practice,
    this.onDone,
    this.source,
  });

  final String? sceneId;
  final TemplateMode mode;
  final TemplateDone? onDone;

  /// 测试可直接注入 JSON 文本；为空则读取资源文件。
  final String? source;

  @override
  State<LightPathPage> createState() => _LightPathPageState();
}

class _LightPathPageState extends State<LightPathPage> {
  LightPathData? _data;
  Object? _error;
  final Set<String> _played = {};
  LightScene? _scene;
  Pt _state = (x: 0, y: 0);
  int _misses = 0;
  int _hits = 0;
  bool _solved = false;
  bool _finished = false;
  // 拖动画布时锁住外层列表滚动，避免手势冲突。
  bool _dragging = false;
  String? _tip;

  bool get _readOnly => widget.mode == TemplateMode.readOnly;
  bool get _lowered => _misses >= 2;

  @override
  void initState() {
    super.initState();
    if (widget.source != null) {
      _init(parseLightPathData(widget.source!));
    } else {
      loadPhysicsString(physicsData('light_path.json'))
          .then((s) {
            if (mounted) setState(() => _init(parseLightPathData(s)));
          })
          .catchError((Object e) {
            if (mounted) setState(() => _error = e);
          });
    }
  }

  void _init(LightPathData d) {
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

  void _enter(LightScene s) {
    _scene = s;
    _state = s.start;
    _misses = 0;
    _solved = false;
    _tip = null;
  }

  /// 画布像素 → 世界坐标，并按场景类型限制到可动范围。
  Pt _toState(Offset p, Size size) {
    final wx = (p.dx / size.width - 0.5) * 2 * opticsWorldHalfW;
    final wy = (0.5 - p.dy / size.height) * 2 * opticsWorldHalfH;
    if (_scene!.kind == LightKind.mirror) {
      return (
        x: wx.clamp(mirrorObjMinX, mirrorObjMaxX),
        y: wy.clamp(-mirrorObjHalfY, mirrorObjHalfY),
      );
    }
    final deg = math.atan2(-wx, wy) * 180 / math.pi;
    return (x: deg.clamp(reflectMinDeg, reflectMaxDeg), y: 0);
  }

  void _drag(Offset p, Size size) {
    if (_solved) return;
    setState(() {
      _state = _toState(p, size);
      _tip = null;
    });
  }

  void _release() {
    if (_readOnly || _solved) return;
    final d = _data!;
    final s = _scene!;
    if (lightHit(s, _state, lowered: _lowered)) {
      setState(() {
        _solved = true;
        _hits++;
        _played.add(s.id);
      });
      widget.onDone?.call(
        TemplateResult(
          templateId: 't2',
          sceneId: s.id,
          hit: true,
          misses: _misses,
        ),
      );
      return;
    }
    final misses = _misses + 1;
    final String tip;
    if (s.kind == LightKind.mirror) {
      final off = pointDistance(mirrorImage(_state, mirrorAt0), s.target);
      tip = d.text('missMirror', {'d': off.toStringAsFixed(1)});
    } else {
      tip = d.text('missReflect', {
        'd': (_state.x - s.target.x).abs().round(),
        't': s.target.x.round(),
      });
    }
    setState(() {
      _misses = misses;
      _tip = tip + (misses == 2 ? d.text('lowered') : '');
    });
  }

  void _next() {
    final d = _data!;
    if (widget.sceneId != null || _hits >= d.groupSize) {
      setState(() => _finished = true);
      return;
    }
    final left = d.scenes.where((s) => !_played.contains(s.id)).toList();
    if (left.isEmpty) {
      setState(() => _finished = true);
      return;
    }
    setState(() => _enter(left.first));
  }

  void _again() {
    final d = _data!;
    setState(() {
      _played.clear();
      _hits = 0;
      _finished = false;
      _enter(d.scenes.first);
    });
  }

  String _readout(LightPathData d) {
    final s = _scene!;
    if (s.kind == LightKind.mirror) {
      final img = mirrorImage(_state, mirrorAt0);
      return d.text('readoutMirror', {
        'a': distanceToMirror(_state, mirrorAt0).toStringAsFixed(1),
        'b': distanceToMirror(img, mirrorAt0).toStringAsFixed(1),
      });
    }
    final inc = _state.x * math.pi / 180;
    return d.text('readoutReflect', {
      'a': _state.x.round(),
      'b': (reflectAngle(inc) * 180 / math.pi).round(),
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
    final tierKey = const ['tierBasic', 'tierStandard', 'tierAdvanced'][s.tier];
    final scheme = Theme.of(context).colorScheme;
    return LessonScaffold(
      subject: 'physics',
      title: d.text('pageTitle'),
      phase: 1,
      onClose: () => Navigator.of(context).maybePop(),
      body: _finished
          ? ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  d.text('finished', {'n': _hits}),
                  key: const Key('light-finished'),
                ),
                const SizedBox(height: 12),
                LxButton.primary(
                  key: const Key('light-again'),
                  label: d.text('again'),
                  onPressed: _again,
                ),
              ],
            )
          : ListView(
              physics: _dragging ? const NeverScrollableScrollPhysics() : null,
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  d.text(
                    s.kind == LightKind.mirror ? 'goalMirror' : 'goalReflect',
                  ),
                ),
                Text(d.text(tierKey), key: const Key('light-tier')),
                const SizedBox(height: 8),
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 480),
                    child: AspectRatio(
                      aspectRatio: opticsWorldHalfW / opticsWorldHalfH,
                      child: LayoutBuilder(
                        builder: (context, c) {
                          final size = Size(c.maxWidth, c.maxHeight);
                          return Listener(
                            key: const Key('light-canvas'),
                            behavior: HitTestBehavior.opaque,
                            onPointerDown: (e) {
                              setState(() => _dragging = true);
                              _drag(e.localPosition, size);
                            },
                            onPointerMove: (e) => _drag(e.localPosition, size),
                            onPointerUp: (_) {
                              setState(() => _dragging = false);
                              _release();
                            },
                            onPointerCancel: (_) =>
                                setState(() => _dragging = false),
                            child: CustomPaint(
                              key: const Key('light-paint'),
                              size: size,
                              painter: LightPathPainter(
                                scene: s,
                                state: _state,
                                showTarget: !_readOnly,
                                lowered: _lowered,
                                ink: scheme.onSurface,
                                accent: scheme.primary,
                                gold: scheme.tertiary,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),
                Text(_readout(d), key: const Key('light-readout')),
                if (_tip != null) Text(_tip!, key: const Key('light-tip')),
                if (_readOnly)
                  Text(d.text('explain'), key: const Key('light-explain')),
                if (_solved) ...[
                  Text(
                    d.text(
                      s.kind == LightKind.mirror ? 'hitMirror' : 'hitReflect',
                    ),
                    key: const Key('light-solved'),
                  ),
                  Text(s.explain, key: const Key('light-reason')),
                  Text(
                    d.text(
                      s.kind == LightKind.mirror
                          ? 'lessonMirror'
                          : 'lessonReflect',
                    ),
                    key: const Key('light-lesson'),
                  ),
                  const SizedBox(height: 8),
                  LxButton.primary(
                    key: const Key('light-next'),
                    label: d.text('next'),
                    onPressed: _next,
                  ),
                ],
              ],
            ),
    );
  }
}

/// 光路画布：镜、光线、物与虚像（虚线）、靶点。每次重绘由 traceRay 重算。
class LightPathPainter extends CustomPainter {
  LightPathPainter({
    required this.scene,
    required this.state,
    required this.showTarget,
    required this.lowered,
    required this.ink,
    required this.accent,
    required this.gold,
  });

  final LightScene scene;
  final Pt state;
  final bool showTarget;
  final bool lowered;
  final Color ink;
  final Color accent;
  final Color gold;

  /// 供测试读取：当前光路线段。
  List<({Pt a, Pt b, bool virtual})> get segments {
    if (scene.kind == LightKind.mirror) {
      // 光线从灯射向镜面中心点，反射光反向延长必过虚像。
      final toMirror = Ray(state, math.atan2(-state.y, -state.x));
      return traceRay(toMirror, [mirrorAt0], length: 4);
    }
    final t = state.x * math.pi / 180;
    final src = (x: -reflectArm * math.sin(t), y: reflectArm * math.cos(t));
    return traceRay(Ray(src, math.atan2(-math.cos(t), math.sin(t))), const [
      OpticElement(type: 'mirror', pos: (x: 0, y: 0)),
    ], length: reflectArm);
  }

  Offset _px(Pt p, Size size) => Offset(
    (p.x / opticsWorldHalfW / 2 + 0.5) * size.width,
    (0.5 - p.y / opticsWorldHalfH / 2) * size.height,
  );

  void _dashed(Canvas canvas, Offset a, Offset b, Paint paint) {
    final len = (b - a).distance;
    if (len == 0) return;
    final dir = (b - a) / len;
    for (var d = 0.0; d < len; d += 12) {
      canvas.drawLine(a + dir * d, a + dir * math.min(d + 6, len), paint);
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    final line = Paint()
      ..color = ink
      ..strokeWidth = 3;
    final ray = Paint()
      ..color = accent
      ..strokeWidth = 3;
    final faint = Paint()
      ..color = accent.withValues(alpha: 0.6)
      ..strokeWidth = 2;
    // 镜面
    if (scene.kind == LightKind.mirror) {
      canvas.drawLine(
        _px((x: 0, y: -opticsWorldHalfH), size),
        _px((x: 0, y: opticsWorldHalfH), size),
        line,
      );
    } else {
      canvas.drawLine(
        _px((x: -opticsWorldHalfW, y: 0), size),
        _px((x: opticsWorldHalfW, y: 0), size),
        line,
      );
      // 法线
      _dashed(
        canvas,
        _px((x: 0, y: 0), size),
        _px((x: 0, y: opticsWorldHalfH), size),
        Paint()
          ..color = ink.withValues(alpha: 0.5)
          ..strokeWidth = 1.5,
      );
    }
    // 光线
    for (final seg in segments) {
      final a = _px(seg.a, size), b = _px(seg.b, size);
      if (seg.virtual) {
        if (scene.kind == LightKind.mirror) _dashed(canvas, a, b, faint);
      } else {
        canvas.drawLine(a, b, ray);
      }
    }
    // 靶点
    if (showTarget) {
      final tp = scene.kind == LightKind.mirror
          ? scene.target
          : (
              x: reflectArm * math.sin(scene.target.x * math.pi / 180),
              y: reflectArm * math.cos(scene.target.x * math.pi / 180),
            );
      final unit = size.width / (opticsWorldHalfW * 2);
      final r = scene.kind == LightKind.mirror
          ? scene.radius * (lowered ? 1.5 : 1) * unit
          : 0.35 * unit * (lowered ? 1.5 : 1);
      canvas.drawCircle(
        _px(tp, size),
        math.max(r, 8),
        Paint()
          ..color = gold
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
    }
    // 物（小灯）与虚像
    final obj = scene.kind == LightKind.mirror
        ? state
        : (
            x: -reflectArm * math.sin(state.x * math.pi / 180),
            y: reflectArm * math.cos(state.x * math.pi / 180),
          );
    canvas.drawCircle(_px(obj, size), 9, Paint()..color = accent);
    if (scene.kind == LightKind.mirror) {
      final img = mirrorImage(state, mirrorAt0);
      final c = _px(img, size);
      for (var a = 0.0; a < 2 * math.pi; a += math.pi / 4) {
        canvas.drawArc(
          Rect.fromCircle(center: c, radius: 9),
          a,
          math.pi / 8,
          false,
          faint..style = PaintingStyle.stroke,
        );
      }
    }
  }

  @override
  bool shouldRepaint(LightPathPainter old) =>
      old.state != state ||
      old.scene != scene ||
      old.lowered != lowered ||
      old.showTarget != showTarget;
}
