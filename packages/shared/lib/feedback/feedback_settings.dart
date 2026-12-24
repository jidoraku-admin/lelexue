import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 音效设置：静音与音量（S-73-b）。只存本机，不上传。
class FeedbackSettings extends ChangeNotifier {
  FeedbackSettings({bool muted = false, double volume = 0.8})
      : _muted = muted,
        _volume = volume.clamp(0.0, 1.0);

  static const _kMuted = 'lx_feedback_muted';
  static const _kVolume = 'lx_feedback_volume';

  bool _muted;
  double _volume;

  bool get muted => _muted;
  double get volume => _volume;

  /// 实际可听：未静音且音量大于 0。
  bool get audible => !_muted && _volume > 0;

  static Future<FeedbackSettings> load() async {
    try {
      final p = await SharedPreferences.getInstance();
      return FeedbackSettings(
          muted: p.getBool(_kMuted) ?? false,
          volume: p.getDouble(_kVolume) ?? 0.8);
    } catch (_) {
      return FeedbackSettings();
    }
  }

  Future<void> setMuted(bool v) async {
    _muted = v;
    notifyListeners();
    await _save();
  }

  Future<void> setVolume(double v) async {
    _volume = v.clamp(0.0, 1.0);
    notifyListeners();
    await _save();
  }

  Future<void> _save() async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setBool(_kMuted, _muted);
      await p.setDouble(_kVolume, _volume);
    } catch (_) {}
  }
}
