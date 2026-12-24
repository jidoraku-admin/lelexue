import 'dart:convert';

import 'option_shuffle.dart';

/// 短文判断题（WBS 9.5，英语-41）：从题库 JSON 解析出的题目。
/// [passage] 为题干全文（短文与问题合在同一段文字里）。
class PassageQuestion {
  const PassageQuestion({
    required this.id,
    required this.passage,
    required this.options,
    required this.answerIndex,
    required this.level,
    required this.explanation,
  });

  final String id;
  final String passage;
  final List<String> options;
  final int answerIndex;
  final int level;
  final String explanation;
}

/// 解析 assets/data/question_bank/unitN_judge_passage.json。结构不合格的题目直接跳过。
List<PassageQuestion> parsePassageBank(String source) {
  final root = jsonDecode(source) as Map<String, dynamic>;
  // 单元小库可在文件顶层写 shuffleSalt，调整洗牌使最大位置占比 ≤50%（EN-T-380）。
  final bankSalt = (root['shuffleSalt'] as int?) ?? 0;
  final result = <PassageQuestion>[];
  for (final raw in (root['questions'] as List? ?? const [])) {
    if (raw is! Map<String, dynamic>) continue;
    if (raw['itemType'] != 'judge_passage') continue;
    final stem = raw['stem'];
    final answer = raw['answer'];
    final options = raw['options'];
    final id = raw['id'];
    final level = raw['level'];
    if (stem is! Map || answer is! Map || options is! List) continue;
    final text = stem['text'];
    final index = answer['index'];
    if (id is! String || text is! String || index is! int || level is! int) {
      continue;
    }
    final texts = [
      for (final o in options)
        if (o is Map && o['text'] is String) o['text'] as String,
    ];
    if (texts.length != options.length) continue;
    final sh = shuffleOptions(id, texts, index, salt: bankSalt);
    result.add(
      PassageQuestion(
        id: id,
        passage: text,
        options: sh.options,
        answerIndex: sh.answerIndex,
        level: level,
        explanation: ((raw['explanation'] as Map?)?['text'] as String?) ?? '',
      ),
    );
  }
  return result;
}
