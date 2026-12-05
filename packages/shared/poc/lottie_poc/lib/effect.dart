import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:lottie/lottie.dart';

/// 一次性特效 PoC：用 Lottie 播放一次后回调完成。
/// 动画 JSON 由调用方以字节提供（PoC 使用内联最小动画，不含正式素材）。
class OneShotEffect extends StatefulWidget {
  const OneShotEffect({super.key, required this.bytes, this.onCompleted});

  final List<int> bytes;
  final VoidCallback? onCompleted;

  @override
  State<OneShotEffect> createState() => _OneShotEffectState();
}

class _OneShotEffectState extends State<OneShotEffect>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Lottie.memory(
      Uint8List.fromList(widget.bytes),
      controller: _controller,
      onLoaded: (composition) {
        _controller.duration = composition.duration;
        _controller.forward().whenComplete(() => widget.onCompleted?.call());
      },
    );
  }
}
