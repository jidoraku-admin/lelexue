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
