/// 词汇卡（WBS 7.1，EN-T-031，英语-22）：图、音、义、例句。
///
/// 词与释义依据 docs/data/english-g3a-u1-entry/word.tsv（课本书后词表），
/// 图为 assets/art/pep/words 下的原创插图，音为 assets/audio 下的配音，
/// 例句为原创短句，不取自教材原文。
library;

/// 一张词汇卡。
class VocabCard {
  const VocabCard({
    required this.en,
    required this.zh,
    required this.example,
    required this.imageAsset,
    required this.audioAsset,
    required this.slowAudioAsset,
  });

  final String en;
  final String zh;
  final String example;
  final String imageAsset;
  final String audioAsset;

  /// 慢速档发音（正常语速的 0.7 倍，由 tool/gen_slow_audio.py 生成）。
  final String slowAudioAsset;

  /// 图、音、义、例句四项齐全。
  bool get isComplete => [
    en,
    zh,
    example,
    imageAsset,
    audioAsset,
    slowAudioAsset,
  ].every((s) => s.trim().isNotEmpty);
}
