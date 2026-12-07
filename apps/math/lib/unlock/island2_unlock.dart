// MA-10-c：第 2 岛解锁过场（分镜见 docs/ma-10-b-island2-unlock-storyboard.md）。
// 经 S-12 封装（AnimationService）按资源键播放；本期占位用 CustomPainter（0050）。
// 视觉健康（0043）：无闪烁、字幕白字深蓝灰底、右上角常驻「跳过」、减少动态效果时改静态画面，点击继续。
import 'package:material_ui/material_ui.dart';
import 'package:shared/animation/animation.dart';
import 'package:shared/animation/animation_impl.dart';

final AnimationKey island2UnlockKey = AnimationKey('math.island2.unlock');

/// 过场总长 8 秒，共 4 镜（0–2、2–4、4–6.5、6.5–8）。
const Duration island2UnlockDuration = Duration(seconds: 8);
const String island2UnlockStaticCaption = '新岛屿开放';

/// 镜号（0 起）：按分镜时间边界。
int island2UnlockShot(double t) {
  final s = t * 8;
  if (s < 2) return 0;
  if (s < 4) return 1;
  if (s < 6.5) return 2;
  return 3;
}

/// 各镜字幕；[needed] 取自解锁表，不写死。
String? island2UnlockCaption(int shot, int needed) => switch (shot) {
  0 => '第 2 岛：混合运算',
  1 => '升到 $needed 级，新岛屿开放',
  2 => '去看看吧',
  _ => null,
};

class Island2UnlockPage extends StatefulWidget {
  const Island2UnlockPage({
    super.key,
    required this.onDone,
    required this.neededLevel,
    this.service,
    this.duration = island2UnlockDuration,
  });

  /// 播完或点「跳过」后调用，仅一次。
  final VoidCallback onDone;

  /// 第 2 岛开放所需等级（取自 IslandUnlockTable）。
  final int neededLevel;
  final AnimationService? service;
  final Duration duration;

  @override
  State<Island2UnlockPage> createState() => _Island2UnlockPageState();
}

class _Island2UnlockPageState extends State<Island2UnlockPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  late final AnimationHandle _handle;
  bool _done = false;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: widget.duration);
    _handle = (widget.service ?? _defaultService()).create(island2UnlockKey);
    _c.addStatusListener((st) {
      if (st == AnimationStatus.completed) _finish();
    });
  }

  AnimationService _defaultService() {
    final s = DefaultAnimationService();
    s.register(island2UnlockKey, AnimationKind.oneShot);
    return s;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    // 减少动态效果：静态画面，不自动播放，点击继续。
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (!reduce) {
      _handle.play();
      _c.forward();
    }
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
            child: GestureDetector(
              key: const Key('island2-unlock-tap'),
              behavior: HitTestBehavior.opaque,
              onTap: reduce ? _finish : null,
              child: AnimatedBuilder(
                animation: _c,
                builder: (context, _) {
                  final shot = reduce ? 2 : island2UnlockShot(_c.value);
                  final text = reduce
                      ? island2UnlockStaticCaption
                      : island2UnlockCaption(shot, widget.neededLevel);
                  return CustomPaint(
                    key: const Key('island2-unlock-canvas'),
                    painter: Island2UnlockPainter(reduce ? 0.7 : _c.value),
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: text == null
                          ? const SizedBox.shrink()
                          : SafeArea(
                              child: Container(
                                key: const Key('island2-unlock-caption'),
                                margin: const EdgeInsets.only(bottom: 24),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 24,
                                  vertical: 8,
                                ),
                                color: const Color(0xFF233246),
                                child: Text(
                                  text,
                                  style: const TextStyle(
                                    color: Color(0xFFFFFFFF),
                                    fontSize: 26,
                                  ),
                                ),
                              ),
                            ),
                    ),
                  );
                },
              ),
            ),
          ),
          Positioned(
            top: 0,
            right: 0,
            child: SafeArea(
              child: TextButton(
                key: const Key('island2-unlock-skip'),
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
}

/// 占位画面：灰岛 + 锁 → 渐变青绿 → 3 颗灯依次亮（间隔 0.5s）→ 淡出。
class Island2UnlockPainter extends CustomPainter {
  Island2UnlockPainter(this.t);

  /// 0..1，对应 0–8 秒。
  final double t;

  static double _seg(double t, double from, double to) =>
      ((t * 8 - from) / (to - from)).clamp(0.0, 1.0);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFF233246),
    );
    final c = size.center(Offset.zero);
    final w = size.width * 0.5;
    final h = size.height * 0.2;
    final island = Rect.fromCenter(center: c, width: w, height: h);
    final fadeIn = _seg(t, 0, 1);
    final color = Color.lerp(
      const Color(0xFF8A94A0),
      const Color(0xFF46BEBE),
      _seg(t, 2, 4),
    )!;
    canvas.drawOval(island, Paint()..color = color.withValues(alpha: fadeIn));

    // 锁形：圆角矩形 + 半圆；镜 2 缩小并淡出。
    final lock = 1 - _seg(t, 2, 4);
    if (lock > 0) {
      final fill = Paint()
        ..color = const Color(0xFF233246).withValues(alpha: lock * fadeIn);
      final body = Rect.fromCenter(
        center: c,
        width: 40 * lock,
        height: 32 * lock,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(body, const Radius.circular(4)),
        fill,
      );
      final arc = Paint()
        ..color = fill.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4;
      canvas.drawArc(
        Rect.fromCenter(
          center: body.topCenter,
          width: 24 * lock,
          height: 28 * lock,
        ),
        3.14159,
        3.14159,
        false,
        arc,
      );
    }

    // 镜 3：3 颗灯依次亮起，间隔 0.5s。
    for (var i = 0; i < 3; i++) {
      final a = _seg(t, 4.0 + 0.5 * i, 4.4 + 0.5 * i);
      canvas.drawCircle(
        Offset(island.left + w * (0.3 + 0.2 * i), island.top + h * 0.35),
        7,
        Paint()..color = const Color(0xFFFFD23C).withValues(alpha: a),
      );
    }

    // 镜 4：淡出。
    final out = _seg(t, 6.5, 8);
    if (out > 0) {
      canvas.drawRect(
        Offset.zero & size,
        Paint()..color = const Color(0xFF233246).withValues(alpha: out),
      );
    }
  }

  @override
  bool shouldRepaint(Island2UnlockPainter old) => old.t != t;
}
