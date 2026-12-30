// MA-07-c：经验与升级特效接入（分镜见 docs/ma-07-b-xp-levelup-effects-storyboard.md）。
// 经 S-12 封装（AnimationService）按资源键播放；本期占位用 CustomPainter（0050）。
// 视觉健康（0043）：无闪烁；星点出现间隔 ≥ 0.35s；升级特效右上角常驻「跳过」；
// 系统「减少动态效果」时改静态显示。
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:shared/animation/animation.dart';
import 'package:shared/widgets/widgets.dart' show LxButton, LxColors, LxTheme;

import '../unlock/island1_intro.dart';

final AnimationKey xpGainKey = AnimationKey('math.xp.gain');
final AnimationKey levelUpKey = AnimationKey('math.xp.levelup');

const Duration xpGainDuration = Duration(milliseconds: 1500);
const Duration levelUpDuration = Duration(seconds: 4);

String xpGainText(int n) => '+$n 经验';
String levelUpTitle(int level) => '升到 $level 级';
const String levelUpCaption = '继续加油';

/// 当前等级内的经验进度 0..1。
double xpProgress(int xp, int xpPerLevel) =>
    xpPerLevel <= 0 ? 0 : (xp % xpPerLevel) / xpPerLevel;

/// 经验条（入口页常驻）。[progress] 变化时平滑填充。
class XpBar extends StatelessWidget {
  const XpBar({super.key, required this.progress});
  final double progress;

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    return TweenAnimationBuilder<double>(
      tween: Tween(end: progress.clamp(0.0, 1.0)),
      duration: reduce ? Duration.zero : const Duration(milliseconds: 300),
      builder: (context, v, _) => ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: LinearProgressIndicator(
          key: const Key('math-xp-bar'),
          value: v,
          minHeight: 12,
          color: LxColors.subjectColor('math'),
          backgroundColor: LxColors.subjectTint('math'),
        ),
      ),
    );
  }
}

/// 特效 A：获得经验飘字（约 1.5 秒，不拦截点击，无需跳过）。播完回调 [onDone]。
class XpGainEffect extends StatefulWidget {
  const XpGainEffect({
    super.key,
    required this.gained,
    required this.onDone,
    this.service,
    this.duration = xpGainDuration,
  });

  final int gained;
  final VoidCallback onDone;
  final AnimationService? service;
  final Duration duration;

  @override
  State<XpGainEffect> createState() => _XpGainEffectState();
}

