// R9 摄影棚（PH-IN-39，依 round2/briefs/r9-camera-studio.md，模板 T2）。
// 玩法：光具座上拖动蜡烛与光屏，找到清晰的像，再判断像的性质，最后认出对应器件。
// 无倒计时，答错可再试，不扣已得。原创内容，自绘。
import 'dart:convert';

import 'package:flutter/gestures.dart' show DragStartBehavior;
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';
import 'package:shared/feedback/feedback.dart' show FeedbackTargetKind;

import '../../feedback_entry.dart';
import '../../physics_settlement.dart';

import '../../core/physics_assets.dart';
import '../template_checks.dart';
import '../template_common.dart';
import 't2_optics.dart';

const cameraStudioTextKeys = [
  'pageTitle',
  'goal',
  'goalVirtual',
  'dragHint',
  'readout',
  'unfocused',
  'focused',
  'eye',
  'eyeDone',
  'hintBtn',
  'hintLeft',
  'hintRight',
  'hintNone',
  'askInv',
  'askSize',
  'askReal',
  'inverted',
  'upright',
  'big',
  'small',
  'equal',
  'real',
  'virtual',
  'check',
  'pickAll',
  'hit',
  'miss',
  'lowered',
  'deviceCamera',
  'deviceProjector',
  'deviceMagnifier',
  'next',
  'finished',
  'again',
  'explain',
  'loadError',
];

const cameraStudioMaxSameFRun = 3;

/// 对焦基础容差（cm）；连错 2 次放宽一倍。
const cameraFocusTol = 1.0;

class CameraScene {
  const CameraScene({
    required this.id,
    required this.f,
    required this.uMin,
    required this.uMax,
    required this.start,
    required this.screenMin,
    required this.screenMax,
    required this.screenStart,
    required this.explain,
  });

  final String id;
  final double f;
  final double uMin, uMax, start;
  final double screenMin, screenMax, screenStart;
  final String explain;
}

class CameraStudioData implements TemplateData {
  const CameraStudioData({
    required this.id,
    required this.texts,
    required this.scenes,
    required this.groupSize,
  });

  @override
  final String id;
  @override
  final Map<String, String> texts;
  final List<CameraScene> scenes;
  final int groupSize;

  String text(String key, [Map<String, Object> args = const {}]) {
    var t = texts[key]!;
    args.forEach((k, v) => t = t.replaceAll('{$k}', '$v'));
    return t;
  }
}

