/// 句型讲解卡（WBS 7.2，英语-23）。
///
/// 内容为预先写好的文字，只讲「结构 + 用法 + 例句」；句型结构依据
/// docs/data/english-g3a-sentences.json（仅结构，___ 为词汇位，不含教材原文对话）。
library;

/// 一张句型讲解卡。
class SentenceCard {
  SentenceCard({
    required this.pattern,
    required this.usage,
    required this.examples,
  }) {
    if (pattern.trim().isEmpty || usage.trim().isEmpty || examples.isEmpty) {
      throw ArgumentError('句型讲解卡的句型、用法、例句都不能为空');
    }
    if (examples.any((e) => e.trim().isEmpty)) {
      throw ArgumentError('例句不能为空白');
    }
  }

  /// 句型结构，如 "I'm ___."。
  final String pattern;

  /// 用法说明（中文）。
  final String usage;

  /// 例句（原创，不取自教材）。
  final List<String> examples;
}

/// Unit 1 六个目标句型的讲解卡，顺序与 english-g3a-sentences.json 一致。
final List<SentenceCard> unit1SentenceCards = [
  SentenceCard(
    pattern: 'Good morning / afternoon / evening / night.',
    usage: '按时间段打招呼：上午说 morning，下午 afternoon，傍晚 evening；睡前道别说 night。',
    examples: ['Good morning, Miss Li.', 'Good night, Mum.'],
  ),
  SentenceCard(
    pattern: 'Goodbye. / Bye.',
    usage: '分别时说。Bye 更口语、更随意。',
    examples: ['Goodbye, Tom.', 'Bye, Lily!'],
  ),
  SentenceCard(
    pattern: 'Hello. / Hi.',
    usage: '见面打招呼。Hi 更口语，对朋友常用。',
    examples: ['Hello, Mr Wang.', 'Hi, Amy!'],
  ),
  SentenceCard(
    pattern: "What's your name?",
    usage: '询问对方的名字。What is 可缩写成 What\'s。',
    examples: ["What's your name?", "What's your name, please?"],
  ),
  SentenceCard(
    pattern: "I'm ___.",
    usage: '介绍自己，横线处放自己的名字。I am 可缩写成 I\'m。',
    examples: ["I'm Tom.", "I'm Amy."],
  ),
  SentenceCard(
    pattern: "Hi, ___. I'm ___.",
    usage: '先称呼对方，再介绍自己：第一个横线是对方的名字，第二个是自己的名字。',
    examples: ["Hi, Tom. I'm Amy.", "Hi, Amy. I'm Tom."],
  ),
];
