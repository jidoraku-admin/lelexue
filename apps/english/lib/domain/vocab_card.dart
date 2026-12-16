/// 词汇卡（WBS 7.1，EN-T-031，英语-22）：图、音、义、例句。
///
/// 词与释义依据 docs/data/english-g3a-u1-entry/word.tsv（课本书后词表），
/// 图为 assets/art/words 下的原创插图，音为 assets/audio 下的配音，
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
  });

  final String en;
  final String zh;
  final String example;
  final String imageAsset;
  final String audioAsset;

  /// 慢速音（EN-T-253，A4）：与正常音同名，放在 assets/audio/slow/。
  String get slowAudioAsset =>
      audioAsset.replaceFirst('assets/audio/', 'assets/audio/slow/');

  /// 图、音、义、例句四项齐全。
  bool get isComplete => [
    en,
    zh,
    example,
    imageAsset,
    audioAsset,
  ].every((s) => s.trim().isNotEmpty);
}

/// Unit 1 词汇卡，顺序与 word.tsv 一致。
const List<VocabCard> unit1VocabCards = [
  VocabCard(
    en: 'hello',
    zh: '喂；你好',
    example: 'Hello, Amy!',
    imageAsset: 'assets/art/words/hello.svg',
    audioAsset: 'assets/audio/hello.wav',
  ),
  VocabCard(
    en: 'hi',
    zh: '嗨；你好（hello 的非正式用语）',
    example: 'Hi, Tom!',
    imageAsset: 'assets/art/words/hi.svg',
    audioAsset: 'assets/audio/hi.wav',
  ),
  VocabCard(
    en: 'I',
    zh: '我',
    example: 'I\'m Tom.',
    imageAsset: 'assets/art/words/i.svg',
    audioAsset: 'assets/audio/i.wav',
  ),
  VocabCard(
    en: 'am',
    zh: '（用于第一人称代词 I 后）是',
    example: 'I am Amy.',
    imageAsset: 'assets/art/words/am.svg',
    audioAsset: 'assets/audio/am.wav',
  ),
  VocabCard(
    en: 'I\'m',
    zh: '我是（I am）',
    example: 'I\'m Amy.',
    imageAsset: 'assets/art/words/im.svg',
    audioAsset: 'assets/audio/i-m.wav',
  ),
  VocabCard(
    en: 'Miss',
    zh: '（用于未婚女子的姓氏或姓名前）小姐，女士',
    example: 'Hello, Miss Li.',
    imageAsset: 'assets/art/words/miss.svg',
    audioAsset: 'assets/audio/miss.wav',
  ),
  VocabCard(
    en: 'what',
    zh: '什么',
    example: 'What\'s your name?',
    imageAsset: 'assets/art/words/what.svg',
    audioAsset: 'assets/audio/what.wav',
  ),
  VocabCard(
    en: 'is',
    zh: '（用于代词 he、she、it，单数名词或不可数名词后）是',
    example: 'My name is Tom.',
    imageAsset: 'assets/art/words/is.svg',
    audioAsset: 'assets/audio/is.wav',
  ),
  VocabCard(
    en: 'what\'s',
    zh: '……是什么（what is）',
    example: 'What\'s your name?',
    imageAsset: 'assets/art/words/whats.svg',
    audioAsset: 'assets/audio/what-s.wav',
  ),
  VocabCard(
    en: 'your',
    zh: '你的；你们的',
    example: 'What\'s your name?',
    imageAsset: 'assets/art/words/your.svg',
    audioAsset: 'assets/audio/your.wav',
  ),
  VocabCard(
    en: 'name',
    zh: '名字',
    example: 'My name is Amy.',
    imageAsset: 'assets/art/words/name.svg',
    audioAsset: 'assets/audio/name.wav',
  ),
  VocabCard(
    en: 'stand up',
    zh: '起立；站起来',
    example: 'Stand up, please.',
    imageAsset: 'assets/art/words/stand-up.svg',
    audioAsset: 'assets/audio/stand-up.wav',
  ),
  VocabCard(
    en: 'boy',
    zh: '男孩',
    example: 'I\'m a boy.',
    imageAsset: 'assets/art/words/boy.svg',
    audioAsset: 'assets/audio/boy.wav',
  ),
  VocabCard(
    en: 'and',
    zh: '和',
    example: 'Tom and Amy.',
    imageAsset: 'assets/art/words/and.svg',
    audioAsset: 'assets/audio/and.wav',
  ),
  VocabCard(
    en: 'girl',
    zh: '女孩',
    example: 'I\'m a girl.',
    imageAsset: 'assets/art/words/girl.svg',
    audioAsset: 'assets/audio/girl.wav',
  ),
  VocabCard(
    en: 'sit down',
    zh: '坐下',
    example: 'Sit down, please.',
    imageAsset: 'assets/art/words/sit-down.svg',
    audioAsset: 'assets/audio/sit-down.wav',
  ),
  VocabCard(
    en: 'Good morning!',
    zh: '早上好！上午好！',
    example: 'Good morning, Miss Li!',
    imageAsset: 'assets/art/words/good-morning.svg',
    audioAsset: 'assets/audio/good-morning.wav',
  ),
  VocabCard(
    en: 'Good afternoon!',
    zh: '下午好！',
    example: 'Good afternoon, Mr Wang!',
    imageAsset: 'assets/art/words/good-afternoon.svg',
    audioAsset: 'assets/audio/good-afternoon.wav',
  ),
  VocabCard(
    en: 'Good evening!',
    zh: '晚上好！',
    example: 'Good evening, Dad!',
    imageAsset: 'assets/art/words/good-evening.svg',
    audioAsset: 'assets/audio/good-evening.wav',
  ),
  VocabCard(
    en: 'Mr',
    zh: '（用于男子的姓氏或姓名前）先生',
    example: 'Hello, Mr Wang.',
    imageAsset: 'assets/art/words/mr.svg',
    audioAsset: 'assets/audio/mr.wav',
  ),
  VocabCard(
    en: 'dad',
    zh: '（非正式用语）爸爸',
    example: 'Hi, Dad!',
    imageAsset: 'assets/art/words/dad.svg',
    audioAsset: 'assets/audio/dad.wav',
  ),
  VocabCard(
    en: 'Goodbye!',
    zh: '再见！',
    example: 'Goodbye, Tom!',
    imageAsset: 'assets/art/words/goodbye.svg',
    audioAsset: 'assets/audio/goodbye.wav',
  ),
  VocabCard(
    en: 'Good night!',
    zh: '晚安！',
    example: 'Good night, Dad!',
    imageAsset: 'assets/art/words/good-night.svg',
    audioAsset: 'assets/audio/good-night.wav',
  ),
  VocabCard(
    en: 'Bye!',
    zh: '再见！',
    example: 'Bye, Amy!',
    imageAsset: 'assets/art/words/bye.svg',
    audioAsset: 'assets/audio/bye.wav',
  ),
];