CameraStudioData parseCameraStudioData(String source) {
  final root = jsonDecode(source);
  final texts = parseTexts(root, cameraStudioTextKeys, 'camera_studio');
  final raw = (root as Map)['scenes'];
  if (raw is! List || raw.isEmpty) {
    throw const FormatException('camera_studio：缺少 scenes');
  }
  final entries = <(int, CameraScene)>[];
  for (final s in raw) {
    if (s is! Map) throw const FormatException('camera_studio：scene 须为对象');
    final id = s['id'];
    final order = s['order'];
    final f = s['f'];
    final ur = s['uRange'];
    final sr = s['screenRange'];
    final start = s['start'];
    final ss = s['screenStart'];
    if (id is! String ||
        order is! int ||
        f is! num ||
        f <= 0 ||
        ur is! List ||
        ur.length != 2 ||
        ur.any((e) => e is! num) ||
        sr is! List ||
        sr.length != 2 ||
        sr.any((e) => e is! num) ||
        start is! num ||
        ss is! num) {
      throw const FormatException('camera_studio：scene 字段不合法');
    }
    final uMin = (ur[0] as num).toDouble(), uMax = (ur[1] as num).toDouble();
    final sMin = (sr[0] as num).toDouble(), sMax = (sr[1] as num).toDouble();
    final fd = f.toDouble();
    if (uMin <= 0 ||
        uMin >= uMax ||
        start < uMin ||
        start > uMax ||
        sMin >= sMax ||
        ss < sMin ||
        ss > sMax) {
      throw FormatException('camera_studio：scene $id 的范围不合法');
    }
    // 范围内不得跨越 f 或 2f（每关只在一个成像区间内）。
    for (final edge in [fd, 2 * fd]) {
      if (uMin < edge && uMax > edge) {
        throw FormatException('camera_studio：scene $id 的 uRange 跨越 $edge');
      }
      if (uMin == edge || uMax == edge) {
        throw FormatException('camera_studio：scene $id 的 uRange 贴在奇点上');
      }
    }
    final sc = CameraScene(
      id: id,
      f: fd,
      uMin: uMin,
      uMax: uMax,
      start: start.toDouble(),
      screenMin: sMin,
      screenMax: sMax,
      screenStart: ss.toDouble(),
      explain: (s['explain'] as String?) ?? '',
    );
    // 实像区间：屏范围须能接到像，起点不能已对焦。
    if (uMin > fd) {
      final v1 = imageDistance(fd, uMin), v2 = imageDistance(fd, uMax);
      final lo = v1 < v2 ? v1 : v2, hi = v1 < v2 ? v2 : v1;
      if (lo < sMin || hi > sMax) {
        throw FormatException('camera_studio：scene $id 的像超出屏范围');
      }
      if (lensFocused(fd, sc.start, sc.screenStart, cameraFocusTol)) {
        throw FormatException('camera_studio：scene $id 起点已对焦');
      }
    }
    entries.add((order, sc));
  }
  entries.sort((a, b) => a.$1.compareTo(b.$1));
  final scenes = [for (final e in entries) e.$2];
  var run = 1;
  for (var i = 1; i < scenes.length; i++) {
    run = scenes[i].f == scenes[i - 1].f ? run + 1 : 1;
    if (run > cameraStudioMaxSameFRun) {
      throw const FormatException('camera_studio：同焦距连续超过 3 关');
    }
  }
  final group = root['groupSize'];
  return CameraStudioData(
    id: (root['id'] as String?) ?? 'camera_studio',
    texts: texts,
    scenes: scenes,
    groupSize: group is int && group > 0 ? group : 5,
  );
}

