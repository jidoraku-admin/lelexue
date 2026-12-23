// CH-86 要求页 02：把旧句中选词题转成词卡拖拼题。旧题数据不改；
// 候选词重复的题（同一词出现两次）无法按词定位，跳过不转。

import 'package:shared/game_kit/game_kit.dart';

import 'sentence_fill_session.dart';
import 'textbook_point_adapter.dart' show shuffledById;
import 'word_tile_data.dart';

/// 旧题 → 词卡题；[hints] 为按题号给的可选句意提示（词 → 提示）。
List<WordTileItem> wordTileFromSentenceFill(
  List<SentenceFillQuestion> questions, {
  Map<String, Map<String, String>> hints = const {},
}) => [
  for (final q in questions)
    if (q.options.map((o) => o.prompt).toSet().length == q.options.length)
      WordTileItem(
        id: q.id,
        sentence: q.sentence,
        candidates: _shuffled(q.id, [for (final o in q.options) o.prompt]),
        answers: [q.answer.prompt],
        hints: hints[q.id] ?? const {},
      ),
];

/// 直接从单元数据里的记录转（与 buildSentenceFillConfig 同源）。
List<WordTileItem> wordTileFromUnitRecords(
  List<({String id, String sentence, List<String> options, int answerIndex})>
  records, {
  Map<String, Map<String, String>> hints = const {},
}) => [
  for (final s in records)
    if (s.options.toSet().length == s.options.length)
      WordTileItem(
        id: s.id,
        sentence: s.sentence,
        candidates: _shuffled(s.id, s.options),
        answers: [s.options[s.answerIndex]],
        hints: hints[s.id] ?? const {},
      ),
];

/// CH-124：候选词盘按题 id 固定洗牌（同一题每次顺序一致）。
List<String> _shuffled(String id, List<String> words) => [
  for (final o in shuffledById(id, [
    for (var i = 0; i < words.length; i++) GameItem(id: '$i', prompt: words[i]),
  ]))
    o.prompt,
];
