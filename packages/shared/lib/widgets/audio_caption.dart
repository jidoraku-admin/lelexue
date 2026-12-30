import 'package:material_ui/material_ui.dart';

import '../feedback/caption_settings.dart';

/// 听力字幕组件（S-76-a，契约见 docs/architecture/shared/audio-captions.md）。
/// 先听：播放遍数不足时只显示「再听 N 遍后可看字」，不含任何原文；
/// 听满后出现「看字」按钮，点开显示 [text]，再点收起。
/// 换题时调用方换 [resetKey]（如题号），已展开的字幕自动收起。
class AudioCaption extends StatefulWidget {
  const AudioCaption({
    super.key,
    required this.text,
    required this.playedCount,
    required this.settings,
    this.resetKey,
  });

  /// 听力原文。
  final String text;

  /// 当前题已播放遍数，由玩法自己计数。
  final int playedCount;
  final CaptionSettings settings;
  final Object? resetKey;

  @override
  State<AudioCaption> createState() => _AudioCaptionState();
}

class _AudioCaptionState extends State<AudioCaption> {
  bool _shown = false;

  @override
  void didUpdateWidget(AudioCaption old) {
    super.didUpdateWidget(old);
    if (old.resetKey != widget.resetKey) _shown = false;
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.settings;
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) {
        if (!s.enabled) return const SizedBox.shrink();
        if (!s.canReveal(widget.playedCount)) {
          final left = s.requiredPlays - widget.playedCount;
          return Text(
            '再听 $left 遍后可看字',
            key: const Key('caption-locked'),
            style: Theme.of(context).textTheme.bodySmall,
          );
        }
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextButton(
              key: const Key('caption-toggle'),
              onPressed: () => setState(() => _shown = !_shown),
              child: Text(_shown ? '收起文字' : '看字'),
            ),
            if (_shown)
              Text(
                widget.text,
                key: const Key('caption-text'),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium,
              ),
          ],
        );
      },
    );
  }
}

/// 字幕开关行：放各科设置页或 hub 设置页，改动即时生效并存本机。
class CaptionSwitchTile extends StatelessWidget {
  const CaptionSwitchTile({super.key, required this.settings});

  final CaptionSettings settings;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) => SwitchListTile(
        key: const Key('caption-switch'),
        title: const Text('听力字幕'),
        subtitle: Text(
          settings.enabled
              ? '听满 ${settings.requiredPlays} 遍后可以看字'
              : '已关闭，听力全程不显示文字',
        ),
        value: settings.enabled,
        onChanged: settings.setEnabled,
      ),
    );
  }
}
