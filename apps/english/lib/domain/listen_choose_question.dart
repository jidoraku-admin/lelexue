import 'dart:convert';

import 'option_shuffle.dart';

/// 听选题（WBS 9.5，英语-37）：从题库 JSON 解析出的题目。
class ListenChooseQuestion {
  const ListenChooseQuestion({
    required this.id,
    required this.audio,
    required this.prompt,
    required this.options,
    required this.answerIndex,
    required this.explanation,
  });

  final String id;

  /// audio_index.json 的键（即要朗读的英文）。
  final String audio;
  final String prompt;
  final List<String> options;
  final int answerIndex;
  final String explanation;
}

/// 解析 assets/data/question_bank/unitN_listen_choose.json。
/// 题目结构不合格（缺音频、缺选项、答案类型不对）的题目直接跳过，不让整页崩溃。
List<ListenChooseQuestion> parseListenChooseBank(String source) {
  final root = jsonDecode(source) as Map<String, dynamic>;
  // 单元小库可在文件顶层写 shuffleSalt，调整洗牌使最大位置占比 ≤50%（EN-T-380）。
  final bankSalt = (root['shuffleSalt'] as int?) ?? 0;
  final result = <ListenChooseQuestion>[];
  for (final raw in (root['questions'] as List? ?? const [])) {
    if (raw is! Map<String, dynamic>) continue;
    if (raw['itemType'] != 'listen_choose') continue;
    final stem = raw['stem'];
    final answer = raw['answer'];
    final options = raw['options'];
    if (stem is! Map || answer is! Map || options is! List) continue;
    final audio = stem['audio'];
    final index = answer['index'];
    if (audio is! String || audio.isEmpty || index is! int) continue;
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
      ListenChooseQuestion(
        id: raw['id'] as String,
        audio: audio,
        prompt: (stem['text'] as String?) ?? '',
        options: sh.options,
        answerIndex: sh.answerIndex,
        explanation: ((raw['explanation'] as Map?)?['text'] as String?) ?? '',
      ),
    );
  }
  return result;
}
