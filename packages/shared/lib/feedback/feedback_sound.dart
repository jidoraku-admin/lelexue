import 'dart:typed_data';

import 'feedback_settings.dart';
import 'feedback_tones.dart';

/// 音频后端（各科或 hub 注入；播放失败必须静默）。
abstract class FeedbackSoundBackend {
  Future<void> playWav(Uint8List wav);
}

/// 对错音效播放：尊重静音与音量，后端缺失或失败一律静默。
class FeedbackSound {
  FeedbackSound({required this.settings, this.backend});

  final FeedbackSettings settings;
  final FeedbackSoundBackend? backend;

  /// 进程级默认实例：hub 启动时安装，各科的 AnswerFeedback 不传 sound 时自动使用，
  /// 各科不必自己接音频后端。未安装时为 null（组件显示「声音已关闭」）。
  static FeedbackSound? instance;

  /// 返回是否真的发出了声音（静音时为 false，界面据此显示可见替代）。
  Future<bool> play(FeedbackTone tone) async {
    final b = backend;
    if (b == null || !settings.audible) return false;
    try {
      await b.playWav(synthesizeTone(tone, volume: settings.volume));
      return true;
    } catch (_) {
      return false;
    }
  }
}
