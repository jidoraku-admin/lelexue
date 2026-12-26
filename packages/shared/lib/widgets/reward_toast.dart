import 'dart:async';

import 'package:material_ui/material_ui.dart';

/// 奖励提示条。显示一段奖励文字，到时自动淡出并回调 onDismissed，由父组件移除。
/// 只接收数据，不调用接口。文案不得出现考试成绩或保证提分的表述。
class RewardToast extends StatefulWidget {
  const RewardToast({
    super.key,
    required this.message,
    this.duration = const Duration(seconds: 3),
    this.onDismissed,
  });

  final String message;

  /// 显示时长，之后自动消失。
  final Duration duration;

  final VoidCallback? onDismissed;

  @override
  State<RewardToast> createState() => _RewardToastState();
}

class _RewardToastState extends State<RewardToast> {
  Timer? _timer;
  bool _visible = true;

  @override
  void initState() {
    super.initState();
    _timer = Timer(widget.duration, _dismiss);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _dismiss() {
    if (!mounted || !_visible) return;
    setState(() => _visible = false);
    widget.onDismissed?.call();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AnimatedOpacity(
      opacity: _visible ? 1 : 0,
      duration: const Duration(milliseconds: 200),
      child: IgnorePointer(
        ignoring: !_visible,
        // S-76-d：弹出即朗读（liveRegion），消失后不再留在语义树里。
        child: Semantics(
          liveRegion: _visible,
          container: true,
          label: widget.message,
          excludeSemantics: true,
          child: Material(
            elevation: 4,
            borderRadius: BorderRadius.circular(12),
            color: scheme.inverseSurface,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Text(
                widget.message,
                style: TextStyle(color: scheme.onInverseSurface),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
