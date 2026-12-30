// 预先配音：按「朗读文字的指纹」在打包音频里找，有就播。
//
// 清单 `assets/narration/<科目>/manifest.json`：{"<指纹>": "<文件名>"}，音频与清单同目录。
// 文字改了指纹就变，对不上就返回 false，由 NarrationSpeaker 退回浏览器语音，不会读旧稿。
// 没有清单（还没出配音）同样返回 false。
import 'dart:convert';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart' show AssetManifest, rootBundle;

import 'narration_fingerprint.dart';
import 'narration_speaker.dart';

/// 播放一个打包音频。[assetKey] 是完整资源路径（含 `packages/…/` 前缀时由调用方给全）。
/// 返回 true 表示已经开始播放；放不出来（文件缺失、网页 404 不抛错）返回 false。
abstract class NarrationClipPlayer {
  Future<bool> play(String assetKey);
  Future<void> stop();
}

AssetManifest? _bundleManifest;

/// 包里登记了这个资源吗（查资源清单，不发请求——没有配音的科目不会在网络里多出 404）。
Future<bool> bundleHasAsset(String key) async {
  _bundleManifest ??= await AssetManifest.loadFromAssetBundle(rootBundle);
  return _bundleManifest!.listAssets().contains(key);
}

class AssetNarrationClips implements NarrationClips {
  AssetNarrationClips({
    required this.subject,
    required this.loadString,
    required NarrationClipPlayer player,
    this.prefixes = const [''],
    this.exists,
  }) : _player = player;

  final String subject;

  /// 读文本资源（一般传 `rootBundle.loadString`）。
  final Future<String> Function(String key) loadString;

  /// 资源路径前缀，按顺序试：单独运行是 `''`，放进 hub 后是 `packages/<包名>/`。
  final List<String> prefixes;
  final NarrationClipPlayer _player;

  /// 先问这个资源登记了没有，登记了才去读（默认不问，直接读，读不到就换下一个前缀）。
  final Future<bool> Function(String key)? exists;

  Map<String, String>? _manifest;
  String _prefix = '';
  Future<void>? _loading;

  Future<void> _load() async {
    for (final p in prefixes) {
      try {
        final key = '${p}assets/narration/$subject/manifest.json';
        if (exists != null && !await exists!(key)) continue;
        final raw = await loadString(key);
        _manifest = (jsonDecode(raw) as Map<String, dynamic>).cast<String, String>();
        _prefix = p;
        return;
      } catch (_) {
        // 这个前缀下没有清单，试下一个。
      }
    }
    _manifest = const {};
  }

  /// 这段文字有没有打包配音（已加载清单后才准确）。
  bool hasClip(String text) => _manifest?.containsKey(narrationFingerprint(text)) ?? false;

  @override
  Future<bool> play(String text) async {
    await (_loading ??= _load());
    final file = _manifest?[narrationFingerprint(text)];
    if (file == null) return false;
    return _player.play('${_prefix}assets/narration/$subject/$file');
  }

  @override
  Future<void> stop() => _player.stop();
}

/// 用 audioplayers 播放打包音频；网页上文件 404 不抛错，所以 4 秒内没进入播放就算失败。
class AudioplayersClipPlayer implements NarrationClipPlayer {
  AudioPlayer? _p;

  @override
  Future<bool> play(String assetKey) async {
    try {
      final p = _p ??= AudioPlayer();
      p.audioCache = AudioCache(prefix: '');
      await p.stop();
      final started = p.onPlayerStateChanged
          .firstWhere((s) => s == PlayerState.playing || s == PlayerState.completed)
          .timeout(const Duration(seconds: 4));
      started.ignore();
      await p.play(AssetSource(assetKey));
      await started;
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> stop() async => _p?.stop();
}
