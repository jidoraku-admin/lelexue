import 'package:audioplayers/audioplayers.dart';

import 'asset_paths.dart';

/// 生字单字读音（CH-73）：文件 `voice/chars/<码位十六进制>.mp3`。播放失败一律静默。
class CharVoice {
  /// 读音文件已入库（PR #4124），生字卡喇叭可点；缺文件时 play 静默。
  static const bool ready = true;

  /// CH-93-b：错字更正后的字读音已由 chinese-char-voice 生成入库；
  /// 余「毅」（尚无生字卡）与第 25 课新补的 6 字（硝 危 险 势 瓦 帘，CH-93），
  /// 读音待 chinese-char-voice 生成后移出。
  static const Set<String> pendingVoice = {
    '相',
    '案',
    '规',
    '则',
    '杏',
    '票',
    '挤',
    '争',
    '频',
    '勾',
    '挖',
    '油', // CH-95 第 4–6 课补卡
    '屋',
    '板',
    '准',
    '备',
    '等',
    '暴',
    '钻',
    '爬',
    '漂',
    '晒',
    '普',
    '式', // CH-95 第 8、11 课补卡
    '另', '及', '卷', '救', '命', '管', '刚', // CH-95 第 12 课补卡
    '亲', '祖', '羽', '翠', '蓝', '静', '悄', '吞', // CH-95 第 14 课补卡
    '盛', '耍', '使', '欠', '朝', // CH-95 第 15 课补卡
    '景', '淡', '浅', '底', '岩', '鹿', '划', '布', '茂', '密', '料', // CH-95 第 16 课补卡
    '灰', '跟', '壳', '院', '透', '除', '踩', // CH-95 第 17 课补卡
    '抽', '严', '挡', '坛', '显', '苍', '药', '材', '软', '刮', '捉', // CH-95 第 18 课补卡
    '孤', '饮', '欲', '琴', '柔', '感', '鸣', '塘', // CH-95 第 20、21 课补卡
    '虾', '昆', '仅', '荣', '枯', '态', '刺', '部', '秘', // CH-95 第 22 课补卡
    '念', '考', '试', '退', '努', '单', '留', '度', '奋', // CH-95 第 24 课补卡
    '夺', '秒', '睁', '眨', '瞪', '瞅', '怒', '眶', '呆', '睹', // CH-95 第 25 课补卡
    '恒',
    '圣',
    '萌',
    '妥',
    '轴',
    '阁',
    '培',
    '厘',
    '申',
    '介',
    '绍',
    '宗',
    '旨',
    '占',
    '乏',
    '螺',
    '螃',
    '蟹',
    '鲤',
    '鲫',
    '鲨', // CH-95 园地识字加油站补卡
    '磨',
    '萧',
    '促',
    '棕',
    '喇',
    '叭',
    '倍',
    '官',
    '委',
    '局',
    '搞',
    '矩',
    '丫',
    '希',
    '联',
    '系',
    '瘦',
    '罢',
    '碌',
    '粪',
    '辈',
    '眠',
    '扮',
    '裕',
    '构', // CH-95 识字表补卡
    '飘', '读', '热', '闹', '粗', '壮', '洁', '狂', '功', '互', '黄', // CH-95 补卡
    '少', '冲', '处', '角', // CH-95 蓝字多音字补卡
    '中', '答', '大', '担', // CH-95 蓝字多音字补卡（二）
    '记', '哩', // CH-95 补卡（三）
    '强', // CH-95 补卡（四）
    '应', '几', '还', '禁', // CH-108 补卡
    '毅', '硝', '危', '险', '势', '瓦', '帘',
  };

  /// 该字有读音文件可播。
  static bool hasVoice(String char) => !pendingVoice.contains(char);

  /// 测试环境没有音频插件时可关闭。
  static bool enabled = true;

  AudioPlayer? _player;

  /// 字对应的资源文件名。
  static String fileName(String char) =>
      '${char.runes.first.toRadixString(16)}.mp3';

  Future<void> play(
    String char, {
    String edition = defaultChineseEdition,
    String volume = defaultChineseVolume,
  }) async {
    if (!ready || !enabled || char.isEmpty) return;
    final dir = chineseVolumeDir(edition: edition, volume: volume);
    final file = '$dir/voice/chars/${fileName(char)}';
    try {
      final p = _player ??= AudioPlayer()..audioCache = AudioCache(prefix: '');
      await p.stop();
      try {
        await p.play(AssetSource('packages/lelexue_chinese/$file'));
      } catch (_) {
        await p.play(AssetSource(file));
      }
    } catch (_) {}
  }

  void dispose() => _player?.dispose();
}
