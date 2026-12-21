// MA-03-i：视角配对概念动画接入（分镜见 docs/ma-03-g-*、docs/ma-03-h-*）。
// 经 S-12 封装（AnimationService）按资源键播放；本期占位用 CustomPainter（0050）。
// 视觉健康（0043）：无闪烁；标记间隔 ≥ 0.6s；右上角常驻「跳过」；
// 系统「减少动态效果」时改为 4 张静态图逐镜切换。
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:shared/animation/animation.dart';
import 'package:shared/widgets/widgets.dart' show LxButton, LxColors;

import '../unlock/island1_intro.dart';

final AnimationKey viewpointConceptKey = AnimationKey('math.concept.viewpoint');
final AnimationKey topviewConceptKey = AnimationKey('math.concept.topview');

final AnimationKey frontCountConceptKey = AnimationKey(
  'math.concept.frontcount',
);
final AnimationKey occlusionConceptKey = AnimationKey('math.concept.occlusion');
final AnimationKey cubeFacesConceptKey = AnimationKey('math.concept.cubefaces');

final AnimationKey u02OrderConceptKey = AnimationKey(
  'math.concept.u02_order_a',
);
final AnimationKey u02ParenConceptKey = AnimationKey(
  'math.concept.u02_paren_b',
);

enum ConceptKind {
  viewpoint,
  topview,
  frontCount,
  occlusion,
  cubeFaces,
  // MA-32-b：第 2 单元概念动画（分镜见 apps/math/docs/ma-32-a-*）。
  u02Order,
  u02Paren,
}

const Duration conceptDuration = Duration(seconds: 12);
const int conceptShots = 4;

/// MA-04-i：各概念动画的镜数；正方体六个面为 5 镜、15 秒，其余 4 镜、12 秒。
int conceptShotCount(ConceptKind k) =>
    k == ConceptKind.cubeFaces ? 5 : conceptShots;

Duration conceptDurationOf(ConceptKind k) =>
    k == ConceptKind.cubeFaces ? const Duration(seconds: 15) : conceptDuration;

const Map<ConceptKind, List<String>> conceptCaptions = {
  ConceptKind.viewpoint: ['同一个物体', '从左边看', '从上面看', '位置不同，看到的不同'],
  ConceptKind.topview: [
    '站到正上面看',
    '正方体：看到正方形',
    '圆柱看到圆；长方体看到最大的面',
    '从上面看，看到的是顶面',
  ],
  ConceptKind.frontCount: [
    '三个方块排成一排',
    '从正面看，每个都露出来',
    '数一数：1、2、3',
    '没有被挡住，看到 3 个',
  ],
  ConceptKind.occlusion: ['两个方块上下叠放', '我们从上面看', '下面那个被挡住了', '只看到 1 个'],
  ConceptKind.cubeFaces: [
    '这是一个正方体',
    '先看到 3 个面',
    '背后还有 3 个面，一共 6 个',
    '把 6 个面摊开',
    '6 个面都是正方形，大小一样',
  ],
  ConceptKind.u02Order: ['这道算式有两种运算', '乘除跑得快，先算它', '先把它算出来', '再算加减'],
  ConceptKind.u02Paren: ['括号来了', '先算括号里面的', '顺序不同，结果可能不同', '先看括号，再动手'],
};

AnimationKey conceptKey(ConceptKind k) => switch (k) {
  ConceptKind.viewpoint => viewpointConceptKey,
  ConceptKind.topview => topviewConceptKey,
  ConceptKind.frontCount => frontCountConceptKey,
  ConceptKind.occlusion => occlusionConceptKey,
  ConceptKind.cubeFaces => cubeFacesConceptKey,
  ConceptKind.u02Order => u02OrderConceptKey,
  ConceptKind.u02Paren => u02ParenConceptKey,
};

final Color _teal = LxColors.subjectColor('math');
const Color _lamp = LxColors.sun;
const Color _navy = LxColors.text;
final Color _mid = LxColors.gradientOf('math').last;

