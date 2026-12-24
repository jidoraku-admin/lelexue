import 'package:material_ui/material_ui.dart';

import '../feedback/feedback_settings.dart';

/// 对错音效设置面板（S-73-b）：静音开关＋音量滑块，改动即时生效并存本机。
/// 静音时滑块置灰；放在各科设置页或 hub 设置页即可。
class FeedbackSettingsPanel extends StatelessWidget {
  const FeedbackSettingsPanel({super.key, required this.settings});

  final FeedbackSettings settings;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SwitchListTile(
            key: const Key('feedback-mute'),
            title: const Text('答题音效'),
            subtitle: Text(settings.muted ? '已静音，答题只显示图标和文字' : '答对答错时播放短音'),
            value: !settings.muted,
            onChanged: (on) => settings.setMuted(!on),
          ),
          ListTile(
            title: const Text('音量'),
            subtitle: Slider(
              key: const Key('feedback-volume'),
              value: settings.volume,
              onChanged: settings.muted ? null : settings.setVolume,
            ),
          ),
        ],
      ),
    );
  }
}
