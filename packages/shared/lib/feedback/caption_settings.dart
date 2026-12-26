import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 听力字幕开关（S-76-a）。只存本机，不上传。
/// enabled=true（默认）：听满 [requiredPlays] 遍后可点「看字」；
/// enabled=false：全程不显示文字（纯听力练习）。
class CaptionSettings extends ChangeNotifier {
  CaptionSettings({bool enabled = true, int requiredPlays = defaultRequiredPlays})
      : _enabled = enabled,
        requiredPlays = requiredPlays < 1 ? 1 : requiredPlays;

  static const defaultRequiredPlays = 2;
  static const _kEnabled = 'lx_caption_enabled';

  bool _enabled;

  /// 听满几遍后才可看字。
  final int requiredPlays;

  bool get enabled => _enabled;

  /// 已播放 [played] 遍时是否允许看字。
  bool canReveal(int played) => _enabled && played >= requiredPlays;

  static Future<CaptionSettings> load() async {
    try {
      final p = await SharedPreferences.getInstance();
      return CaptionSettings(enabled: p.getBool(_kEnabled) ?? true);
    } catch (_) {
      return CaptionSettings();
    }
  }

  Future<void> setEnabled(bool v) async {
    _enabled = v;
    notifyListeners();
    try {
      final p = await SharedPreferences.getInstance();
      await p.setBool(_kEnabled, v);
    } catch (_) {}
  }
}
