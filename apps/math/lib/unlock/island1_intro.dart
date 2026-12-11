// MA-02-c：第 1 岛入岛过场（分镜见 docs/ma-02-b-island1-intro-storyboard.md）。
// 经 S-12 封装（AnimationService）按资源键播放；引擎缺失时回退 widget（本期占位用 CustomPainter）。
// 视觉健康（0043）：无闪烁、字幕白字深蓝灰底、右上角常驻「跳过」、减少动态效果时改静态逐镜切换。
import 'package:material_ui/material_ui.dart';
import 'package:shared/animation/animation.dart';
import 'package:shared/animation/animation_impl.dart';

final AnimationKey island1IntroKey = AnimationKey('math.island1.intro');

/// 过场总长与分镜数（每镜 2 秒，共 12 秒）。
const Duration island1IntroDuration = Duration(seconds: 12);
const int island1IntroShots = 6;
const String island1IntroCaption = '观察物体';

AnimationService buildMathAnimationService() {
  final s = DefaultAnimationService();
  s.register(island1IntroKey, AnimationKind.oneShot);
  // MA-07-c：经验与升级特效（键与 xp/xp_effects.dart 一致，避免循环引用）。
  s.register(AnimationKey('math.xp.gain'), AnimationKind.oneShot);
  s.register(AnimationKey('math.xp.levelup'), AnimationKind.oneShot);
  // MA-03-i：视角配对概念动画（键与 unit01/concept_animation.dart 一致）。
  s.register(AnimationKey('math.concept.viewpoint'), AnimationKind.oneShot);
  s.register(AnimationKey('math.concept.topview'), AnimationKind.oneShot);
  // MA-04-i：观察选择概念动画（键与 unit01/concept_animation.dart 一致）。
  s.register(AnimationKey('math.concept.frontcount'), AnimationKind.oneShot);
  s.register(AnimationKey('math.concept.occlusion'), AnimationKind.oneShot);
  s.register(AnimationKey('math.concept.cubefaces'), AnimationKind.oneShot);
  // MA-32-b：第 2 单元概念动画（键与 unit01/concept_animation.dart 一致）。
  s.register(AnimationKey('math.concept.u02_order_a'), AnimationKind.oneShot);
  s.register(AnimationKey('math.concept.u02_paren_b'), AnimationKind.oneShot);
  // MA-05-d：视视向导状态机（键与 unit01/shishi_guide.dart 一致）。
  s.register(AnimationKey('math.guide.shishi'), AnimationKind.stateMachine);
  return s;
}

class Island1IntroPage extends StatefulWidget {
  const Island1IntroPage({
    super.key,
    required this.onDone,
    this.service,
    this.duration = island1IntroDuration,
  });

  /// 播完或点「跳过」后调用，仅一次。
  final VoidCallback onDone;
  final AnimationService? service;
  final Duration duration;

  @override
  State<Island1IntroPage> createState() => _Island1IntroPageState();
}

class _Island1IntroPageState extends State<Island1IntroPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  late final AnimationHandle _handle;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: widget.duration);
    _handle = (widget.service ?? buildMathAnimationService()).create(
      island1IntroKey,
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
    return Scaffold(
      backgroundColor: const Color(0xFF233246),
      body: Stack(
        children: [
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _c,
              builder: (context, _) {
                final shot = (_c.value * island1IntroShots).floor().clamp(
                  0,
                  island1IntroShots - 1,
                );
                // 减少动态效果：每镜取镜内固定进度，逐镜静态切换。
                final t = reduce ? (shot + 0.5) / island1IntroShots : _c.value;
                return CustomPaint(
                  key: const Key('island1-intro-canvas'),
                  painter: Island1IntroPainter(t),
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: _caption(shot, t),
                  ),
                );
              },
            ),
          ),
          Positioned(
            top: 0,
            right: 0,
            child: SafeArea(
              child: TextButton(
                key: const Key('island1-intro-skip'),
                onPressed: _finish,
                child: const Text(
                  '跳过',
                  style: TextStyle(color: Color(0xFFFFFFFF), fontSize: 18),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // 镜 5（8–10s）出现字幕；镜 6 随画面淡出。
  Widget _caption(int shot, double t) {
    if (shot < 4) return const SizedBox.shrink();
    final opacity = shot == 4
        ? 1.0
        : (1 - (t * island1IntroShots - 5)).clamp(0.0, 1.0);
    return SafeArea(
      child: Opacity(
        opacity: opacity,
        child: Container(
          key: const Key('island1-intro-caption'),
          margin: const EdgeInsets.only(bottom: 24),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
          color: const Color(0xFF233246),
          child: const Text(
            island1IntroCaption,
            style: TextStyle(color: Color(0xFFFFFFFF), fontSize: 28),
          ),
        ),
      ),
    );
  }
}

/// 占位画面：海面渐变、岛体椭圆、3 盏灯逐盏淡入（间隔 0.4s）、数字门滑开。
class Island1IntroPainter extends CustomPainter {
  Island1IntroPainter(this.t);

  /// 0..1，对应 0–12 秒。
  final double t;

  static double _seg(double t, double from, double to) =>
      ((t * 12 - from) / (to - from)).clamp(0.0, 1.0);

  @override
  void paint(Canvas canvas, Size size) {
    final sea = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF1E5A78), Color(0xFF46BEBE)],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, sea);

    final fadeIn = _seg(t, 0, 2);
    final scale = 1 + 0.6 * _seg(t, 2, 4) - 0.4 * _seg(t, 8, 10);
    final c = size.center(Offset.zero);
    final w = size.width * 0.4 * scale;
    final h = size.height * 0.18 * scale;
    final island = Rect.fromCenter(center: c, width: w, height: h);
    canvas.drawOval(
      island,
      Paint()..color = const Color(0xFF3C7882).withValues(alpha: fadeIn),
    );

    // 镜 2：3 盏灯逐盏点亮，间隔 0.4s。
    for (var i = 0; i < 3; i++) {
      final a = _seg(t, 2.4 + 0.4 * i, 2.8 + 0.4 * i);
      canvas.drawCircle(
        Offset(island.left + w * (0.3 + 0.2 * i), island.top + h * 0.3),
        6 * scale,
        Paint()..color = const Color(0xFFFFD23C).withValues(alpha: a),
      );
    }

    // 镜 4：数字门向两侧滑开。
    if (_seg(t, 6, 7) > 0 || _seg(t, 4, 6) > 0) {
      final door = Rect.fromCenter(
        center: Offset(c.dx, island.bottom - h * 0.25),
        width: w * 0.2,
        height: h * 0.45,
      );
      canvas.drawRect(
        door,
        Paint()..color = const Color(0xFFFFD23C).withValues(alpha: 0.9),
      );
      final slide = _seg(t, 6, 7);
      final half = door.width / 2;
      final panel = Paint()..color = const Color(0xFF233246);
      canvas.drawRect(
        Rect.fromLTWH(door.left - half * slide, door.top, half, door.height),
        panel,
      );
      canvas.drawRect(
        Rect.fromLTWH(
          door.center.dx + half * slide,
          door.top,
          half,
          door.height,
        ),
        panel,
      );
    }

    // 镜 6：淡出为纯 #233246。
    final out = _seg(t, 10, 12);
    if (out > 0) {
      canvas.drawRect(
        Offset.zero & size,
        Paint()..color = const Color(0xFF233246).withValues(alpha: out),
      );
    }
  }

  @override
  bool shouldRepaint(Island1IntroPainter old) => old.t != t;
}
