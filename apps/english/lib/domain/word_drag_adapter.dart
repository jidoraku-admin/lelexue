import 'dart:math';

import 'phonics_split.dart';
import 'lesson_scope.dart';
import 'unit.dart';
import 'word_drag_round.dart';

/// 词卡拖拼（R1，决定 0082）：从单元词表转为游戏项，代码里不写死任何课的词。
/// 有拼读拆分用拼读块；没有则按字母切，空格与标点各占一块。
/// 块数超过引擎槽位上限（12）的词跳过；一局取 [count] 个词，按 [seed] 确定性打乱。
List<WordDragItem> wordDragItemsFromUnit(
  Unit unit, {
  int seed = 0,
  int count = 12,
  int? lesson,
  int minLength = 0,
}) {
  // [lesson] 为课号（从 1 起）时只取本课和已学过各课的词（本课在前，不够一局用前面课补），
  // 课内练的「认读」用它做到按课全覆盖又不提前出现后面课的词。
  final scoped = lesson != null && lesson >= 1 && lesson <= unit.lessons.length;
  int? lessonOfWord(String en) {
    if (!scoped) return null;
    for (var i = lesson - 1; i >= 0; i--) {
      if (unit.lessons[i].words.contains(en)) return i + 1;
    }
    return lesson + 1; // 不属于本课及前面各课
  }

  final items = <WordDragItem>[];
  final lessonOf = <String, int?>{};
  for (final w in unit.words) {
    final l = lessonOfWord(w.en);
    if (scoped && l! > lesson) continue;
    lessonOf[w.en] = l;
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
  // 考场首式用较长的词（EN-T-658）：够数才筛，不够就不筛。
  if (minLength > 0) {
    final longer = items.where((i) => i.word.length >= minLength).toList();
    if (longer.length >= count) {
      items
        ..clear()
        ..addAll(longer);
    }
  }
  final List<WordDragItem> picked;
  if (!scoped) {
    items.shuffle(Random(seed));
    picked = items.take(count).toList();
  } else {
    // 同一个词算在离本课最近的那一课；本课词在前。
    // 第 2、3 课只取本课新词，前面课的词最多补 3 个复习（EN-T-806，首轮减量）。
    picked = scopeByLessonCapped<WordDragItem>(
      items,
      lesson,
      (i) => lessonOf[i.id],
      seed: seed,
    ).take(count).toList();
  }
  return orderByDifficulty(picked);
}

/// 一局内由易到难（EN-T-507）：块数少的词在前，同样长的保持原顺序，
/// 同长且只差一个字母的易混词（big/pig）相邻出现，后段的听音拼词才有分别的价值。
List<WordDragItem> orderByDifficulty(List<WordDragItem> items) {
  final idx = <WordDragItem, int>{
    for (var i = 0; i < items.length; i++) items[i]: i,
  };
  final sorted = [...items]
    ..sort((a, b) {
      final c = a.parts.length.compareTo(b.parts.length);
      return c != 0 ? c : idx[a]!.compareTo(idx[b]!);
    });
  bool confusable(WordDragItem a, WordDragItem b) {
    if (a.word.length != b.word.length) return false;
    var n = 0;
    for (var i = 0; i < a.word.length; i++) {
      if (a.word[i] != b.word[i]) n++;
    }
    return n == 1;
  }

  final out = <WordDragItem>[];
  final rest = [...sorted];
  while (rest.isNotEmpty) {
    final first = rest.removeAt(0);
    out.add(first);
    final j = rest.indexWhere((o) => confusable(first, o));
    if (j >= 0) out.add(rest.removeAt(j));
  }
  return out;
}

/// 一个词的拖拼块：优先用拼读拆分（且拼回原词），否则逐字符切。
List<String> splitForDrag(String word) {
  final parts = phonicsFor(word);
  if (parts != null && phonicsMatches(word, parts)) {
    return [for (final p in parts) p.letters];
  }
  return word.split('');
}
