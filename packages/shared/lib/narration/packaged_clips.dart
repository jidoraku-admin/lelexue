// 「学」页预先配音：按原文指纹找打包的 mp3，找不到就让设备朗读接手（数学、物理、化学共用）。
//
// 指纹：fp = sha1(页面交给朗读的原文，UTF-8) 的前 16 位十六进制（与 scripts/narration/export_narration.py 一致）；
// 文字改了指纹就变，对不上就退回设备朗读，不会读旧稿。
// 资源：<assetRoot>/<科目>/manifest.json 为 {指纹: 文件名}；mp3 与它同目录。
// 可选 <assetRoot>/<科目>/spoken.json 为 {指纹: 念法}：没有配音时设备朗读念「念法」而不是原文
// （公式、单位、符号读成汉字，见 scripts/narration/reading_rules.py）。
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart' show AssetBundle;

import 'narration_speaker.dart';

/// 原文指纹，必须与 export_narration.py 的 fingerprint() 一致。
String narrationFingerprint(String text) =>
    sha1.convert(utf8.encode(text)).toString().substring(0, 16);

/// 播放一个打包音频。各科用自己的播放器（物理用 audioplayers）；播不了就抛错，设备朗读随即接手。
abstract class NarrationClipBackend {
  /// [assetKey] 形如 assets/narration/physics/<指纹>.mp3。
  Future<void> play(String assetKey);
  Future<void> stop();
}

class PackagedNarrationClips implements NarrationClips, NarrationSpokenText {
  PackagedNarrationClips({
    required this.bundle,
    required this.subject,
    required this.backend,
    this.assetRoot = 'assets/narration',
  });

  final AssetBundle bundle;
  final String subject;
  final NarrationClipBackend backend;
  final String assetRoot;

  Map<String, String>? _files;
  Map<String, String>? _spoken;

  String get _base => '$assetRoot/$subject';

  Future<Map<String, String>> _loadMap(String name) async {
    try {
      final raw = await bundle.loadString('$_base/$name');
      final j = jsonDecode(raw);
      if (j is! Map) return const {};
      return {
        for (final e in j.entries)
          if (e.key is String && e.value is String)
            e.key as String: e.value as String,
      };
    } catch (_) {
      // 没打包（或读不到）等于没有配音：设备朗读接手，不报错。
      return const {};
    }
  }

  /// 预先读入清单（页面打开时调一次，点喇叭才不用等）；重复调用只读一次。
  Future<void> preload() async {
    _files ??= await _loadMap('manifest.json');
    _spoken ??= await _loadMap('spoken.json');
  }

  /// 已读入的清单里有没有任何配音（要先 [preload]）。
  bool get hasClips => _files?.isNotEmpty ?? false;

  @override
  Future<bool> play(String text) async {
    await preload();
    final file = _files![narrationFingerprint(text)];
    if (file == null) return false;
    await backend.play('$_base/$file');
    return true;
  }

  @override
  Future<void> stop() => backend.stop();

  /// 设备朗读用的念法：有登记念法就用，否则原文。要先 [preload]（[play] 会做）。
  @override
  String spoken(String text) => _spoken?[narrationFingerprint(text)] ?? text;
}
