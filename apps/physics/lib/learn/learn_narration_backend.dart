// 「学」页预先配音的播放器（audioplayers）：播不了就抛错，共通 NarrationSpeaker 随即退回设备朗读。
// 化学等其他科复用 shared 的 PackagedNarrationClips，自己写一个同样的 NarrationClipBackend 即可。
import 'package:audioplayers/audioplayers.dart';
import 'package:shared/narration/packaged_clips.dart';

import '../audio/audio_guard.dart';
import '../audio/audio_sfx_player.dart';

class AudioplayersNarrationBackend implements NarrationClipBackend {
  AudioPlayer? _player;

  @override
  Future<void> play(String assetKey) async {
    final p = _player ??= AudioPlayer();
    await p.stop();
    // 独立运行键为 assets/…；hub 引用时带 packages/lelexue_physics/ 前缀（先查资源清单再定前缀）。
    p.audioCache = AudioCache(prefix: await AudioSfxPlayer.resolveSfxPrefix());
    await guardedPlay(
      what: '学页配音 $assetKey',
      start: () => p.play(AssetSource(assetKey.replaceFirst('assets/', ''))),
      states: p.onPlayerStateChanged,
    );
  }

  @override
  Future<void> stop() async {
    try {
      await _player?.stop();
    } catch (_) {}
  }
}
