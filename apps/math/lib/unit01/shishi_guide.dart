// MA-05-d：视视向导区。状态机经 S-12 封装（AnimationService，stateMachine 类型）调用，
// 状态与 MA-05-c 分镜一致：idle / hint / cheer / wrong（Rive 输入 state：0..3）。
// 本期占位用静态图 + Transform + 灯色渐变（0052）；视觉健康（0043）：无闪烁、无抖动，
// 字幕白字深蓝灰底，系统「减少动态效果」时只切灯色与字幕，不做位移与倾斜。
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:shared/animation/animation.dart';

final AnimationKey shishiGuideKey = AnimationKey('math.guide.shishi');

enum ShishiState { idle, hint, cheer, wrong }

/// 各状态回落 idle 的时长（MA-05-c 状态表）。
Duration shishiHoldOf(ShishiState s) => switch (s) {
  ShishiState.idle => Duration.zero,
  ShishiState.hint => const Duration(seconds: 3),
  ShishiState.cheer => const Duration(seconds: 2),
  ShishiState.wrong => const Duration(milliseconds: 2500),
};

const Color _lampOn = Color(0xFFFFD23C);
const Color _lampDim = Color(0xFF3C7882);
const Color _lampIdle = Color(0xFF46BEBE);
const Color _navy = Color(0xFF233246);

Color shishiLampColor(ShishiState s) => switch (s) {
  ShishiState.idle => _lampIdle,
  ShishiState.hint || ShishiState.cheer => _lampOn,
  ShishiState.wrong => _lampDim,
};

class ShishiGuide extends StatefulWidget {
  const ShishiGuide({
    super.key,
    required this.service,
    required this.state,
    this.caption,
  });

  final AnimationService service;

  /// 当前状态；变化时驱动状态机，约定时长后自动回落 idle。
  final ShishiState state;

  /// 字幕（提示 / 鼓励 / 温和语）；为空则不显示。
  final String? caption;

  @override
  State<ShishiGuide> createState() => _ShishiGuideState();
}

class _ShishiGuideState extends State<ShishiGuide>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  late final AnimationHandle _handle;
  late ShishiState _shown;

  @override
  void initState() {
    super.initState();
    _shown = widget.state;
    // 用 AnimationController 计时（不用 Timer）；到时回落 idle。
    _c = AnimationController(vsync: this)
      ..addStatusListener((st) {
        if (st == AnimationStatus.completed && mounted) {
          setState(() {
            _shown = ShishiState.idle;
            _handle.setState(ShishiState.idle.name);
          });
        }
      });
    _handle = widget.service.create(shishiGuideKey)..play();
    _apply(widget.state);
  }

  void _apply(ShishiState s) {
    _shown = s;
    _handle.setState(s.name);
    final hold = shishiHoldOf(s);
    _c.stop();
    if (hold == Duration.zero) return;
    _c.duration = hold;
    _c.forward(from: 0);
  }

  @override
  void didUpdateWidget(ShishiGuide old) {
    super.didUpdateWidget(old);
    if (old.state != widget.state) _apply(widget.state);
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
    final s = _shown;
    return Column(
      key: const Key('shishi-guide'),
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedBuilder(
          animation: _c,
          builder: (context, child) {
            var dy = 0.0, angle = 0.0;
            if (!reduce) {
              dy = s == ShishiState.wrong ? 3.0 : 0.0;
              if (s == ShishiState.hint) angle = 6 * math.pi / 180;
            }
            return Transform.translate(
              offset: Offset(0, dy),
              child: Transform.rotate(angle: angle, child: child),
            );
          },
          child: Stack(
            alignment: Alignment.topCenter,
            children: [
              Image.asset(
                'assets/images/shishi/shishi.png',
                width: 96,
                height: 96,
                errorBuilder: (_, _, _) =>
                    const SizedBox(width: 96, height: 96),
              ),
              AnimatedContainer(
                key: Key('shishi-lamp-${s.name}'),
                duration: const Duration(milliseconds: 300),
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  color: shishiLampColor(s),
                  shape: BoxShape.circle,
                ),
              ),
            ],
          ),
        ),
        if (widget.caption != null)
          Container(
            key: const Key('shishi-caption'),
            margin: const EdgeInsets.only(top: 8),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            color: _navy,
            child: Text(
              widget.caption!,
              style: const TextStyle(color: Color(0xFFFFFFFF), fontSize: 24),
            ),
          ),
      ],
    );
  }
}
