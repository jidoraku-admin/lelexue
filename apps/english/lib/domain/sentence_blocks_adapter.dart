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
  String? tier,
  Set<String> exclude = const {},
}) {
  final items = <SentenceBlocksItem>[];
  final seen = <String>{};
  // 单元句型里的整句不够时，用 blockSentences（本单元学过、有配音的整句）补足（EN-T-624）。
  final zhMap = {
    for (final e in ((unitJson['sentenceZh'] as Map?) ?? const {}).entries)
      e.key as String: e.value as String,
  };
  final pool = [
    ...(unitJson['sentences'] as List? ?? const []),
    ...(unitJson['blockSentences'] as List? ?? const []),
  ];
  for (final s in pool) {
    for (final part in (s as String).split('/')) {
      final t = part.trim();
      if (t.isEmpty ||
          t.contains('___') ||
          exclude.contains(t) ||
          !seen.add(t)) {
        continue;
      }
      final chunks = splitSentence(t);
      if (chunks.length < SentenceBlocksRound.minSlots ||
          chunks.length > SentenceBlocksRound.maxSlots) {
        continue;
      }
      final sw = _swappable(chunks);
      items.add(
        SentenceBlocksItem(
          id: t,
          sentence: t,
          chunks: sw == null ? chunks : sw.chunks,
          zh: zhMap[t] ?? '',
          audioId: t,
          swap: sw?.swap ?? const [],
          tails: sw?.tails ?? const {},
          capFirst: sw?.capFirst ?? false,
        ),
      );
    }
  }
  items.shuffle(Random(seed));
  // tier：考场前半场取最短的几句（短句），后半场取最长的几句（长句），越考越难（EN-T-636）。
  if (tier == '长句') {
    items.sort((a, b) => b.chunks.length.compareTo(a.chunks.length));
  } else if (tier == '短句') {
    items.sort((a, b) => a.chunks.length.compareTo(b.chunks.length));
  }
  // 取够数后按词块数从少到多排，一局里先短句后长句（EN-T-624）。
  final picked = items.take(count).toList()
    ..sort((a, b) => a.chunks.length.compareTo(b.chunks.length));
  return picked;
}

/// 按空白切词块（标点跟在词后）。
List<String> splitSentence(String sentence) =>
    sentence.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();

/// 重点句型（EN-T-453）逐条深链：取单元数据里与句型相符的句子做积木。
/// 句型里的「___」可换成任意词；忽略大小写；没有相符句子返回空表。
List<SentenceBlocksItem> sentenceBlocksItemsForPattern(
  Map<String, dynamic> unitJson,
  String pattern, {
  int seed = 0,
}) {
  final body = pattern.trim().split('___').map(RegExp.escape).join('.+');
  final re = RegExp('^$body\$', caseSensitive: false);
  final all = sentenceBlocksItemsFromUnitJson(
    unitJson,
    seed: seed,
    count: 1000,
  );
  return [
    for (final i in all)
      if (re.hasMatch(i.sentence.trim())) i,
  ];
}

/// 并列词（X and Y、a, b and c）：词块可互换（EN-T-650）。固定搭配（up and down）不换。
class _Swap {
  _Swap(this.chunks, this.swap, this.tails, this.capFirst);
  final List<String> chunks;
  final List<int> swap;
  final Map<int, String> tails;
  final bool capFirst;
}

const _fixedPairs = {'up', 'down'};

_Swap? _swappable(List<String> chunks) {
  final k = chunks.indexOf('and');
  if (k < 1 || k + 1 >= chunks.length) return null;
  final group = <int>[k - 1];
  while (group.last - 1 >= 0 && chunks[group.last - 1].endsWith(',')) {
    group.add(group.last - 1);
  }
  group
    ..add(k + 1)
    ..sort();
  final tails = <int, String>{};
  final out = [...chunks];
  for (final i in group) {
    final m = RegExp(r"^([A-Za-z']+)([,.!?]*)$").firstMatch(chunks[i]);
    if (m == null) return null;
    // 名字等专有词（句中大写）不换。
    if (i > 0 && m.group(1)![0] != m.group(1)![0].toLowerCase()) return null;
    tails[i] = m.group(2)!;
    out[i] = m.group(1)!.toLowerCase();
  }
  if (group.every((i) => _fixedPairs.contains(out[i]))) return null;
  return _Swap(out, group, tails, group.contains(0));
}
