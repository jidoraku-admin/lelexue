/// 语法小讲解（WBS 7.3，英语-22）。
///
/// 语法点来自 docs/data/english-g3a-five-aspects.json「4_语法.归纳」（作者归纳，
/// 不含教材原文）；每个语法点映射到句型关的句型（见 sentence_card.dart），
/// 作为答错时的即时讲解，内容为预先写好的文字。
library;

import 'sentence_card.dart';

/// 一条语法小讲解。
class GrammarNote {
  GrammarNote({
    required this.id,
    required this.point,
    required this.explanation,
    required this.patterns,
  }) {
    if (id.trim().isEmpty ||
        point.trim().isEmpty ||
        explanation.trim().isEmpty ||
        patterns.isEmpty) {
      throw ArgumentError('语法小讲解的编号、语法点、讲解、映射句型都不能为空');
    }
  }

  final String id;

  /// 语法点（归纳结果）。
  final String point;

  /// 一两句中文讲解。
  final String explanation;

  /// 映射到的句型结构（须出现在句型讲解卡中）。
  final List<String> patterns;
}

/// Unit 1 涉及的语法点。
final List<GrammarNote> unit1GrammarNotes = [
  GrammarNote(
    id: 'g-be-person',
    point: 'be 动词与人称对应（I am / He is / She is）',
    explanation: "说自己用 I am（缩写 I'm）；说别人用 He is / She is。",
    patterns: ["I'm ___.", "Hi, ___. I'm ___."],
  ),
  GrammarNote(
    id: 'g-wh-question',
    point: '特殊疑问句：以疑问词开头',
    explanation: 'What 开头的句子是在问「什么」，回答时要给出具体内容，不能只答 Yes / No。',
    patterns: ["What's your name?"],
  ),
];

/// Unit 2 涉及的语法点（句型取自 assets/data/unit2.json 的 sentences）。
final List<GrammarNote> unit2GrammarNotes = [
  GrammarNote(
    id: 'g-have-a',
    point: 'have 表示「有」：I have a + 单数名词',
    explanation: '说自己有某样东西用 I have a ___；a 放在以辅音音素开头的单数名词前。',
    patterns: ['I have a ___.'],
  ),
  GrammarNote(
    id: 'g-can-request',
    point: 'Can I ...? 礼貌地请求',
    explanation: '想借用别人的东西，用 Can I use your ___? 问；同意用 Sure, here you are. 回答。',
    patterns: ['Can I use your ___?', 'Sure, here you are.'],
  ),
];

/// Unit 3 涉及的语法点（句型取自 assets/data/unit3.json 的 sentences）。
final List<GrammarNote> unit3GrammarNotes = [
  GrammarNote(
    id: 'g-whats-this',
    point: '用 What\'s this? 问「这是什么」，用 It\'s a ___. 回答',
    explanation: "问眼前的东西用 What's this?，回答要说出具体名称：It's a ___.",
    patterns: ["What's this?", "It's a ___."],
  ),
  GrammarNote(
    id: 'g-can-play',
    point: 'Can I play with ...? 征求同意',
    explanation: '想玩别人的玩具，用 Can I play with ___? 征求同意。',
    patterns: ['Can I play with it?'],
  ),
];

/// Unit 4 涉及的语法点（句型取自 assets/data/unit4.json 的 sentences）。
final List<GrammarNote> unit4GrammarNotes = [
  GrammarNote(
    id: 'g-this-is-my',
    point: 'This is my ___. 介绍身边的人',
    explanation: '介绍朋友或家人，用 This is my ___.，my 表示「我的」。',
    patterns: ['This is my ___.'],
  ),
  GrammarNote(
    id: 'g-she-he-is',
    point: 'She is ... / He is ... 描述人',
    explanation: '说女孩用 She is ___.，说男孩用 He is ___.；is 跟在 she、he 后面。',
    patterns: ['She is ___. / He is ___.', 'She is tall. / She is short.'],
  ),
  GrammarNote(
    id: 'g-she-he-has',
    point: 'She has ... / He has ... 描述外貌',
    explanation: '说她或他「有」什么，用 has；说我用 have：I have a friend.',
    patterns: [
      'She has ___. / He has ___.',
      'I have a friend.',
      'She has big eyes and long hair.',
      'He has big ears and a big nose.',
    ],
  ),
  GrammarNote(
    id: 'g-who-look-like',
    point: 'Who is ...? What does he or she look like?',
    explanation: '问是谁用 Who is ...?，问长什么样用 What does he or she look like?',
    patterns: ['Who is your best friend? What does he or she look like?'],
  ),
];

/// Unit 5 涉及的语法点（句型取自 assets/data/unit5.json 的 sentences）。
final List<GrammarNote> unit5GrammarNotes = [
  GrammarNote(
    id: 'g-lets-buy',
    point: "Let's buy some ___. 提议买东西",
    explanation: "提议一起买什么，用 Let's buy some ___.；同意用 OK.，还想加别的用 too。",
    patterns: ["Let's buy some ___.", "Let's buy some ___ too.", 'OK.'],
  ),
  GrammarNote(
    id: 'g-do-you-like',
    point: 'Do you like ___? 问喜欢',
    explanation: '问对方喜不喜欢，用 Do you like ___?；喜欢答 Yes, I do.，不喜欢答 No, I don\'t.',
    patterns: ['Do you like ___?', 'Yes, I do.', "No, I don't."],
  ),
];

/// Unit 6 涉及的语法点（句型取自 assets/data/unit6.json 的 sentences）。
final List<GrammarNote> unit6GrammarNotes = [
  GrammarNote(
    id: 'g-have-some',
    point: 'Have some ___. 请对方吃/喝',
    explanation: '请别人吃或喝什么，用 Have some ___.；收到后说 Thank you.',
    patterns: ['Have some ___.', 'Thank you.'],
  ),
  GrammarNote(
    id: 'g-what-do-you-want',
    point: 'What do you want for dinner? 问想要什么',
    explanation: '问晚饭想吃什么，用 What do you want for dinner?；回答用 I want ___.，也可用 I like ___. 说喜欢。',
    patterns: ['What do you want for dinner?', 'I want ___.', 'I like ___.'],
  ),
  GrammarNote(
    id: 'g-you-need',
    point: 'You need ___. / What about ___? 建议与询问',
    explanation: "建议对方需要什么用 You need ___.；换个话题或提议用 What about ___?；不喜欢要礼貌说 Thank you. But I don't like ___.",
    patterns: [
      'You need ___.',
      'What about ___?',
      "Thank you. But I don't like ___.",
    ],
  ),
];

/// 句型 → 语法小讲解；答错该句型时取用。无映射返回空列表。
List<GrammarNote> grammarNotesForPattern(
  String pattern,
  List<GrammarNote> notes,
) {
  return notes.where((n) => n.patterns.contains(pattern)).toList();
}

/// 校验：每条讲解映射的句型都存在于句型讲解卡。返回缺失的句型。
List<String> unmappedPatterns(
  List<GrammarNote> notes,
  List<SentenceCard> cards,
) {
  final known = cards.map((c) => c.pattern).toSet();
  return [
    for (final n in notes)
      for (final p in n.patterns)
        if (!known.contains(p)) p,
  ];
}
