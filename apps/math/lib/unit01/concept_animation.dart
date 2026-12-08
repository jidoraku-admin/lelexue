// MA-03-i：视角配对概念动画接入（分镜见 docs/ma-03-g-*、docs/ma-03-h-*）。
// 经 S-12 封装（AnimationService）按资源键播放；本期占位用 CustomPainter（0050）。
// 视觉健康（0043）：无闪烁；标记间隔 ≥ 0.6s；右上角常驻「跳过」；
// 系统「减少动态效果」时改为 4 张静态图逐镜切换。
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:shared/animation/animation.dart';

import '../unlock/island1_intro.dart';

final AnimationKey viewpointConceptKey = AnimationKey('math.concept.viewpoint');
final AnimationKey topviewConceptKey = AnimationKey('math.concept.topview');

final AnimationKey frontCountConceptKey = AnimationKey(
  'math.concept.frontcount',
);
final AnimationKey occlusionConceptKey = AnimationKey('math.concept.occlusion');
final AnimationKey cubeFacesConceptKey = AnimationKey('math.concept.cubefaces');

enum ConceptKind { viewpoint, topview, frontCount, occlusion, cubeFaces }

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
};

AnimationKey conceptKey(ConceptKind k) => switch (k) {
  ConceptKind.viewpoint => viewpointConceptKey,
  ConceptKind.topview => topviewConceptKey,
  ConceptKind.frontCount => frontCountConceptKey,
  ConceptKind.occlusion => occlusionConceptKey,
  ConceptKind.cubeFaces => cubeFacesConceptKey,
};

const Color _teal = Color(0xFF46BEBE);
const Color _lamp = Color(0xFFFFD23C);
const Color _navy = Color(0xFF233246);
const Color _mid = Color(0xFF3C7882);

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
                        style: const TextStyle(
                          color: Color(0xFFFFFFFF),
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
            child: TextButton(
              key: const Key('concept-skip'),
              onPressed: _finish,
              child: const Text(
                '跳过',
                style: TextStyle(color: Color(0xFFFFFFFF), fontSize: 18),
              ),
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
    }
  }

  Paint _fill(Color color, [double a = 1]) =>
      Paint()..color = color.withValues(alpha: a.clamp(0.0, 1.0));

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
        canvas.drawRect(
          Rect.fromCenter(center: c, width: s, height: s),
          _fill(_teal),
        );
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
        canvas.drawRect(
          Rect.fromCenter(center: c + Offset(-s, 0), width: s, height: s),
          _fill(_teal, k * 2),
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
      canvas.drawRect(
        Rect.fromCenter(
          center: c + Offset((i - 1) * s * 1.3 - slide, 0),
          width: s,
          height: s,
        ),
        _fill(_shot == 1 ? _lamp : _teal, a),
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
        canvas.drawRect(
          Rect.fromCenter(center: c + Offset(0, s * 0.5), width: s, height: s),
          _fill(_mid, k * 4),
        );
        final drop = (1 - (k * 2).clamp(0.0, 1.0)) * s * 0.8;
        canvas.drawRect(
          Rect.fromCenter(
            center: c + Offset(0, -s * 0.5 - drop),
            width: s,
            height: s,
          ),
          _fill(_teal, (k * 3).clamp(0.0, 1.0)),
        );
      case 1:
        canvas.drawRect(
          Rect.fromCenter(center: c + Offset(0, s * 0.5), width: s, height: s),
          _fill(_mid),
        );
        canvas.drawRect(
          Rect.fromCenter(center: c + Offset(0, -s * 0.5), width: s, height: s),
          _fill(_teal),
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
