import 'dart:math';

import 'phonics_split.dart';
import 'unit.dart';
import 'word_drag_round.dart';

/// 词卡拖拼（R1，决定 0082）：从单元词表转为游戏项，代码里不写死任何课的词。
/// 有拼读拆分用拼读块；没有则按字母切，空格与标点各占一块。
/// 块数超过引擎槽位上限（12）的词跳过；一局取 [count] 个词，按 [seed] 确定性打乱。
List<WordDragItem> wordDragItemsFromUnit(
  Unit unit, {
  int seed = 0,
  int count = 8,
  int? lesson,
}) {
  // [lesson] 为课号（从 1 起）时只取本课词，课内练的「认读」用它做到按课全覆盖。
  final only = lesson != null && lesson >= 1 && lesson <= unit.lessons.length
      ? unit.lessons[lesson - 1].words
      : null;
  final items = <WordDragItem>[];
  for (final w in unit.words) {
    if (only != null && only.isNotEmpty && !only.contains(w.en)) continue;
    final parts = splitForDrag(w.en);
    if (parts.isEmpty || parts.length > WordDragRound.maxSlots) continue;
    items.add(
      WordDragItem(
        id: w.en,
        word: w.en,
        zh: w.zh,
        parts: parts,
        iconId: w.en,
        audioId: w.en,
      ),
    );
  }
  items.shuffle(Random(seed));
  return items.take(count).toList();
}

/// 一个词的拖拼块：优先用拼读拆分（且拼回原词），否则逐字符切。
List<String> splitForDrag(String word) {
  final parts = phonicsFor(word);
  if (parts != null && phonicsMatches(word, parts)) {
    return [for (final p in parts) p.letters];
  }
  return word.split('');
}
