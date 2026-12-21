// CH-86 要求页 02：词卡拖拼的题目数据。代码里不写死任何句子或词：
// 题目来自旧句中选词数据（适配层转换），或带可选 hints 的题文件（parseWordTileItems）。

/// 句中空位标记。
const wordTileBlank = '___';

class WordTileItem {
  WordTileItem({
    required this.id,
    required this.sentence,
    required this.candidates,
    required this.answers,
    this.hints = const {},
  }) {
    final blanks = wordTileBlank.allMatches(sentence).length;
    if (blanks < 1 || blanks > 2) {
      throw FormatException('$id 句子需有 1–2 个空：$sentence');
    }
    if (answers.length != blanks) {
      throw FormatException('$id 答案数与空数不符');
    }
    if (candidates.toSet().length != candidates.length) {
      throw FormatException('$id 候选词重复');
    }
    if (!answers.every(candidates.contains)) {
      throw FormatException('$id 答案必须在候选词中');
    }
    if (candidates.length < blanks + 1) {
      throw FormatException('$id 候选词至少比空数多一个');
    }
  }

  final String id;

  /// 句子，空用 `___`。
  final String sentence;
  final List<String> candidates;

  /// 按空位顺序的正确词。
  final List<String> answers;

  /// 候选词放入后的句意提示（可选）。
  final Map<String, String> hints;

  int get blanks => answers.length;
}

/// 解析题文件（`{items: [{id, params: {sentence, candidates, answers, hints?}}]}`）。
List<WordTileItem> parseWordTileItems(Map<String, dynamic> json) {
  final raw = json['items'];
  if (raw is! List) throw const FormatException('缺少 items');
  final out = <WordTileItem>[];
  final ids = <String>{};
  for (final e in raw) {
    if (e is! Map) throw const FormatException('items 里有非对象项');
    final id = e['id'];
    final p = e['params'];
    if (id is! String || p is! Map) {
      throw const FormatException('题缺少 id 或 params');
    }
    if (!ids.add(id)) throw FormatException('题号重复：$id');
    final sentence = p['sentence'];
    final cands = p['candidates'];
    final answers = p['answers'];
    if (sentence is! String || cands is! List || answers is! List) {
      throw FormatException('$id 缺少 sentence/candidates/answers');
    }
    final hints = p['hints'];
    out.add(
      WordTileItem(
        id: id,
        sentence: sentence,
        candidates: cands.cast<String>(),
        answers: answers.cast<String>(),
        hints: hints is Map ? hints.cast<String, String>() : const {},
      ),
    );
  }
  if (out.isEmpty) throw const FormatException('items 为空');
  return out;
}
