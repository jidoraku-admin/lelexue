// CH-96：教材点题型（形近字对比、近义词替换）转为现有句中选词配置，不新增玩法。
// 只转 template 为 sentence-fill 的组；连线题（字音配对）由配对模板另行承接。
// 题目为原创，不含课文原文（0003、0012）。

import 'package:shared/game_kit/game_kit.dart';
import 'package:shared/question/choice_shuffle.dart';

import '../data/textbook_point_items.dart';
import 'lesson_learn.dart';
import 'sentence_fill_session.dart';

/// 句中选词类的组（template 为 sentence-fill），可按单元筛选。
List<TextbookPointGroup> sentenceFillGroups(
  List<TextbookPointGroup> groups, {
  int? unit,
}) => [
  for (final g in groups)
    if (g.template == 'sentence-fill' && (unit == null || g.unit == unit)) g,
];

/// 把一组教材点题目转成句中选词配置；空缺标记统一为三个下划线。
/// 没有可用题目时返回 null（SentenceFillConfig 不接受空题目）。
SentenceFillConfig? buildTextbookPointFillConfig(
  TextbookPointGroup group,
  AnswerReporter onAnswer,
) {
  if (group.template != 'sentence-fill') return null;
  final questions = <SentenceFillQuestion>[];
  for (final i in group.items) {
    final answer = i.answer;
    if (answer == null || i.options.length < 2 || !i.options.contains(answer)) {
      continue;
    }
    // 题干里有空缺标记的是句中选词；没有的（如判断近义词能否互换）末尾补一个答案位，同样复用本页面。
    final sentence = i.question.contains('___')
        ? i.question.replaceAll(RegExp('_{3,}'), '___')
        : '${i.question}  ___';
    final options = shuffledById(i.id, [
      for (var k = 0; k < i.options.length; k++)
        GameItem(id: '${i.id}-$k', prompt: i.options[k]),
    ]);
    questions.add(
      SentenceFillQuestion(
        id: '${group.id}-${i.id}',
        sentence: sentence,
        options: options,
        answer: options.firstWhere((o) => o.prompt == answer),
        explain: i.why,
      ),
    );
  }
  if (questions.isEmpty) return null;
  return SentenceFillConfig(questions: questions, onAnswer: onAnswer);
}

/// CH-141：教材点连线按钮标题。同一个点下有多组时，补上页码与首题的字，保证各项能区分。
String pointMatchLabel(TextbookPointGroup g) {
  final chars = [
    for (final i in g.items.take(1))
      for (final p in i.pairs.take(3)) p.$1,
  ].join('');
  // 字与拼音、字与词连线：前面放字，按钮被截断时各项仍不同，也不会被「第N课生字」挤掉。
  if (chars.isNotEmpty) {
    final kind = isWordLinkGroup(g) ? '字与词' : '字与拼音';
    return '配对消除 $chars · $kind';
  }
  return '${g.page} 配对消除：${g.point}';
}

/// 字音类的组（template 为 pinyin-match），可按单元筛选。
List<TextbookPointGroup> pinyinGroups(
  List<TextbookPointGroup> groups, {
  int? unit,
}) => [
  for (final g in groups)
    if (g.template == 'pinyin-match' && (unit == null || g.unit == unit)) g,
];

/// 字音类组里的选择题（读音、音序）转句中选词配置：题干末尾补空缺标记，复用同一页面。
SentenceFillConfig? buildTextbookPointChoiceConfig(
  TextbookPointGroup group,
  AnswerReporter onAnswer,
) {
  final questions = <SentenceFillQuestion>[];
  var seq = 0;
  for (final i in group.items) {
    final answer = i.answer;
    if (answer == null || i.options.length < 2 || !i.options.contains(answer)) {
      continue;
    }
    final shuffled = shuffledById(i.id, [
      for (var k = 0; k < i.options.length; k++)
        GameItem(id: '${i.id}-$k', prompt: i.options[k]),
    ]);
    // 组内每 n 题用一个按组 id 洗过的排列分配答案位置：各位置占比均衡，又不是固定的首、中、末循环（CH-216）。
    final from = shuffled.indexWhere((o) => o.prompt == answer);
    final to = _answerSlot(group.id, seq++, shuffled.length);
    final options = [...shuffled];
    options.insert(to, options.removeAt(from));
    questions.add(
      SentenceFillQuestion(
        id: '${group.id}-${i.id}',
        sentence: '${i.question}  ___',
        options: options,
        answer: options.firstWhere((o) => o.prompt == answer),
        explain: i.why,
      ),
    );
  }
  if (questions.isEmpty) return null;
  return SentenceFillConfig(questions: questions, onAnswer: onAnswer);
}

