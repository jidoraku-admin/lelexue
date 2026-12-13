// PH-101-b：音效播放后端（audioplayers，与英语端同款，Refs #5 #1735）。
// 播放失败（无插件、系统静音、文件缺失）一律静默，不影响答题流程。
import 'package:audioplayers/audioplayers.dart';

import 'sfx_cues.dart';

class AudioSfxPlayer implements SfxPlayer {
  AudioSfxPlayer();

  /// 测试环境没有音频插件时可关闭。
  static bool enabled = true;

  AudioPlayer? _player;

  @override
  void play(SfxCue cue) {
    if (!enabled) return;
    _playAsync(cue);
  }

  Future<void> _playAsync(SfxCue cue) async {
    try {
      // kSfxAssets 路径带 assets/ 前缀，AssetSource 需要去掉。
      final path = kSfxAssets[cue]!.replaceFirst('assets/', '');
      _player ??= AudioPlayer();
      await _player!.stop();
      try {
        await _player!.play(AssetSource(path));
      } catch (_) {
        // hub 引用时资源在包路径下（packages/lelexue_physics/assets/...）。
        _player!.audioCache =
            AudioCache(prefix: 'packages/lelexue_physics/assets/');
        await _player!.play(AssetSource(path));
      }
    } catch (_) {
      // 音频失败不影响答题。
    }
  }

  void dispose() => _player?.dispose();
}
