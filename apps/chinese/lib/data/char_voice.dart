import 'package:audioplayers/audioplayers.dart';

import '../audio/guarded_play.dart';
import 'asset_paths.dart';

/// 生字读音：按「带调音节」取真人录音 `voice/syllables/<拼音+声调数字>.mp3`（如 `rong2.mp3`、`lv4.mp3`，
/// 轻声用 0）。同音节的字共用一个文件，多音字按字卡上的拼音取对应读法。
/// 录音来自 Audio-CMN（CC BY-SA 4.0，Chen Wang 朗读），署名与处理说明见 docs/decisions/0098 与
/// `voice/syllables/LICENSE.md`。
class CharVoice {
  /// 读音文件已入库，生字卡喇叭可点。
  static const bool ready = true;

  /// 暂未通过核对的音节：喇叭停用，等真人听过再放开。
  /// 12-31：原 11 个（ao4 bei0 bi4 er3 ju4 liao4 ou3 pin2 pu2 wa1 wang1）已补录音接入，名单暂空；
  /// 它们都**未经真人听过**，其中 er3、bei0 最需要听（见 docs/data/chinese-syllable-voice/syllables.tsv）。
  /// 发现读错的音节加回这里即可置灰，学页喇叭按置灰规则处理。
  static final Set<String> unverifiedSyllables = <String>{};

  /// 兼容旧接口：按字停用（现为空）。
  static const Set<String> pendingVoice = {};

  /// 该字有读音可播（按字；不看读法）。
  static bool hasVoice(String char) => !pendingVoice.contains(char);

  /// 该读法（字卡上的带调拼音）有可播录音。
  static bool hasReading(String pinyin) {
    final s = syllableOf(pinyin);
    return s.isNotEmpty && !unverifiedSyllables.contains(s);
  }

  /// 测试环境没有音频插件时可关闭。
  static bool enabled = true;

  static const _marks = {
    'ā': ('a', 1),
    'á': ('a', 2),
    'ǎ': ('a', 3),
    'à': ('a', 4),
    'ē': ('e', 1),
    'é': ('e', 2),
    'ě': ('e', 3),
    'è': ('e', 4),
    'ī': ('i', 1),
    'í': ('i', 2),
    'ǐ': ('i', 3),
    'ì': ('i', 4),
    'ō': ('o', 1),
    'ó': ('o', 2),
    'ǒ': ('o', 3),
    'ò': ('o', 4),
    'ū': ('u', 1),
    'ú': ('u', 2),
    'ǔ': ('u', 3),
    'ù': ('u', 4),
    'ǖ': ('v', 1),
    'ǘ': ('v', 2),
    'ǚ': ('v', 3),
    'ǜ': ('v', 4),
    'ü': ('v', 0),
  };

  /// 字卡拼音 → 文件名主干，如 róng→rong2、lǜ→lv4、shi（轻声）→shi0。
  static String syllableOf(String pinyin) {
    final sb = StringBuffer();
    var tone = 0;
    for (final r in pinyin.trim().toLowerCase().runes) {
      final ch = String.fromCharCode(r);
      final m = _marks[ch];
      if (m != null) {
        sb.write(m.$1);
        if (m.$2 != 0) tone = m.$2;
      } else if (RegExp(r'[a-z]').hasMatch(ch)) {
        sb.write(ch);
      }
    }
    if (sb.isEmpty) return '';
    return '$sb$tone';
  }

  /// 点喇叭前由字卡登记「这个字现在读哪个音」，这样多音字（禁 jìn/jīn、臂 bì/bei）读对。
  static final Map<String, String> _reading = {};
  static void rememberReading(String char, String pinyin) =>
      _reading[char] = pinyin;

  AudioPlayer? _player;

  /// 读音资源文件名（主干为带调音节）。
  static String fileName(String pinyin) => '${syllableOf(pinyin)}.mp3';

  Future<void> play(
    String char, {
    String? pinyin,
    String edition = defaultChineseEdition,
    String volume = defaultChineseVolume,
  }) async {
    if (!ready || !enabled || char.isEmpty) return;
    final py = pinyin ?? _reading[char];
    if (py == null || !hasReading(py)) return;
    final dir = chineseVolumeDir(edition: edition, volume: volume);
    final file = '$dir/voice/syllables/${fileName(py)}';
    final p = _player ??= AudioPlayer()..audioCache = AudioCache(prefix: '');
    await playGuarded(p, '单字读音 $char（$py）', file);
  }

  void dispose() => _player?.dispose();
}
