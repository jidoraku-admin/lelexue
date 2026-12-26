import 'package:shared/feedback/caption_settings.dart';

/// 语文端共用的听力字幕开关（S-76-a、CH-171）。一个应用一份，启动后异步读本机设置。
final CaptionSettings chineseCaptions = CaptionSettings();

Future<void> loadChineseCaptions() async {
  final saved = await CaptionSettings.load();
  if (saved.enabled != chineseCaptions.enabled) {
    await chineseCaptions.setEnabled(saved.enabled);
  }
}
