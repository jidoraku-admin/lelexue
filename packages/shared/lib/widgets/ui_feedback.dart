import 'package:material_ui/material_ui.dart';

import 'ui_kit.dart';

/// 反馈条（S-52-b，ui-layout-visual.md §5）：答对＝绿色对勾＋一个词；
/// 答错不出红叉与失败画面，由调用方直接翻到讲解卡。静态显示，无动画、无全屏闪色。
class FeedbackBar extends StatelessWidget {
  const FeedbackBar.correct({super.key, this.word = '答对了'}) : correct = true;

  /// 答错时只显示中性的「看讲解」提示（无红色、无叉）。
  const FeedbackBar.explain({super.key, this.word = '看讲解'}) : correct = false;

  final bool correct;
  final String word;

  @override
  Widget build(BuildContext context) {
    final color = correct ? Colors.green.shade800 : Colors.blueGrey.shade700;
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
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              correct ? Icons.check_circle : Icons.lightbulb_outline,
              color: color,
            ),
            const SizedBox(width: 8),
            Text(
              word,
              style: TextStyle(
                fontSize: UiTokens.buttonFont,
                color: color,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 朗读按钮（§5）：喇叭图标 ≥ 48，点击才朗读，不自动播放。
/// [onSpeak] 抛错时静默忽略；[onSpeak] 为 null（无朗读能力）时整个按钮隐藏。
class SpeakButton extends StatelessWidget {
  const SpeakButton({super.key, required this.onSpeak, this.tooltip = '朗读'});

  final Future<void> Function()? onSpeak;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    final speak = onSpeak;
    if (speak == null) return const SizedBox.shrink();
    return IconButton(
      constraints: const BoxConstraints(
        minWidth: UiTokens.minTouch,
        minHeight: UiTokens.minTouch,
      ),
      iconSize: 28,
      tooltip: tooltip,
      icon: const Icon(Icons.volume_up),
      onPressed: () async {
        try {
          await speak();
        } catch (_) {
          // 失败静默，不报错（§5）。
        }
      },
    );
  }
}

/// 404 与待接入页（§4）：图标＋一句话＋「回首页」，不显示技术字样。
class EmptyStateView extends StatelessWidget {
  const EmptyStateView({
    super.key,
    required this.onHome,
    this.message = '这里还在准备中，先去别处玩玩吧',
  });

  final VoidCallback onHome;
  final String message;

  @override
  Widget build(BuildContext context) => UiContentFrame(
    child: Padding(
      padding: const EdgeInsets.all(UiTokens.pagePadding),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Icon(Icons.explore_outlined, size: 72),
          const SizedBox(height: 16),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: UiTokens.buttonFont),
          ),
          const SizedBox(height: 24),
          PrimaryActionButton(label: '回首页', onPressed: onHome),
        ],
      ),
    ),
  );
}
