import 'dart:math';

import 'sentence_blocks_round.dart';

/// 句子积木（R2，决定 0082）：从单元数据的 `sentences` 转为游戏项，代码里不写死任何课的句子。
/// 含「___」的模板句跳过；「/」两侧拆成独立短句；按空格切词块，
/// 词块数不在 [SentenceBlocksRound.minSlots]..[SentenceBlocksRound.maxSlots] 的句子跳过。
/// 一局取 [count] 句，按 [seed] 确定性打乱。
List<SentenceBlocksItem> sentenceBlocksItemsFromUnitJson(
  Map<String, dynamic> unitJson, {
  int seed = 0,
  int count = 8,
}) {
  final items = <SentenceBlocksItem>[];
  final seen = <String>{};
  for (final s in (unitJson['sentences'] as List? ?? const [])) {
    for (final part in (s as String).split('/')) {
      final t = part.trim();
      if (t.isEmpty || t.contains('___') || !seen.add(t)) continue;
      final chunks = splitSentence(t);
      if (chunks.length < SentenceBlocksRound.minSlots ||
          chunks.length > SentenceBlocksRound.maxSlots) {
        continue;
      }
      items.add(
        SentenceBlocksItem(id: t, sentence: t, chunks: chunks, audioId: t),
      );
    }
  }
  items.shuffle(Random(seed));
  return items.take(count).toList();
}

/// 按空白切词块（标点跟在词后）。
List<String> splitSentence(String sentence) =>
    sentence.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
