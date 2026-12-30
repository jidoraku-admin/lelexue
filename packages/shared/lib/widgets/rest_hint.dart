import 'package:material_ui/material_ui.dart';

import 'ui_kit.dart';

/// 休息提示条（ui-layout-visual.md §8 第 7 条，0043）：学满约 20 分钟后由调用方显示的页内提示，
/// 不用弹窗、不遮挡内容；孩子点「知道了」可收起，由调用方决定何时再显示。
class RestHintBar extends StatefulWidget {
  const RestHintBar({
    super.key,
    this.message = '学了一会儿啦，看看远处、动一动再继续吧',
    this.onDismiss,
  });

  final String message;
  final VoidCallback? onDismiss;

  @override
  State<RestHintBar> createState() => _RestHintBarState();
}

class _RestHintBarState extends State<RestHintBar> {
  bool _dismissed = false;

  @override
  Widget build(BuildContext context) {
    if (_dismissed) return const SizedBox.shrink();
    final color = Colors.blueGrey.shade700;
    return Semantics(
      liveRegion: true,
      child: Container(
        constraints: const BoxConstraints(minHeight: UiTokens.minTouch),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(UiTokens.cardRadius),
        ),
        child: Row(
          children: [
            Icon(Icons.self_improvement, color: color),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                widget.message,
                style: TextStyle(fontSize: UiTokens.bodyFont, color: color),
              ),
            ),
            const SizedBox(width: 8),
            TextButton(
              style: TextButton.styleFrom(
                minimumSize: const Size(UiTokens.minTouch, UiTokens.minTouch),
              ),
              onPressed: () {
                setState(() => _dismissed = true);
                widget.onDismiss?.call();
              },
              child: const Text(
                '知道了',
                style: TextStyle(fontSize: UiTokens.bodyFont),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