/// 第 [seq] 题的答案位置：每 [n] 题为一轮，每轮一个按「组 id＋轮次」固定洗出的排列。
int _answerSlot(String groupId, int seq, int n) {
  final perm = shuffledById('$groupId#${seq ~/ n}', [
    for (var k = 0; k < n; k++) GameItem(id: '$k', prompt: '$k'),
  ]);
  return int.parse(perm[seq % n].id);
}

/// CH-112、CH-125：按题 id 固定种子洗牌（同一题每次顺序一致，可复现），避免答案恒在第 1 项。
/// 洗牌由共通件 shuffleChoiceOptions 完成（只用 32 位整数运算，Web 与 VM 序列一致）。
List<GameItem> shuffledById(String id, List<GameItem> items) {
  // 共通件要求 2～6 项；超出时保持原序。
  if (items.length < 2 || items.length > 6) return [...items];
  final r = shuffleChoiceOptions(
    questionId: id,
    options: [for (final i in items) i.id],
    answerIndexes: const [0],
  );
  return [for (final k in r.order) items[k]];
}

/// 字音类组里的连线题转配对配置：每道连线题的各对合并为一局；没有连线题返回 null。
MatchConfig? buildTextbookPointMatchConfig(
  TextbookPointGroup group,
  AnswerReporter onAnswer,
) {
  final pairs = <(GameItem, GameItem)>[];
  for (final i in group.items) {
    for (var k = 0; k < i.pairs.length; k++) {
      final id = '${group.id}-${i.id}-$k';
      pairs.add((
        GameItem(id: id, prompt: i.pairs[k].$1),
        GameItem(id: id, prompt: i.pairs[k].$2),
      ));
    }
  }
  if (pairs.isEmpty) return null;
  return MatchConfig(pairs: pairs, onAnswer: onAnswer);
}

/// 字与拼音连线组属于哪一课：组 id 形如 char-link-u2-l5a；认不出（整单元的组）返回 null。
int? pointGroupLesson(TextbookPointGroup g) {
  final m = RegExp(r'-l(\d+)[a-z]?$').firstMatch(g.id);
  return m == null ? null : int.parse(m.group(1)!);
}

/// 连线组的类型：右列带空缺标记「（ ）」的是字与词语连线，否则是字与拼音。
bool isWordLinkGroup(TextbookPointGroup g) => g.items.any(
  (i) => i.pairs.any((p) => RegExp(r'[（(]\s*[）)]').hasMatch(p.$2)),
);

/// 本课「字与词」配对：只用本课生字卡里已有的字和词语（卡上 words），不另编。
/// 每个字取第一个「字只出现一次」的词语，把该字挖空；同一空缺样式在本课出现两次的
/// （如两个字都能补进「（ ）子」）整体丢弃，避免一个空对应多个字。
/// 可用的对子不足 [minPairs] 时返回 null（入口不显示，由调用方报告缺数据的课）。
MatchConfig? buildLessonWordLinkConfig(
  Map<String, CharCard> cards,
  AnswerReporter onAnswer, {
  required String idPrefix,
  int maxPairs = 8,
  int minPairs = 3,
}) {
  final cand = <(String, String)>[];
  for (final e in cards.entries) {
    for (final w in e.value.words) {
      if (w.runes.length >= 2 && w.split(e.key).length == 2) {
        cand.add((e.key, w.replaceFirst(e.key, '（ ）')));
        break;
      }
    }
  }
  final count = <String, int>{};
  for (final c in cand) {
    count[c.$2] = (count[c.$2] ?? 0) + 1;
  }
  final pairs = <(GameItem, GameItem)>[];
  for (final c in cand) {
    if (count[c.$2]! > 1 || pairs.length >= maxPairs) continue;
    final id = '$idPrefix-${c.$1}';
    pairs.add((GameItem(id: id, prompt: c.$1), GameItem(id: id, prompt: c.$2)));
  }
  if (pairs.length < minPairs) return null;
  return MatchConfig(pairs: pairs, onAnswer: onAnswer);
}
