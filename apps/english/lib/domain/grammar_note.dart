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

/// 句型 → 语法小讲解；答错该句型时取用。无映射返回空列表。
List<GrammarNote> grammarNotesForPattern(
    String pattern, List<GrammarNote> notes) {
  return notes.where((n) => n.patterns.contains(pattern)).toList();
}

/// 校验：每条讲解映射的句型都存在于句型讲解卡。返回缺失的句型。
List<String> unmappedPatterns(
    List<GrammarNote> notes, List<SentenceCard> cards) {
  final known = cards.map((c) => c.pattern).toSet();
  return [
    for (final n in notes)
      for (final p in n.patterns)
        if (!known.contains(p)) p,
  ];
}
