import 'package:shared/feedback/caption_settings.dart';

/// 英语端共用的听力字幕开关（S-76-a、EN-T-467）。一个应用一份，启动后异步读本机设置。
final CaptionSettings englishCaptions = CaptionSettings();

Future<void> loadEnglishCaptions() async {
  final saved = await CaptionSettings.load();
  if (saved.enabled != englishCaptions.enabled) {
    await englishCaptions.setEnabled(saved.enabled);
  }
}
