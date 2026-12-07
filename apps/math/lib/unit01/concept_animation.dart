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

enum ConceptKind { viewpoint, topview }

const Duration conceptDuration = Duration(seconds: 12);
const int conceptShots = 4;

const Map<ConceptKind, List<String>> conceptCaptions = {
  ConceptKind.viewpoint: ['同一个物体', '从左边看', '从上面看', '位置不同，看到的不同'],
  ConceptKind.topview: [
    '站到正上面看',
    '正方体：看到正方形',
    '圆柱看到圆；长方体看到最大的面',
    '从上面看，看到的是顶面',
  ],
};

AnimationKey conceptKey(ConceptKind k) =>
    k == ConceptKind.viewpoint ? viewpointConceptKey : topviewConceptKey;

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
    this.duration = conceptDuration,
  });

  final ConceptKind kind;
  final VoidCallback onDone;
  final AnimationService? service;
  final Duration duration;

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
    _c = AnimationController(vsync: this, duration: widget.duration);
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
                final shot = (_c.value * conceptShots).floor().clamp(
                  0,
                  conceptShots - 1,
                );
                final t = reduce ? (shot + 0.5) / conceptShots : _c.value;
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

  double get _k => (t * conceptShots) % 1.0;
  int get _shot => (t * conceptShots).floor().clamp(0, conceptShots - 1);

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height * 0.42);
    final s = math.min(size.width, size.height) * 0.18;
    if (kind == ConceptKind.viewpoint) {
      _viewpoint(canvas, c, s);
    } else {
      _topview(canvas, c, s);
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
          Rect.fromCenter(
            center: c + Offset(s, 0),
            width: s,
            height: s * 0.6,
          ),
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
