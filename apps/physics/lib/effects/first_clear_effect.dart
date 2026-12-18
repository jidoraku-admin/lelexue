// 一次性特效占位：首关成功与「机械运动观测区」徽章预览（PH-105-b，决定 0052：学科自绘占位）。
// 占位：CustomPainter 简单动画，不使用 Lottie；正式素材属下一期。接入见 PH-105-c（经 S-12 封装）。
// 视觉健康（0043）：单次播放约 2 秒，无闪烁（只有缓入缓出的扩散与淡出）；
// 系统要求减少动效时直接显示终态；颜色之外有文字标注，不用红色。
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:shared/animation/animation.dart';
import 'package:shared/animation/animation_impl.dart';

import '../hub_texts.dart';

/// 徽章名与无障碍标注读自 hub-ui.json（PH-IN-24）；入口加载前为空串。
String firstClearBadgeName() => HubTexts.cached?['firstClearBadgeName'] ?? '';

/// 特效进度 t∈[0,1] 时，光点扩散半径比例（缓出）。
double burstRadiusFactor(double t) {
  final c = t.clamp(0.0, 1.0);
  return 1 - math.pow(1 - c, 3).toDouble();
}

/// 光点不透明度：0–0.2 缓入，之后缓出到 0；不出现快速明灭。
double burstOpacity(double t) {
  final c = t.clamp(0.0, 1.0);
  if (c < 0.2) return c / 0.2;
  return 1 - (c - 0.2) / 0.8;
}

/// 首关成功一次性特效：星点向外扩散一次，中央显示徽章预览。
class FirstClearEffect extends StatefulWidget {
  const FirstClearEffect({super.key, this.size = 220, this.onDone});

  final double size;
  final VoidCallback? onDone;

  @override
  State<FirstClearEffect> createState() => _FirstClearEffectState();
}

class _FirstClearEffectState extends State<FirstClearEffect>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 2000),
      )..addStatusListener((s) {
        if (s == AnimationStatus.completed) widget.onDone?.call();
      });
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.maybeOf(context)?.disableAnimations ?? false) {
      _c.value = 1; // 状态变为 completed，由监听器回调 onDone 一次
    } else {
      _c.forward();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: HubTexts.cached?['firstClearEffectLabel'],
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            AnimatedBuilder(
              animation: _c,
              builder: (context, child) => CustomPaint(
                size: Size.square(widget.size),
                painter: _BurstPainter(_c.value),
              ),
            ),
            BadgePreview(size: widget.size * 0.45),
          ],
        ),
      ),
    );
  }
}

/// 「机械运动观测区」徽章预览（占位：圆形徽章加文字）。
class BadgePreview extends StatelessWidget {
  const BadgePreview({super.key, this.size = 96});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: HubTexts.cached?.fill('badgePreviewLabel', {
        'badge': firstClearBadgeName(),
      }),
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: const Color(0xFFFFF3C4),
          border: Border.all(color: const Color(0xFF4A5568), width: 3),
        ),
        child: Text(
          firstClearBadgeName(),
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: size * 0.14,
            fontWeight: FontWeight.bold,
            color: const Color(0xFF2D3748),
          ),
        ),
      ),
    );
  }
}

class _BurstPainter extends CustomPainter {
  _BurstPainter(this.t);
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final r = size.width / 2 * burstRadiusFactor(t);
    final paint = Paint()
      ..color = const Color(0xFFFFD166).withValues(alpha: burstOpacity(t));
    for (var i = 0; i < 12; i++) {
      final a = i * math.pi / 6;
      canvas.drawCircle(
        center + Offset(math.cos(a), math.sin(a)) * r,
        size.width * 0.025,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_BurstPainter old) => old.t != t;
}

/// 首关成功特效的资源键（PH-105-c）：经 S-12-d 封装登记，学科不直接引入引擎（0023 第 5 条）。
final firstClearAnimationKey = AnimationKey('physics.ch01.first_clear');

/// 默认服务：登记为一次性特效，无引擎素材时回退到本文件的 widget 占位。
AnimationService firstClearServiceFor() {
  final s = DefaultAnimationService();
  s.register(firstClearAnimationKey, AnimationKind.oneShot);
  return s;
}

/// 经封装接口播放首关成功特效；播完回调 [onDone]，不阻塞作答、不影响进度。
class FirstClearEffectPlayer extends StatefulWidget {
  const FirstClearEffectPlayer({super.key, required this.service, this.onDone});

  final AnimationService service;
  final VoidCallback? onDone;

  @override
  State<FirstClearEffectPlayer> createState() => _FirstClearEffectPlayerState();
}

class _FirstClearEffectPlayerState extends State<FirstClearEffectPlayer> {
  AnimationHandle? _handle;

  @override
  void initState() {
    super.initState();
    if (widget.service.isAvailable(firstClearAnimationKey)) {
      _handle = widget.service.create(firstClearAnimationKey)..play();
    }
  }

  @override
  void dispose() {
    _handle?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FirstClearEffect(onDone: widget.onDone);
}
