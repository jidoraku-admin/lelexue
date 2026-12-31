// 「学」页预先配音的播放器（audioplayers）：播不了就抛错，共通 NarrationSpeaker 随即退回设备朗读。
// 与物理同一套做法（共通 PackagedNarrationClips + 本科自己的播放器）；数学包的资源在 hub 里带包路径前缀。
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'package:shared/audio/audio_failure.dart';
import 'package:shared/narration/packaged_clips.dart';

const String mathPackage = 'lelexue_math';

/// 先按原路径读，失败再按包路径读（独立运行与测试用 `assets/…`，hub 引用用 `packages/lelexue_math/assets/…`）。
/// 不继承 CachingAssetBundle：缓存交给 rootBundle，避免测试中缓存挂起。
class MathAssetBundle extends AssetBundle {
  MathAssetBundle([AssetBundle? parent]) : _parent = parent ?? rootBundle;
  final AssetBundle _parent;
  static bool _packagedFirst = false;

  /// 测试用：恢复默认顺序。
  static void resetOrder() => _packagedFirst = false;

  @override
  Future<ByteData> load(String key) async {
    if (key.startsWith('packages/')) return _parent.load(key);
    final packaged = 'packages/$mathPackage/$key';
    if (_packagedFirst) {
      try {
        return await _parent.load(packaged);
      } catch (_) {
        return _parent.load(key);
      }
    }
    try {
      return await _parent.load(key);
    } catch (_) {
      final r = await _parent.load(packaged);
      _packagedFirst = true;
      return r;
    }
  }

  @override
  Future<T> loadStructuredData<T>(
    String key,
    Future<T> Function(String value) parser,
  ) async => parser(await loadString(key));
}

class AudioplayersNarrationBackend implements NarrationClipBackend {
  AudioPlayer? _player;

  @override
  Future<void> play(String assetKey) async {
    final p = _player ??= AudioPlayer();
    await p.stop();
    // assetKey 形如 assets/narration/math/<指纹>.mp3；hub 引用时资源在 packages/lelexue_math/ 下。
    final bundle = MathAssetBundle();
    var prefix = 'assets/';
    try {
      final keys = (await AssetManifest.loadFromAssetBundle(bundle))
          .listAssets();
      if (!keys.contains(assetKey)) prefix = 'packages/$mathPackage/assets/';
    } catch (_) {}
    p.audioCache = AudioCache(prefix: prefix);
    var started = false;
    final sub = p.onPlayerStateChanged.listen((s) {
      if (s == PlayerState.playing) started = true;
    });
    try {
      await p.play(AssetSource(assetKey.replaceFirst('assets/', '')));
    } catch (e) {
      await sub.cancel();
      AudioFailureReporter.report('学页配音 $assetKey', e);
      return;
    }
    Future<void>.delayed(const Duration(seconds: 4), () {
      sub.cancel();
      if (!started) {
        AudioFailureReporter.report('学页配音 $assetKey', '没有按时开始播放（超过 4000 毫秒）');
      }
    });
  }

  @override
  Future<void> stop() async {
    try {
      await _player?.stop();
    } catch (_) {}
  }
}
