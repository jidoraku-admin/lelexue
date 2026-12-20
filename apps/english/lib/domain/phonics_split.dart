/// 拼读拆分（WBS EN-T-255 ①，对标 A6）：每个单词的字母组合与发音一一对应。
///
/// 拆分与音标为自写的教学标注（source: 自编，依词表单词；authored_by: 英语对话），不含课本原文。
/// 多词短语与带标点的词，词间空格、标点各占一段（sound 为空），用于分色显示时原样还原。
library;

/// 一段：字母组合 [letters] 对应发音 [sound]（空表示空格或标点；'不发音' 表示该字母不发音）。
class PhonicsPart {
  const PhonicsPart(this.letters, this.sound);

  final String letters;
  final String sound;

  /// 空格或标点，不参与分色。
  bool get isSeparator => sound.isEmpty;
}

/// 拼读拆分表。精通版 Unit 1 写死的拆分已删（EN-T-273，决定 0082 第 11 条）；
/// PEP 单元数据提供拆分后再接入，在此之前各页面不显示拆分。
const Map<String, List<PhonicsPart>> _phonicsByWord = {};

/// 取某词的拼读拆分；没有则返回 null。
List<PhonicsPart>? phonicsFor(String word) => _phonicsByWord[word];

/// 拆分段拼回的文字应与原词完全一致（含大小写）。
bool phonicsMatches(String word, List<PhonicsPart> parts) =>
    parts.map((p) => p.letters).join() == word;
