import 'dart:convert';

import 'option_shuffle.dart';

/// 选择题（WBS 9.5，英语-38）：从题库 JSON 解析出的题目。
class ChooseQuestion {
  const ChooseQuestion({
    required this.id,
    required this.stem,
    required this.options,
    required this.answerIndex,
    required this.explanation,
  });

  final String id;
  final String stem;
  final List<String> options;
  final int answerIndex;
  final String explanation;
}

/// 解析 assets/data/question_bank/unitN_choose.json。
/// 结构不合格（缺题干、选项不是文字、答案类型不对）的题目直接跳过。
List<ChooseQuestion> parseChooseBank(String source) {
  final root = jsonDecode(source) as Map<String, dynamic>;
  // 单元小库可在文件顶层写 shuffleSalt，调整洗牌使最大位置占比 ≤50%（EN-T-380）。
  final bankSalt = (root['shuffleSalt'] as int?) ?? 0;
  final result = <ChooseQuestion>[];
  for (final raw in (root['questions'] as List? ?? const [])) {
    if (raw is! Map<String, dynamic>) continue;
    if (raw['itemType'] != 'choose') continue;
    final stem = raw['stem'];
    final answer = raw['answer'];
    final options = raw['options'];
    if (stem is! Map || answer is! Map || options is! List) continue;
    final text = stem['text'];
    final index = answer['index'];
    if (text is! String || text.isEmpty || index is! int) continue;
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
      ChooseQuestion(
        id: raw['id'] as String,
        stem: text,
        options: sh.options,
        answerIndex: sh.answerIndex,
        explanation: ((raw['explanation'] as Map?)?['text'] as String?) ?? '',
      ),
    );
  }
  return result;
}
