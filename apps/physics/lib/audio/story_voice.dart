// 故事配音播放（PH-IN-183）：每个分镜进入时播放 assets/voice/<章>/<分镜号>.mp3。
// 播放失败（无插件、系统静音、文件缺失）一律静默，不影响看故事；字幕始终在（0043）。
import 'package:audioplayers/audioplayers.dart';

import 'audio_sfx_player.dart';

/// 故事配音出口；测试里换成假实现。
abstract class StoryVoice {
  void play(String asset);
  void stop();
  void dispose();
}

/// 分镜号 → 配音资源路径，如 ('ch2', 'E1-S0') → assets/voice/ch2/e1-s0.mp3。
String storyVoiceAsset(String dir, String shotState) =>
    'assets/voice/$dir/${shotState.toLowerCase()}.mp3';

class AudioStoryVoice implements StoryVoice {
  AudioPlayer? _player;

  @override
  void play(String asset) {
    if (!AudioSfxPlayer.enabled) return;
    _playAsync(asset);
  }

  Future<void> _playAsync(String asset) async {
    try {
      _player ??= AudioPlayer();
      await _player!.stop();
      _player!.audioCache = AudioCache(
        prefix: await AudioSfxPlayer.resolveSfxPrefix(),
      );
      await _player!.play(AssetSource(asset.replaceFirst('assets/', '')));
    } catch (_) {
      // 配音失败不影响看故事。
    }
  }

  @override
  void stop() {
    try {
      _player?.stop();
    } catch (_) {}
  }

  @override
  void dispose() {
    try {
      _player?.dispose();
    } catch (_) {}
  }
}
