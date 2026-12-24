import 'dart:convert';

import 'option_shuffle.dart';

/// 补全对话题（WBS 9.5，英语-39）：从题库 JSON 解析出的题目。
class DialogueQuestion {
  const DialogueQuestion({
    required this.id,
    required this.lineBefore,
    required this.lineAfter,
    required this.options,
    required this.answerIndex,
    required this.level,
    required this.explanation,
  });

  final String id;

  /// 空位之前的对话文字。
  final String lineBefore;

  /// 空位之后的对话文字（可能为空）。
  final String lineAfter;
  final List<String> options;
  final int answerIndex;
  final int level;
  final String explanation;
}

const _blank = '____';

/// 解析 assets/data/question_bank/unitN_complete_dialogue.json。
/// 题干必须恰好含一处「____」；结构不合格的题目直接跳过。
List<DialogueQuestion> parseDialogueBank(String source) {
  final root = jsonDecode(source) as Map<String, dynamic>;
  // 单元小库可在文件顶层写 shuffleSalt，调整洗牌使最大位置占比 ≤50%（EN-T-380）。
  final bankSalt = (root['shuffleSalt'] as int?) ?? 0;
  final result = <DialogueQuestion>[];
  for (final raw in (root['questions'] as List? ?? const [])) {
    if (raw is! Map<String, dynamic>) continue;
    if (raw['itemType'] != 'complete_dialogue') continue;
    final stem = raw['stem'];
    final answer = raw['answer'];
    final options = raw['options'];
    if (stem is! Map || answer is! Map || options is! List) continue;
    final text = stem['text'];
    final index = answer['index'];
    final level = raw['level'];
    if (text is! String || index is! int || level is! int) continue;
    final parts = text.split(_blank);
    if (parts.length != 2) continue;
    final texts = [
      for (final o in options)
        if (o is Map && o['text'] is String) o['text'] as String,
    ];
    if (texts.length != options.length) continue;
    final sh = shuffleOptions(
      raw['id'] as String? ?? '',
      texts,
      index,
      salt: bankSalt,
    );
    result.add(
      DialogueQuestion(
        id: raw['id'] as String,
        lineBefore: parts[0].trim(),
        lineAfter: parts[1].trim(),
        options: sh.options,
        answerIndex: sh.answerIndex,
        level: level,
        explanation: ((raw['explanation'] as Map?)?['text'] as String?) ?? '',
      ),
    );
  }
  return result;
}
