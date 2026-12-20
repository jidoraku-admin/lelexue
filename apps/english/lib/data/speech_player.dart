import 'dart:convert';

import 'package:audioplayers/audioplayers.dart';

import 'english_assets.dart';

/// 播放英语语音。语音由 Piper TTS 预先生成，索引见 assets/audio/audio_index.json。
class SpeechPlayer {
  SpeechPlayer();

  /// 测试环境没有音频插件，测试里关闭发音；正常运行时保持开启。
  static bool enabled = true;

  // 第一次发音时才创建播放器，不发音的页面不占用音频资源。
  AudioPlayer? _player;
  Map<String, String>? _index;

  Future<Map<String, String>> _load() async {
    if (_index != null) return _index!;
    final raw = await englishBundle.loadString('assets/audio/audio_index.json');
    _index = (jsonDecode(raw) as Map<String, dynamic>).cast<String, String>();
    return _index!;
  }

  /// 该文本是否有预生成语音（不受 [enabled] 影响，听写据此决定哪些词入组）。
  Future<bool> hasAudio(String text) async => (await _load()).containsKey(text);

  /// 文本没有对应语音时静默跳过。
  Future<void> speak(String text) => _play(text);

  /// 慢速档（索引键 `slow|文本`）；没有慢速音时静默跳过。
  Future<void> speakSlow(String text) => _play('slow|$text');

  Future<void> _play(String text) async {
    if (!enabled) return;
    final index = await _load();
    final file = index[text];
    if (file == null) return;
    try {
      _player ??= AudioPlayer();
      await _player!.stop();
      await playEnglishAsset(_player!, 'audio/$file');
    } catch (_) {
      // 音频失败不影响答题流程。
    }
  }

  Future<void> dispose() async => _player?.dispose();
}

/// 是否为英文文本（包含字母且不含中文）。
bool isEnglish(String text) =>
    RegExp(r'[A-Za-z]').hasMatch(text) && !RegExp(r'[一-鿿]').hasMatch(text);
