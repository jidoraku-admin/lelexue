// R8 光路台页面（PH-IN-39，依 round2/briefs/r8-mirror-light-path.md，模板 T2）。
// 玩法：左右拖动画面改变一个量（物位置/入射角/挡板位置），光线与像实时重画；
// 点「看看对不对」判定。无倒计时，错了可再试，不扣已得。原创内容，自绘。
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';
import 'package:shared/feedback/feedback.dart' show FeedbackTargetKind;

import '../../feedback_entry.dart';

import '../../core/physics_assets.dart';
import '../../physics_settlement.dart';
import '../template_checks.dart';
import '../template_common.dart';
import 't2_optics.dart';

class T2LightPathPage extends StatefulWidget {
  const T2LightPathPage({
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

  final String? sceneId;
  final TemplateMode mode;
  final TemplateDone? onDone;

  /// 测试可直接注入 JSON 文本；为空则读取资源文件。
  final String? source;

  @override
  State<T2LightPathPage> createState() => _T2LightPathPageState();
}

class _T2LightPathPageState extends State<T2LightPathPage> {
  T2LightData? _data;
  Object? _error;
  final Set<String> _played = {};
  LightScene? _scene;
  double _v = 0;
  int _misses = 0;
  int _hits = 0;
  final List<bool> _results = [];
  bool _solved = false;
  bool _finished = false;
  String? _tip;

  bool get _readOnly => widget.mode == TemplateMode.readOnly;

  /// 连错 2 次放大靶圈（降档）。
  double get _scale => _misses >= 2 ? 1.5 : 1;

  @override
  void initState() {
    super.initState();
    if (widget.source != null) {
      _init(parseT2LightData(widget.source!));
    } else {
      loadPhysicsString(physicsData('t2_scenes_ch04.json'))
          .then((s) {
            if (mounted) setState(() => _init(parseT2LightData(s)));
          })
          .catchError((Object e) {
            if (mounted) setState(() => _error = e);
          });
    }
  }

  void _init(T2LightData d) {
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
    _v = s.start;
    _misses = 0;
    _solved = false;
    _tip = null;
  }

  void _drag(double dx, double width) {
    if (_solved || width <= 0) return;
    final s = _scene!;
    setState(() {
      _v = (_v + dx / width * (s.max - s.min)).clamp(s.min, s.max);
      _tip = null;
    });
  }

  String _fmt(double x) => x.toStringAsFixed(1);

  void _check() {
    final d = _data!;
    final s = _scene!;
    if (_solved) return;
    final ev = evaluateLight(s, _v);
    if (ev.error <= s.radius * _scale) {
      setState(() {
        _solved = true;
        _tip = null;
        _hits++;
        _results.add(_misses == 0);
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
    final key = const {
      LightKind.image: 'missImage',
      LightKind.reflect: 'missReflect',
      LightKind.straight: 'missStraight',
    }[s.kind]!;
    setState(() {
      _misses = misses;
      _tip =
          d.text(key, {'d': _fmt(ev.error)}) +
          (misses >= 2 ? d.text('lowered') : '');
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
      _results.clear();
      _hits = 0;
      _finished = false;
      _enter(d.scenes.first);
    });
  }

  String _readout(T2LightData d, LightScene s) {
    switch (s.kind) {
      case LightKind.image:
        final ev = evaluateLight(s, _v);
        return d.text('readoutImage', {
          'o': _fmt(s.p['mx']! - _v),
          'i': _fmt(ev.image!.x - s.p['mx']!),
        });
      case LightKind.reflect:
        return d.text('readoutReflect', {'a': _fmt(_v)});
      case LightKind.straight:
        final ev = evaluateLight(s, _v);
        return d.text('readoutStraight', {
          'd': _fmt(_v - s.p['sx']!),
          'h': _fmt(ev.shadow!),
        });
    }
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
    final goalKey = const {
      LightKind.image: 'goalImage',
      LightKind.reflect: 'goalReflect',
      LightKind.straight: 'goalStraight',
    }[s.kind]!;
    final lessonKey = const {
      LightKind.image: 'lessonImage',
      LightKind.reflect: 'lessonReflect',
      LightKind.straight: 'lessonStraight',
    }[s.kind]!;
    final scheme = Theme.of(context).colorScheme;
    return LessonScaffold(
      subject: 'physics',
      title: d.text('pageTitle'),
      phase: 1,
      onClose: () => Navigator.of(context).maybePop(),
      report: physicsReportButton(
        targetId: 't2_light_path',
        kind: FeedbackTargetKind.game,
        unit: 'u4',
      ),
      body: _finished
          ? ListView(
              padding: const EdgeInsets.all(16),
              children: [
                PhysicsSettlement(
                  key: const Key('light-finished'),
                  results: _results.isEmpty ? [true] : _results,
                  summaryLine: d.text('finished', {'n': _hits}),
                  onBackToLesson: () => Navigator.of(context).maybePop(),
                  learned: [
                    for (final sc in d.scenes)
                      if (_played.contains(sc.id))
                        SettlementLearnedItem(
                          title: d.text('pageTitle'),
                          explanation: sc.explain,
                        ),
                  ],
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
                LxButton.primary(
                  key: const Key('light-again'),
                  label: d.text('again'),
                  onPressed: _again,
                ),
              ],
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(d.text(goalKey), key: const Key('light-goal')),
                Text(d.text(tierKey), key: const Key('light-tier')),
                const SizedBox(height: 8),
                LayoutBuilder(
                  builder: (context, c) => GestureDetector(
                    key: const Key('light-drag'),
                    behavior: HitTestBehavior.opaque,
                    onHorizontalDragUpdate: (e) =>
                        _drag(e.delta.dx, c.maxWidth),
                    child: CustomPaint(
                      key: const Key('light-canvas'),
                      size: Size(c.maxWidth, c.maxWidth * 0.6),
                      painter: LightPathPainter(
                        scene: s,
                        value: _v,
                        showTarget: !_readOnly,
                        targetScale: _scale,
                        ink: scheme.onSurface,
                        accent: scheme.primary,
                        mark: scheme.error,
                      ),
                    ),
                  ),
                ),
                Text(d.text('dragHint')),
                Text(_readout(d, s), key: const Key('light-readout')),
                const SizedBox(height: 8),
                if (!_readOnly && !_solved)
                  LxButton.primary(
                    key: const Key('light-check'),
                    label: d.text('check'),
                    onPressed: _check,
                  ),
                if (_tip != null) Text(_tip!, key: const Key('light-tip')),
                if (_readOnly)
                  Text(d.text('explain'), key: const Key('light-explain')),
                if (_solved) ...[
                  Text(d.text('hit'), key: const Key('light-solved')),
                  Text(s.explain, key: const Key('light-reason')),
                  Text(d.text(lessonKey), key: const Key('light-lesson')),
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

/// 光路画布：坐标系 100×60，按画布宽等比缩放。
class LightPathPainter extends CustomPainter {
  LightPathPainter({
    required this.scene,
    required this.value,
    required this.showTarget,
    required this.targetScale,
    required this.ink,
    required this.accent,
    required this.mark,
  });

  final LightScene scene;
  final double value;
  final bool showTarget;
  final double targetScale;
  final Color ink;
  final Color accent;
  final Color mark;

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.width / 100;
    Offset o(double x, double y) => Offset(x * k, y * k);
    canvas.clipRect(Offset.zero & size);
    final line = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final ray = Paint()
      ..color = accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;
    final target = Paint()
      ..color = mark
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawRect(Offset.zero & size, line);
    final p = scene.p;
    final ev = evaluateLight(scene, value);
    switch (scene.kind) {
      case LightKind.image:
        final mx = p['mx']!;
        canvas.drawLine(o(mx, 0), o(mx, 60), line..strokeWidth = 4);
        canvas.drawCircle(o(value, p['oy']!), 2.2 * k, Paint()..color = accent);
        _dashed(canvas, o(value, p['oy']!), o(ev.image!.x, ev.image!.y), ink);
        canvas.drawCircle(
          o(ev.image!.x, ev.image!.y),
          2.2 * k,
          Paint()
            ..color = accent
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
        if (showTarget) {
          canvas.drawCircle(
            o(p['tx']!, p['ty']!),
            scene.radius * targetScale * k,
            target,
          );
        }
      case LightKind.reflect:
        final my = p['my']!;
        canvas.drawLine(o(0, my), o(100, my), line..strokeWidth = 4);
        for (final sg in ev.segments) {
          if (sg.virtual) {
            _dashed(canvas, o(sg.a.x, sg.a.y), o(sg.b.x, sg.b.y), ink);
          } else {
            canvas.drawLine(o(sg.a.x, sg.a.y), o(sg.b.x, sg.b.y), ray);
          }
        }
        canvas.drawCircle(
          o(p['sx']!, p['sy']!),
          2 * k,
          Paint()..color = accent,
        );
        if (showTarget) {
          canvas.drawCircle(
            o(p['tx']!, p['ty']!),
            math.max(scene.radius * targetScale, 1.5) * k,
            target,
          );
        }
      case LightKind.straight:
        final sx = p['sx']!;
        final h = p['h']!;
        canvas.drawCircle(o(sx, 30), 2.2 * k, Paint()..color = accent);
        canvas.drawLine(
          o(value, 30 - h / 2),
          o(value, 30 + h / 2),
          line..strokeWidth = 5,
        );
        final sh = (ev.shadow!).clamp(0.0, 60.0);
        final sc = p['screenX']!;
        canvas.drawLine(o(sc, 0), o(sc, 60), line..strokeWidth = 2);
        canvas.drawLine(
          o(sc, 30 - sh / 2),
          o(sc, 30 + sh / 2),
          Paint()
            ..color = accent
            ..strokeWidth = 6,
        );
        canvas.drawLine(o(sx, 30), o(sc, 30 - sh / 2), ray..strokeWidth = 1);
        canvas.drawLine(o(sx, 30), o(sc, 30 + sh / 2), ray);
        if (showTarget) {
          final t = p['targetH']! / 2;
          for (final y in [30 - t, 30 + t]) {
            canvas.drawLine(o(sc - 4, y), o(sc + 4, y), target);
          }
        }
    }
  }

  void _dashed(Canvas canvas, Offset a, Offset b, Color c) {
    final paint = Paint()
      ..color = c
      ..strokeWidth = 1.5;
    final len = (b - a).distance;
    if (len == 0) return;
    final dir = (b - a) / len;
    for (var t = 0.0; t < len; t += 10) {
      canvas.drawLine(a + dir * t, a + dir * math.min(t + 5, len), paint);
    }
  }

  @override
  bool shouldRepaint(LightPathPainter old) =>
      old.value != value ||
      old.scene != scene ||
      old.targetScale != targetScale ||
      old.showTarget != showTarget;
}