class _XpGainEffectState extends State<XpGainEffect>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  late final AnimationHandle _handle;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: widget.duration);
    _handle = (widget.service ?? buildMathAnimationService()).create(xpGainKey);
    _c.addStatusListener((s) {
      if (s == AnimationStatus.completed) widget.onDone();
    });
    _handle.play();
    _c.forward();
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
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final t = reduce ? 0.5 : _c.value;
          // 前 1/3 淡入上浮；之后保持；末段（>0.8）淡出。
          final rise = (t / (1 / 3)).clamp(0.0, 1.0);
          final fadeOut = t > 0.8 ? (1 - (t - 0.8) / 0.2).clamp(0.0, 1.0) : 1.0;
          return Align(
            alignment: const Alignment(0, 0.2),
            child: Opacity(
              opacity: rise * fadeOut,
              child: Transform.translate(
                offset: Offset(0, reduce ? 0 : -24 * rise),
                child: Container(
                  key: const Key('xp-gain-text'),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 6,
                  ),
                  color: LxColors.text,
                  child: Text(
                    xpGainText(widget.gained),
                    // 浮层在 Overlay 里，没有 Material 的默认字体：不写字体就退回 Roboto，
                    // 「经验」二字会去 fonts.gstatic.com 现取 Noto Sans SC，还带着默认的下划线。
                    style: const TextStyle(
                      fontFamily: LxTheme.fontFamily,
                      decoration: TextDecoration.none,
                      color: LxColors.sun,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// 特效 B：升级（约 4 秒，可跳过）。播完或跳过后只回调一次 [onDone]。
class LevelUpPage extends StatefulWidget {
  const LevelUpPage({
    super.key,
    required this.level,
    required this.onDone,
    this.service,
    this.duration = levelUpDuration,
  });

  final int level;
  final VoidCallback onDone;
  final AnimationService? service;
  final Duration duration;

  @override
  State<LevelUpPage> createState() => _LevelUpPageState();
}

class _LevelUpPageState extends State<LevelUpPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  late final AnimationHandle _handle;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: widget.duration);
    _handle = (widget.service ?? buildMathAnimationService()).create(
      levelUpKey,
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
      backgroundColor: LxColors.text,
      body: Stack(
        children: [
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _c,
              builder: (context, _) {
                // 减少动态效果：固定取镜 3 末态（静态徽标 + 字幕）。
                final t = reduce ? 0.9 : _c.value;
                return CustomPaint(
                  key: const Key('levelup-canvas'),
                  painter: LevelUpPainter(t, widget.level),
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: _caption(t),
                  ),
                );
              },
            ),
          ),
          Positioned(
            top: 0,
            right: 0,
            child: SafeArea(
              child: LxButton.secondary(
                key: const Key('levelup-skip'),
                label: '跳过',
                expand: false,
                onPressed: _finish,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // 镜 2（1–2.5s）「升到 N 级」；镜 3（2.5–4s）「继续加油」。
  Widget _caption(double t) {
    if (t < 0.25) return const SizedBox.shrink();
    final text = t < 0.625 ? levelUpTitle(widget.level) : levelUpCaption;
    return SafeArea(
      child: Container(
        key: const Key('levelup-caption'),
        margin: const EdgeInsets.only(bottom: 24),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
        color: LxColors.text,
        child: Text(
          text,
          style: TextStyle(
            fontFamily: LxTheme.fontFamily,
            decoration: TextDecoration.none,
            color: LxColors.background,
            fontSize: 28,
          ),
        ),
      ),
    );
  }
}

/// 占位画面：经验条填满、圆形徽标缩放一次（0.6→1.0）、6 颗星点依次散开淡出。
class LevelUpPainter extends CustomPainter {
  LevelUpPainter(this.t, this.level);

  /// 0..1，对应 0–4 秒。
  final double t;
  final int level;

  static double _seg(double t, double from, double to) =>
      ((t * 4 - from) / (to - from)).clamp(0.0, 1.0);

  /// 星点出现时刻（秒）：间隔 0.35s（0043），从 2.2s 起，最后一颗 3.95s。
  static double starAppear(int i) => 2.2 + 0.35 * i;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);

    // 镜 1：经验条填满，条端亮起灯黄。
    final fill = _seg(t, 0, 1);
    final bar = Rect.fromLTWH(
      size.width * 0.15,
      size.height * 0.2,
      size.width * 0.7,
      12,
    );
    canvas.drawRect(bar, Paint()..color = LxColors.gradientOf('math').last);
    canvas.drawRect(
      Rect.fromLTWH(bar.left, bar.top, bar.width * fill, bar.height),
      Paint()..color = LxColors.subjectColor('math'),
    );
    if (fill >= 1) {
      canvas.drawCircle(
        Offset(bar.right, bar.center.dy),
        8,
        Paint()..color = LxColors.sun,
      );
    }

    // 镜 2：徽标缩放 0.6→1.0，仅一次，不弹跳。
    final pop = _seg(t, 1, 2.5);
    if (pop > 0) {
      final k = 0.6 + 0.4 * pop;
      canvas.drawCircle(c, 56 * k, Paint()..color = LxColors.sun);
      final tp = TextPainter(
        text: TextSpan(
          text: '$level',
          style: TextStyle(
            fontFamily: LxTheme.fontFamily,
            color: LxColors.text,
            fontSize: 48 * k,
            fontWeight: FontWeight.bold,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, c - Offset(tp.width / 2, tp.height / 2));
    }

    // 镜 3：6 颗星点依次出现，缓慢散开并淡出。
    for (var i = 0; i < 6; i++) {
      final from = starAppear(i);
      final a = _seg(t, from, from + 1.0);
      if (a <= 0) continue;
      final ang = math.pi * 2 * i / 6;
      final d = 80 + 40 * a;
      canvas.drawCircle(
        c + Offset(math.cos(ang) * d, math.sin(ang) * d),
        4,
        Paint()..color = LxColors.sun.withValues(alpha: 1 - a),
      );
    }
  }

  @override
  bool shouldRepaint(LevelUpPainter old) => old.t != t || old.level != level;
}
