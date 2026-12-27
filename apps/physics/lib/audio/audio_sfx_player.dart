// PH-101-b：音效播放后端（audioplayers，与英语端同款，Refs #5 #1735）。
// 播放失败（无插件、系统静音、文件缺失）一律静默，不影响答题流程。
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';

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
      _player!.audioCache = AudioCache(prefix: await resolveSfxPrefix());
      await _player!.play(AssetSource(path));
    } catch (_) {
      // 音频失败不影响答题。
    }
  }

  static String? _prefix;

  /// 先查资源清单再选前缀，避免先请求 assets/assets/audio/... 得 404（PH-IN-156）。
  /// 独立运行：键为 assets/audio/x.wav；hub 引用：键带 packages/lelexue_physics/ 前缀。
  static Future<String> resolveSfxPrefix([AssetBundle? bundle]) async {
    if (_prefix != null && bundle == null) return _prefix!;
    final keys = (await AssetManifest.loadFromAssetBundle(bundle ?? rootBundle))
        .listAssets();
    final key = kSfxAssets[SfxCue.firstCorrect]!;
    final r = keys.contains(key)
        ? 'assets/'
        : 'packages/lelexue_physics/assets/';
    if (bundle == null) _prefix = r;
    return r;
  }

  void dispose() => _player?.dispose();
}