class CameraStudioPage extends StatefulWidget {
  const CameraStudioPage({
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
  State<CameraStudioPage> createState() => _CameraStudioPageState();
}

class _CameraStudioPageState extends State<CameraStudioPage> {
  CameraStudioData? _data;
  Object? _error;
  final Set<String> _played = {};
  CameraScene? _scene;
  double _u = 0;
  double _screen = 0;
  bool _dragCandle = true;
  bool _eye = false;
  int _misses = 0;
  int _hits = 0;

  /// 每关首次是否一次调准（统一结算页的星级依据）。
  final List<bool> _results = [];
  bool _solved = false;
  bool _finished = false;
  String? _tip;
  String? _hint;

  /// 三个开关：inverted/upright、big/small/equal、real/virtual。
  String? _ansInv, _ansSize, _ansReal;

  bool get _readOnly => widget.mode == TemplateMode.readOnly;
  double get _tol => _misses >= 2 ? cameraFocusTol * 2 : cameraFocusTol;

  bool get _virtualZone => _scene != null && _u < _scene!.f;

  bool get _focused {
    final s = _scene!;
    return _virtualZone ? _eye : lensFocused(s.f, _u, _screen, _tol);
  }

  @override
  void initState() {
    super.initState();
    if (widget.source != null) {
      _init(parseCameraStudioData(widget.source!));
    } else {
      loadPhysicsString(physicsData('camera_studio.json'))
          .then((s) {
            if (mounted) setState(() => _init(parseCameraStudioData(s)));
          })
          .catchError((Object e) {
            if (mounted) setState(() => _error = e);
          });
    }
  }

  void _init(CameraStudioData d) {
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

  void _enter(CameraScene s) {
    _scene = s;
    _u = s.start;
    _screen = s.screenStart;
    _eye = false;
    _misses = 0;
    _solved = false;
    _tip = null;
    _hint = null;
    _ansInv = _ansSize = _ansReal = null;
  }

  // 坐标系：透镜在 x=0；光具座显示范围 [_xMin, _xMax] cm。
  static const double xMin = -50, xMax = 70;

  void _dragStart(double localX, double width) {
    final cx = (-_u - xMin) / (xMax - xMin) * width;
    final sx = (_screen - xMin) / (xMax - xMin) * width;
    _dragCandle = (localX - cx).abs() <= (localX - sx).abs();
    if (_virtualZone) _dragCandle = true;
  }

  void _drag(double dx, double width) {
    if (_solved || width <= 0) return;
    final s = _scene!;
    final cm = dx / width * (xMax - xMin);
    setState(() {
      if (_dragCandle) {
        // 蜡烛在左侧，向右拖则物距变小。
        _u = (_u - cm).clamp(s.uMin, s.uMax);
        _eye = false;
      } else {
        _screen = (_screen + cm).clamp(s.screenMin, s.screenMax);
      }
      _tip = null;
      _hint = null;
    });
  }

  String _fmt(double x) => x.toStringAsFixed(1);

  void _showHint(CameraStudioData d) {
    final s = _scene!;
    final v = imageDistance(s.f, _u);
    setState(() {
      if (!v.isFinite || v <= 0) {
        _hint = d.text('hintNone');
      } else {
        _hint = d.text(v > _screen ? 'hintRight' : 'hintLeft');
      }
    });
  }

  void _check() {
    final d = _data!;
    final s = _scene!;
    if (_solved) return;
    if (_ansInv == null || _ansSize == null || _ansReal == null) {
      setState(() => _tip = d.text('pickAll'));
      return;
    }
    final img = lensImage(s.f, _u)!;
    final sizeKey = (img.mag - 1).abs() < 1e-9
        ? 'equal'
        : (img.mag > 1 ? 'big' : 'small');
    final ok =
        (_ansInv == 'inverted') == img.inverted &&
        _ansSize == sizeKey &&
        (_ansReal == 'real') == img.real;
    if (ok) {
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
    setState(() {
      _misses = misses;
      _tip = d.text('miss') + (misses >= 2 ? d.text('lowered') : '');
    });
  }

  CameraScene? _sceneById(CameraStudioData d, String id) {
    for (final sc in d.scenes) {
      if (sc.id == id) return sc;
    }
    return null;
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
      _results.clear();
      _finished = false;
      _enter(d.scenes.first);
    });
  }

  Widget _ask(
    CameraStudioData d,
    String askKey,
    List<String> options,
    String? current,
    void Function(String) pick,
    String idPrefix,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(d.text(askKey)),
        Wrap(
          spacing: 8,
          children: [
            for (final o in options)
              LxButton.secondary(
                key: Key('$idPrefix-$o'),
                label: (current == o ? '✓ ' : '') + d.text(o),
                onPressed: _solved ? null : () => setState(() => pick(o)),
              ),
          ],
        ),
      ],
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
    final scheme = Theme.of(context).colorScheme;
    final focused = _focused;
    final img = lensImage(s.f, _u);
    final deviceKey = {
      'camera': 'deviceCamera',
      'projector': 'deviceProjector',
      'magnifier': 'deviceMagnifier',
    }[img?.device];
    return LessonScaffold(
      subject: 'physics',
      // 同一个页面模板有四个入口，标题带上器材名，学生分得清（走查：5 条都叫「摄影棚」）。
      title: widget.sceneId == null
          ? d.text('pageTitle')
          : '${d.text('pageTitle')}：${const {'c': '照相机', 'p': '投影仪', 'm': '放大镜'}[widget.sceneId![0]] ?? ''}',
      phase: 1,
      onClose: () => Navigator.of(context).maybePop(),
      report: physicsReportButton(
        targetId: 't2_camera_studio',
        kind: FeedbackTargetKind.game,
        unit: 'u5',
      ),
      body: _finished
          ? ListView(
              padding: const EdgeInsets.all(16),
              children: [
                ChecksThenSettle(
                  spec: widget.check,
                  onPassed: widget.onCheckPassed,
                  source: widget.checkSource,
                  mappingSource: widget.checkMappingSource,
                  settle: (c) => PhysicsSettlement(
                    key: const Key('cam-finished'),
                    results: [..._results, ...c].isEmpty
                        ? [true]
                        : [..._results, ...c],
                    summaryLine: d.text('finished', {'n': _hits}),
                    onBackToLesson: () => Navigator.of(context).maybePop(),
                    learned: [
                      for (final id in _played)
                        if (_sceneById(d, id) case final sc?)
                          SettlementLearnedItem(
                            title: d.text('pageTitle'),
                            explanation: sc.explain,
                          ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                LxButton.primary(
                  key: const Key('cam-again'),
                  label: d.text('again'),
                  onPressed: _again,
                ),
              ],
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  d.text(_virtualZone ? 'goalVirtual' : 'goal', {
                    'f': s.f.toStringAsFixed(0),
                  }),
                  key: const Key('cam-goal'),
                ),
                const SizedBox(height: 8),
                LayoutBuilder(
                  builder: (context, c) => GestureDetector(
                    key: const Key('cam-drag'),
                    behavior: HitTestBehavior.opaque,
                    // 起点取按下的位置，不取越过拖动阈值后的位置，否则触屏会漏掉起点附近的器件。
                    dragStartBehavior: DragStartBehavior.down,
                    onHorizontalDragStart: (e) =>
                        _dragStart(e.localPosition.dx, c.maxWidth),
                    onHorizontalDragUpdate: (e) =>
                        _drag(e.delta.dx, c.maxWidth),
                    child: CustomPaint(
                      key: const Key('cam-canvas'),
                      size: Size(c.maxWidth, c.maxWidth * 0.5),
                      painter: CameraStudioPainter(
                        f: s.f,
                        u: _u,
                        screenX: _screen,
                        focused: focused,
                        eye: _eye,
                        ink: scheme.onSurface,
                        accent: scheme.primary,
                        mark: scheme.error,
                      ),
                    ),
                  ),
                ),
                Text(d.text('dragHint')),
                Text(
                  d.text('readout', {'u': _fmt(_u), 's': _fmt(_screen)}),
                  key: const Key('cam-readout'),
                ),
                const SizedBox(height: 8),
                if (_virtualZone && !_eye && !_readOnly)
                  LxButton.primary(
                    key: const Key('cam-eye'),
                    label: d.text('eye'),
                    onPressed: () => setState(() => _eye = true),
                  ),
                if (!_virtualZone && !focused)
                  Text(d.text('unfocused'), key: const Key('cam-unfocused')),
                if (!_virtualZone && !focused && !_readOnly)
                  LxButton.secondary(
                    key: const Key('cam-hint-btn'),
                    label: d.text('hintBtn'),
                    onPressed: () => _showHint(d),
                  ),
                if (_hint != null) Text(_hint!, key: const Key('cam-hint')),
                if (focused)
                  Text(
                    d.text(_virtualZone ? 'eyeDone' : 'focused'),
                    key: const Key('cam-focused'),
                  ),
                if (_readOnly && focused && deviceKey != null) ...[
                  Text(d.text(deviceKey), key: const Key('cam-device')),
                ],
                if (_readOnly)
                  Text(d.text('explain'), key: const Key('cam-explain')),
                if (!_readOnly && focused) ...[
                  const SizedBox(height: 8),
                  _ask(
                    d,
                    'askInv',
                    const ['inverted', 'upright'],
                    _ansInv,
                    (o) => _ansInv = o,
                    'cam-inv',
                  ),
                  _ask(
                    d,
                    'askSize',
                    const ['big', 'small', 'equal'],
                    _ansSize,
                    (o) => _ansSize = o,
                    'cam-size',
                  ),
                  _ask(
                    d,
                    'askReal',
                    const ['real', 'virtual'],
                    _ansReal,
                    (o) => _ansReal = o,
                    'cam-real',
                  ),
                  const SizedBox(height: 8),
                  if (!_solved)
                    LxButton.primary(
                      key: const Key('cam-check'),
                      label: d.text('check'),
                      onPressed: _check,
                    ),
                ],
                if (_tip != null) Text(_tip!, key: const Key('cam-tip')),
                if (_solved) ...[
                  Text(d.text('hit'), key: const Key('cam-solved')),
                  if (deviceKey != null)
                    Text(d.text(deviceKey), key: const Key('cam-device')),
                  Text(s.explain, key: const Key('cam-reason')),
                  const SizedBox(height: 8),
                  LxButton.primary(
                    key: const Key('cam-next'),
                    label: d.text('next'),
                    onPressed: _next,
                  ),
                ],
              ],
            ),
    );
  }
}

/// 光具座画布：x 轴为 cm，透镜在 0，显示 [-50, 70]；纵向以透镜轴为中线。
class CameraStudioPainter extends CustomPainter {
  CameraStudioPainter({
    required this.f,
    required this.u,
    required this.screenX,
    required this.focused,
    required this.eye,
    required this.ink,
    required this.accent,
    required this.mark,
  });

  final double f, u, screenX;
  final bool focused, eye;
  final Color ink, accent, mark;

  static const double objH = 6;

  @override
  void paint(Canvas canvas, Size size) {
    const xMin = -50.0, xMax = 70.0;
    final k = size.width / (xMax - xMin);
    final cy = size.height / 2;
    Offset p(double x, double y) => Offset((x - xMin) * k, cy - y * k);
    canvas.clipRect(Offset.zero & size);
    final line = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final ray = Paint()
      ..color = accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    // 主光轴与焦点（f、2f 两侧各一对）
    canvas.drawLine(p(xMin, 0), p(xMax, 0), line..strokeWidth = 1);
    for (final x in [-2 * f, -f, f, 2 * f]) {
      canvas.drawCircle(p(x, 0), 2, Paint()..color = ink);
    }
    // 透镜
    canvas.drawOval(
      Rect.fromCenter(center: p(0, 0), width: 8, height: 22 * k),
      line..strokeWidth = 2.5,
    );
    // 蜡烛（箭头）
    final tip = p(-u, objH);
    canvas.drawLine(
      p(-u, 0),
      tip,
      Paint()
        ..color = mark
        ..strokeWidth = 4,
    );
    // 光屏
    canvas.drawLine(p(screenX, -22), p(screenX, 22), line..strokeWidth = 4);
    // 两条光线：平行于主轴 → 过焦点；过光心 → 直行。
    final lensTop = p(0, objH);
    canvas.drawLine(tip, lensTop, ray);
    final v = imageDistance(f, u);
    if (v.isFinite) {
      final imgH = -objH * v / u; // 实像为负（倒立），虚像为正（正立）
      final iy = v > 0 ? imgH : objH * (-v) / u;
      final imgTip = p(v, iy);
      if (v > 0) {
        canvas.drawLine(lensTop, imgTip, ray);
        canvas.drawLine(tip, imgTip, ray);
      } else {
        // 出射光发散：实线出射 + 反向延长虚线
        final dir = imgTip - lensTop;
        canvas.drawLine(lensTop, lensTop - dir * 0.6, ray);
        _dashed(canvas, lensTop, imgTip, ink);
        final dir2 = imgTip - p(0, 0);
        canvas.drawLine(p(0, 0), p(0, 0) - dir2 * 0.6, ray);
        _dashed(canvas, p(0, 0), imgTip, ink);
      }
      if (focused) {
        final ix = v > 0 ? screenX : v;
        canvas.drawLine(
          p(ix, 0),
          p(ix, iy),
          Paint()
            ..color = accent
            ..strokeWidth = 4,
        );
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
      canvas.drawLine(
        a + dir * t,
        a + dir * (t + 5 > len ? len : t + 5),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(CameraStudioPainter old) =>
      old.f != f ||
      old.u != u ||
      old.screenX != screenX ||
      old.focused != focused ||
      old.eye != eye;
}