/// 概念动画：播完或点「跳过」后回调 [onDone]，仅一次。播放期间题干尚未显示，不遮挡题干。
class ConceptAnimation extends StatefulWidget {
  const ConceptAnimation({
    super.key,
    required this.kind,
    required this.onDone,
    this.service,
    this.duration,
  });

  final ConceptKind kind;
  final VoidCallback onDone;
  final AnimationService? service;
  final Duration? duration;

  @override
  State<ConceptAnimation> createState() => _ConceptAnimationState();
}

class _ConceptAnimationState extends State<ConceptAnimation>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  late final AnimationHandle _handle;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: widget.duration ?? conceptDurationOf(widget.kind),
    );
    _handle = (widget.service ?? buildMathAnimationService()).create(
      conceptKey(widget.kind),
    );
    _c.addStatusListener((s) {
      if (s == AnimationStatus.completed) _finish();
    });
    _handle.play();
    _c.forward();
  }

  void _finish() {
    if (_done) return;
    _done = true;
    _c.stop();
    widget.onDone();
  }

  @override
  void dispose() {
    _c.dispose();
    _handle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    return Container(
      key: const Key('concept-animation'),
      color: _navy,
      child: Stack(
        children: [
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _c,
              builder: (context, _) {
                final n = conceptShotCount(widget.kind);
                final shot = (_c.value * n).floor().clamp(0, n - 1);
                final t = reduce ? (shot + 0.5) / n : _c.value;
                return CustomPaint(
                  key: const Key('concept-canvas'),
                  painter: ConceptPainter(widget.kind, t),
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: Container(
                      key: const Key('concept-caption'),
                      margin: const EdgeInsets.only(bottom: 24),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 8,
                      ),
                      color: _navy,
                      child: Text(
                        conceptCaptions[widget.kind]![shot],
                        style: TextStyle(
                          color: LxColors.background,
                          fontSize: 24,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          Positioned(
            top: 0,
            right: 0,
            child: LxButton.secondary(
              key: const Key('concept-skip'),
              label: '跳过',
              expand: false,
              onPressed: _finish,
            ),
          ),
        ],
      ),
    );
  }
}

/// 占位绘制：几何形体 + 平移/淡入，无闪烁。[t] 为 0..1 的总进度。
class ConceptPainter extends CustomPainter {
  ConceptPainter(this.kind, this.t);
  final ConceptKind kind;
  final double t;

  int get _n => conceptShotCount(kind);
  double get _k => (t * _n) % 1.0;
  int get _shot => (t * _n).floor().clamp(0, _n - 1);

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height * 0.42);
    final s = math.min(size.width, size.height) * 0.18;
    switch (kind) {
      case ConceptKind.viewpoint:
        _viewpoint(canvas, c, s);
      case ConceptKind.topview:
        _topview(canvas, c, s);
      case ConceptKind.frontCount:
        _frontCount(canvas, c, s);
      case ConceptKind.occlusion:
        _occlusion(canvas, c, s);
      case ConceptKind.cubeFaces:
        _cubeFaces(canvas, c, s);
      case ConceptKind.u02Order:
        _u02Order(canvas, c, s);
      case ConceptKind.u02Paren:
        _u02Paren(canvas, c, s);
    }
  }

  Paint _fill(Color color, [double a = 1]) =>
      Paint()..color = color.withValues(alpha: a.clamp(0.0, 1.0));

  /// MA-41：实物积木画成立体块（斜二测：正面 [front]，顶面、右侧面往右上退后）。
  /// 只用于「实物」；从某一面看到的形状（视图）仍画平面。
  void _cube(Canvas canvas, Rect front, Color color, [double a = 1]) {
    final d = Offset(front.width * 0.38, -front.width * 0.32);
    final top = Path()
      ..moveTo(front.left, front.top)
      ..lineTo(front.right, front.top)
      ..lineTo(front.right + d.dx, front.top + d.dy)
      ..lineTo(front.left + d.dx, front.top + d.dy)
      ..close();
    final right = Path()
      ..moveTo(front.right, front.bottom)
      ..lineTo(front.right + d.dx, front.bottom + d.dy)
      ..lineTo(front.right + d.dx, front.top + d.dy)
      ..lineTo(front.right, front.top)
      ..close();
    final edge = Paint()
      ..color = const Color(0xFF1E3C46).withValues(alpha: a.clamp(0.0, 1.0))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    canvas.drawPath(
      top,
      _fill(Color.lerp(color, const Color(0xFFFFFFFF), 0.4)!, a),
    );
    canvas.drawPath(top, edge);
    canvas.drawPath(
      right,
      _fill(Color.lerp(color, const Color(0xFF000000), 0.25)!, a),
    );
    canvas.drawPath(right, edge);
    canvas.drawRect(front, _fill(color, a));
    canvas.drawRect(front, edge);
  }

  void _viewpoint(Canvas canvas, Offset c, double s) {
    final k = _k;
    // 镜 1：左、上位置标记依次淡入（间隔 0.6s），其后保持；镜 2/3 对应标记亮起。
    final leftA = _shot == 0 ? (k - 0.1) * 5 : 1.0;
    final topA = _shot == 0 ? (k - 0.3) * 5 : 1.0;
    canvas.drawCircle(
      c + Offset(-s * 2.2, 0),
      s * 0.18,
      _fill(_shot == 1 ? _lamp : _mid, leftA),
    );
    canvas.drawCircle(
      c + Offset(0, -s * 1.8),
      s * 0.18,
      _fill(_shot == 2 ? _lamp : _mid, topA),
    );
    switch (_shot) {
      case 0:
      case 2:
        _cube(canvas, Rect.fromCenter(center: c, width: s, height: s), _teal);
      case 1:
        final w = s * (0.3 + 0.3 * k);
        canvas.drawRect(
          Rect.fromLTWH(c.dx - s / 2, c.dy - s / 2, s, s),
          _fill(_teal),
        );
        canvas.drawRect(
          Rect.fromLTWH(c.dx - s / 2 - w, c.dy - s / 2, w, s),
          _fill(_mid),
        );
      default:
        _cube(
          canvas,
          Rect.fromCenter(center: c + Offset(-s, 0), width: s, height: s),
          _teal,
          k * 2,
        );
        canvas.drawRect(
          Rect.fromCenter(center: c + Offset(s, 0), width: s, height: s * 0.6),
          _fill(_mid, k * 2),
        );
        _shishi(canvas, c + Offset(0, s * 1.4), k);
    }
  }

  void _topview(Canvas canvas, Offset c, double s) {
    final k = _k;
    switch (_shot) {
      case 0:
        canvas.drawRect(
          Rect.fromCenter(center: c, width: s, height: s),
          _fill(_teal),
        );
        canvas.drawCircle(
          c + Offset(0, -s * 1.8 + s * 0.6 * k),
          s * 0.18,
          _fill(_lamp, k * 3),
        );
      case 1:
        canvas.drawRect(
          Rect.fromCenter(center: c, width: s, height: s * (1.4 - 0.4 * k)),
          _fill(_teal),
        );
      case 2:
        canvas.drawCircle(
          c + Offset(-s * 1.1, 0),
          s * 0.5,
          _fill(_teal, k * 5),
        );
        canvas.drawRect(
          Rect.fromCenter(
            center: c + Offset(s * 1.2, 0),
            width: s * 1.4,
            height: s * 0.8,
          ),
          _fill(_mid, (k - 0.2) * 2.5),
        );
      default:
        canvas.drawRect(
          Rect.fromCenter(center: c + Offset(-s * 1.6, 0), width: s, height: s),
          _fill(_teal, k * 2),
        );
        canvas.drawCircle(c, s * 0.5, _fill(_teal, k * 2));
        canvas.drawRect(
          Rect.fromCenter(
            center: c + Offset(s * 1.6, 0),
            width: s * 1.4,
            height: s * 0.8,
          ),
          _fill(_mid, k * 2),
        );
        _shishi(canvas, c + Offset(0, s * 1.4), k);
    }
  }

  // MA-04-f：三个方块并排，从正面看都露出来，数出 3 个。
  void _frontCount(Canvas canvas, Offset c, double s) {
    final k = _k;
    for (var i = 0; i < 3; i++) {
      // 镜 1：依次滑入（间隔 0.6s，即 k 间隔 0.2）；之后保持。
      final a = _shot == 0 ? ((k - 0.2 * i) * 5).clamp(0.0, 1.0) : 1.0;
      final slide = _shot == 0 ? (1 - a) * s * 0.6 : 0.0;
      _cube(
        canvas,
        Rect.fromCenter(
          center: c + Offset((i - 1) * s * 1.3 - slide, 0),
          width: s,
          height: s,
        ),
        _shot == 1 ? _lamp : _teal,
        a,
      );
      if (_shot >= 2) {
        // 镜 3：1、2、3 依次淡入（间隔约 0.8s）；用 1、2、3 个点示意数字。
        final na = _shot == 2 ? ((k - 0.27 * i) * 5).clamp(0.0, 1.0) : 1.0;
        for (var j = 0; j <= i; j++) {
          canvas.drawCircle(
            c + Offset((i - 1) * s * 1.3 + (j - i / 2) * s * 0.25, -s * 1.1),
            s * 0.07,
            _fill(_lamp, na),
          );
        }
      }
    }
    // 镜 1/2：正面「眼睛」标记，镜 2 平移到正前方。
    if (_shot <= 1) {
      final x = _shot == 0 ? -s * 2.6 : -s * 2.6 * (1 - k);
      canvas.drawCircle(c + Offset(x, s * 1.4), s * 0.16, _fill(_lamp));
    }
    if (_shot == 3) _shishi(canvas, c + Offset(0, s * 1.4), k);
  }

  // MA-04-g：两块叠放，从上面看被挡住，只见 1 个。
  void _occlusion(Canvas canvas, Offset c, double s) {
    final k = _k;
    switch (_shot) {
      case 0:
        _cube(
          canvas,
          Rect.fromCenter(center: c + Offset(0, s * 0.5), width: s, height: s),
          _mid,
          k * 4,
        );
        final drop = (1 - (k * 2).clamp(0.0, 1.0)) * s * 0.8;
        _cube(
          canvas,
          Rect.fromCenter(
            center: c + Offset(0, -s * 0.5 - drop),
            width: s,
            height: s,
          ),
          _teal,
          (k * 3).clamp(0.0, 1.0),
        );
      case 1:
        _cube(
          canvas,
          Rect.fromCenter(center: c + Offset(0, s * 0.5), width: s, height: s),
          _mid,
        );
        _cube(
          canvas,
          Rect.fromCenter(center: c + Offset(0, -s * 0.5), width: s, height: s),
          _teal,
        );
        canvas.drawCircle(
          c + Offset(0, -s * 2.2 + s * 0.5 * k),
          s * 0.18,
          _fill(_lamp),
        );
      default:
        // 俯视图：上层在前；下层灰色轮廓在其后（镜 3 淡入）。
        final outline = Paint()
          ..color = const Color(0xFF9AA5B1)
              .withValues(alpha: (_shot == 2 ? k * 2 : 1.0).clamp(0.0, 1.0))
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3;
        canvas.drawRect(
          Rect.fromCenter(
            center: c + Offset(s * 0.15, s * 0.15),
            width: s,
            height: s,
          ),
          outline,
        );
        canvas.drawRect(
          Rect.fromCenter(center: c, width: s, height: s),
          _fill(_shot == 2 ? _lamp : _teal),
        );
        if (_shot == 3) _shishi(canvas, c + Offset(0, s * 1.4), k);
    }
  }

  // MA-04-h：正方体 6 个面，先见 3 个，背后 3 个，摊开成十字，大小一样。
  void _cubeFaces(Canvas canvas, Offset c, double s) {
    final k = _k;
    final d = s * 0.4;
    final front = Rect.fromCenter(center: c, width: s, height: s);
    final topFace = Path()
      ..moveTo(front.left, front.top)
      ..lineTo(front.left + d, front.top - d)
      ..lineTo(front.right + d, front.top - d)
      ..lineTo(front.right, front.top)
      ..close();
    final rightFace = Path()
      ..moveTo(front.right, front.top)
      ..lineTo(front.right + d, front.top - d)
      ..lineTo(front.right + d, front.bottom - d)
      ..lineTo(front.right, front.bottom)
      ..close();
    if (_shot <= 2) {
      final a = _shot == 0 ? (k * 3).clamp(0.0, 1.0) : 1.0;
      // 镜 2：上、前、右依次高亮，每面约 1s。
      final hi = _shot == 1 ? (k * 3).floor().clamp(0, 2) : -1;
      canvas.drawPath(topFace, _fill(hi == 0 ? _lamp : _teal, a));
      canvas.drawRect(front, _fill(hi == 1 ? _lamp : _mid, a));
      canvas.drawPath(rightFace, _fill(hi == 2 ? _lamp : _teal, a * 0.8));
      if (_shot == 2) {
        final dash = Paint()
          ..color = const Color(0xFF9AA5B1)
              .withValues(alpha: (k * 2).clamp(0.0, 1.0))
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2;
        canvas.drawRect(front.shift(Offset(d, -d)), dash);
      }
      return;
    }
    // 镜 4：十字展开；镜 5：6 个相同正方形并排。
    final cell = s * 0.7;
    const cross = [
      Offset(0, -1),
      Offset(-1, 0),
      Offset(0, 0),
      Offset(1, 0),
      Offset(2, 0),
      Offset(0, 1),
    ];
    final p = (k * 1.5).clamp(0.0, 1.0);
    for (var i = 0; i < 6; i++) {
      final from = _shot == 3 ? Offset.zero : cross[i];
      final to = _shot == 3 ? cross[i] : Offset(i - 2.5, 0);
      canvas.drawRect(
        Rect.fromCenter(
          center: c + Offset.lerp(from, to, p)! * (cell * 1.05),
          width: cell,
          height: cell,
        ),
        _fill(_teal),
      );
    }
    if (_shot == 4) _shishi(canvas, c + Offset(0, s * 1.4), k);
  }

  // MA-32-b：u02_order_a。方块串「□ + □□ × □」：先乘后加（抽象方块，不含具体题）。
  void _u02Order(Canvas canvas, Offset c, double s) {
    final k = _k;
    final u = s * 0.5;
    // 镜 1：算式三段依次淡入（间隔 ≥ 0.6s）；其后保持。
    double a(int i) => _shot == 0 ? ((k - i * 0.25) * 4).clamp(0.0, 1.0) : 1.0;
    final add = Offset(-u * 3.2, 0);
    final mul = Offset(u * 1.6, 0);
    // 镜 3：圈内两块平移合并为一个结果块。
    final merge = _shot == 2
        ? (k * 1.5).clamp(0.0, 1.0)
        : (_shot > 2 ? 1.0 : 0.0);
    canvas.drawRect(
      Rect.fromCenter(center: c + add, width: u, height: u),
      _fill(_mid, a(0)),
    );
    canvas.drawCircle(c + Offset(-u * 1.6, 0), u * 0.12, _fill(_lamp, a(1)));
    final left = Offset.lerp(Offset(u * 0.6, 0), Offset(u * 1.1, 0), merge)!;
    final right = Offset.lerp(Offset(u * 2.6, 0), Offset(u * 1.1, 0), merge)!;
    final w = merge >= 1 ? u * 1.6 : u;
    canvas.drawRect(
      Rect.fromCenter(center: c + left, width: w, height: u),
      _fill(_teal, a(2)),
    );
    if (merge < 1) {
      canvas.drawRect(
        Rect.fromCenter(center: c + right, width: u, height: u),
        _fill(_teal, a(2)),
      );
    }
    if (_shot >= 1) {
      final frame = Paint()
        ..color = _lamp.withValues(
          alpha: _shot == 1 ? (k * 2).clamp(0.0, 1.0) : 1,
        )
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: c + mul, width: u * 4.4, height: u * 1.8),
          const Radius.circular(8),
        ),
        frame,
      );
    }
    if (_shot == 3) {
      canvas.drawLine(
        c + add + Offset(u, 0),
        c + mul - Offset(u * 2.3, 0),
        Paint()
          ..color = _lamp.withValues(alpha: (k * 2).clamp(0.0, 1.0))
          ..strokeWidth = 4,
      );
      _shishi(canvas, c + Offset(-u * 1.6, u * 2), k);
    }
  }

  // MA-32-b：u02_paren_b。同一串方块加括号；有 / 无括号两条路线，无闪烁。
  void _u02Paren(Canvas canvas, Offset c, double s) {
    final k = _k;
    final u = s * 0.5;
    final stroke = Paint()
      ..color = _lamp
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5;
    Rect cell(int i, Offset o) => Rect.fromCenter(
      center: c + o + Offset((i - 1) * u * 1.4, 0),
      width: u,
      height: u,
    );
    if (_shot <= 1) {
      for (var i = 0; i < 3; i++) {
        canvas.drawRect(cell(i, Offset.zero), _fill(i == 0 ? _mid : _teal));
      }
      // 镜 1：括号自两侧滑入；镜 2：括号内淡入高亮。
      final slide = _shot == 0 ? (k * 1.5).clamp(0.0, 1.0) : 1.0;
      final half = u * 1.0 * (1.2 - 0.2 * slide) + u * 0.45;
      final x0 = c.dx + u * 0.7 - half - u * 0.3;
      final x1 = c.dx + u * 0.7 + half + u * 0.3;
      canvas.drawRect(
        Rect.fromLTRB(x0, c.dy - u, x0 + 6, c.dy + u),
        _fill(_lamp, slide),
      );
      canvas.drawRect(
        Rect.fromLTRB(x1 - 6, c.dy - u, x1, c.dy + u),
        _fill(_lamp, slide),
      );
      if (_shot == 1) {
        canvas.drawRect(
          Rect.fromLTRB(x0 + 6, c.dy - u, x1 - 6, c.dy + u),
          _fill(_lamp, 0.25 * (k * 2).clamp(0.0, 1.0)),
        );
      }
      return;
    }
    // 镜 3：左右两条路线箭头依次出现（间隔 ≥ 0.6s）；镜 4：两个结果块并排。
    final aL = _shot == 2 ? ((k - 0.1) * 4).clamp(0.0, 1.0) : 1.0;
    final aR = _shot == 2 ? ((k - 0.4) * 4).clamp(0.0, 1.0) : 1.0;
    final l = c + Offset(-s * 1.3, 0);
    final r = c + Offset(s * 1.3, 0);
    if (_shot == 2) {
      for (final e in [(l, aL), (r, aR)]) {
        canvas.drawLine(
          e.$1 - Offset(0, u),
          e.$1 + Offset(0, u),
          Paint()
            ..color = _teal.withValues(alpha: e.$2)
            ..strokeWidth = 5,
        );
        canvas.drawPath(
          Path()
            ..moveTo(e.$1.dx - 10, e.$1.dy + u - 12)
            ..lineTo(e.$1.dx, e.$1.dy + u)
            ..lineTo(e.$1.dx + 10, e.$1.dy + u - 12),
          Paint()
            ..color = _teal.withValues(alpha: e.$2)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 5,
        );
      }
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: l, width: u * 3, height: u * 2.6),
          const Radius.circular(8),
        ),
        stroke..color = _lamp.withValues(alpha: aL),
      );
    } else {
      canvas.drawRect(
        Rect.fromCenter(center: l, width: u * 1.4, height: u * 1.4),
        _fill(_teal, (k * 2).clamp(0.0, 1.0)),
      );
      canvas.drawRect(
        Rect.fromCenter(center: r, width: u * 2.2, height: u * 1.4),
        _fill(_mid, (k * 2).clamp(0.0, 1.0)),
      );
      _shishi(canvas, c + Offset(0, s * 1.4), k);
    }
  }

  // 视视占位：灯黄小圆，轻微上下起伏（非人形，0006 A4）。
  void _shishi(Canvas canvas, Offset at, double k) {
    canvas.drawCircle(
      at + Offset(0, math.sin(k * math.pi * 2) * 4),
      10,
      _fill(_lamp),
    );
  }

  @override
  bool shouldRepaint(ConceptPainter old) => old.t != t || old.kind != kind;
}
