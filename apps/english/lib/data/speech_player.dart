import 'dart:convert';

import 'package:audioplayers/audioplayers.dart';
import 'package:shared/audio/audio_failure.dart';

import 'english_assets.dart';
import 'english_edition.dart';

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
    final raw = await englishBundle.loadString(englishAudioIndexPath());
    _index = (jsonDecode(raw) as Map<String, dynamic>).cast<String, String>();
    return _index!;
  }

  /// 索引里有这段文本的语音吗（没有时页面不显示可点的喇叭，等音频进索引后自动出现）。
  Future<bool> hasAudio(String text) async {
    final index = await _load();
    return index.containsKey(text) ||
        _ci(index).containsKey(text.toLowerCase());
  }

  // 句首大写的词（Nice、This）和小写词是同一个读音：索引里没有大写键时按小写找。
  Map<String, String>? _lower;
  Map<String, String> _ci(Map<String, String> index) {
    return _lower ??= {
      for (final e in index.entries) e.key.toLowerCase(): e.value,
    };
  }

  /// 文本没有对应语音、或播放失败时：写 [audio-fail] 日志并提示（AudioFailureReporter），不再静默。
  Future<void> speak(String text) => _play(text);

  /// 慢速档（索引键 `slow|文本`）；没有慢速音时同样报告失败。
  Future<void> speakSlow(String text) => _play('slow|$text');

  Future<void> _play(String text) async {
    if (!enabled) return;
    final index = await _load();
    // 先按原文找；句型模板（「Hello! / Hi!」「I'm ___.」）按 [speakableText] 的读法再找一次。
    final file =
        index[text] ??
        index[_speakableKey(text)] ??
        _ci(index)[text.toLowerCase()];
    if (file == null) {
      // 没有这条音频：不再静默，写日志并提示（测试能抓到）
      AudioFailureReporter.report('语音索引里没有「$text」');
      return;
    }

    try {
      _player ??= AudioPlayer();
      await _player!.stop();
      // Web 上文件 404 时 play 不抛错：先挂住状态，几秒内没进入播放/完成就算失败。
      final started = _player!.onPlayerStateChanged
          .firstWhere(
            (s) => s == PlayerState.playing || s == PlayerState.completed,
          )
          .timeout(const Duration(seconds: 4));
      // play 自己抛错时这个 future 不会被 await，超时异常要吞掉免得变成未处理错误。
      started.ignore();
      await playEnglishAsset(_player!, englishAudioAssetPath(file));
      await started;
    } catch (e) {
      AudioFailureReporter.report('播放失败「$text」（$file）', e);
    }
  }

  Future<void> dispose() async => _player?.dispose();
}

/// 句型模板的读法：「A / B」两句连读；含空格线「___」的只读线前面的部分。
/// 例：`Hello! / Hi!` → `Hello! Hi!`；`I'm ___.` → `I'm`；`No, it's my ___.` → `No, it's my`。
/// 没有模板记号的原文原样返回。语音索引里登记的键就是这个读法（scripts/english/fill_audio.py 同规则）。
String speakableText(String text) {
  var t = text;
  final blank = t.indexOf('___');
  if (blank >= 0) {
    t = t.substring(0, blank).trim();
    t = t.replaceFirst(RegExp(r'[,，\s]+$'), '');
    return t;
  }
  if (t.contains(' / ')) t = t.split(' / ').map((e) => e.trim()).join(' ');
  return t;
}

/// 慢速档的键带前缀 `slow|`：先对正文取读法，再接回前缀。
String _speakableKey(String key) => key.startsWith('slow|')
    ? 'slow|${speakableText(key.substring(5))}'
    : speakableText(key);

/// 是否为英文文本（包含字母且不含中文）。
bool isEnglish(String text) =>
    RegExp(r'[A-Za-z]').hasMatch(text) && !RegExp(r'[一-鿿]').hasMatch(text);
