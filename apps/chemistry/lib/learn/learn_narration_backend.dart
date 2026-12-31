// 「学」页预先配音的播放器（audioplayers）：播不了就抛错，共通 NarrationSpeaker 随即退回设备朗读。
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart'
    show AssetBundle, AssetManifest, rootBundle;
import 'package:shared/audio/audio_failure.dart';
import 'package:shared/narration/packaged_clips.dart';

class AudioplayersNarrationBackend implements NarrationClipBackend {
  AudioPlayer? _player;
  static String? _prefix;

  /// 独立运行键为 assets/…；hub 引用时带 packages/lelexue_chemistry/ 前缀（先查资源清单再定前缀）。
  static Future<String> resolvePrefix(
    String sampleKey, [
    AssetBundle? b,
  ]) async {
    if (_prefix != null && b == null) return _prefix!;
    final keys = (await AssetManifest.loadFromAssetBundle(b ?? rootBundle))
        .listAssets();
    final r = keys.contains(sampleKey)
        ? 'assets/'
        : 'packages/lelexue_chemistry/assets/';
    if (b == null) _prefix = r;
    return r;
  }

  @override
  Future<void> play(String assetKey) async {
    final p = _player ??= AudioPlayer();
    await p.stop();
    p.audioCache = AudioCache(
      prefix: await resolvePrefix('assets/narration/chemistry/manifest.json'),
    );
    await p.play(AssetSource(assetKey.replaceFirst('assets/', '')));
  }

  @override
  Future<void> stop() async {
    try {
      await _player?.stop();
    } catch (e) {
      AudioFailureReporter.report('学页配音停止', e);
    }
  }
}
