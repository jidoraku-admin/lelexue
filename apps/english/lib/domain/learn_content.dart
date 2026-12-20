/// 讲解卡内容按单元数据生成（WBS 25.1，EN-T-208；EN-T-288：改读 PEP 单元数据，不写死课本内容）。
///
/// 词汇卡取单元的 words，句型卡取 sentences 与 knowledgePoints，语法小讲解与错因库按知识点生成；
/// 图、音文件名按词推出（assets/art/pep/words/、assets/audio/），换版本只需换数据。
library;

import 'error_explanation.dart';
import 'grammar_note.dart';
import 'knowledge_points.dart';
import 'sentence_card.dart';
import 'unit.dart';
import 'vocab_card.dart';

class LearnContent {
  const LearnContent({
    required this.vocab,
    required this.sentences,
    required this.grammar,
    required this.errorBank,
  });

  final List<VocabCard> vocab;
  final List<SentenceCard> sentences;
  final List<GrammarNote> grammar;
  final ErrorExplanationBank errorBank;
}

/// 词的文件名主干：小写，非字母数字的连续字符换成 "-"（与 audio_index 的文件命名一致）。
String wordSlug(String en) => en
    .toLowerCase()
    .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
    .replaceAll(RegExp(r'^-+|-+$'), '');

/// 取单元的讲解内容；单元没有词也没有知识点时返回 null（界面不显示入口）。
LearnContent? learnContentForUnit(Unit unit) {
  if (unit.words.isEmpty && unit.knowledgePoints.isEmpty) return null;
  return learnContentFromData(
    words: unit.words,
    sentences: unit.sentences,
    knowledgePoints: unit.knowledgePoints,
  );
}

/// 按词、句型与知识点生成讲解内容（答错讲解只需知识点，其余可为空）。
LearnContent learnContentFromData({
  List<Word> words = const [],
  List<String> sentences = const [],
  required List<KnowledgePoint> knowledgePoints,
}) {
  final sentenceCards = <SentenceCard>[];
  final seen = <String>{};
  for (final k in knowledgePoints) {
    if (k.pattern.trim().isEmpty || !seen.add(k.pattern)) continue;
    sentenceCards.add(
      SentenceCard(
        pattern: k.pattern,
        usage: '本单元知识点：${k.name}。',
        examples: [k.pattern.replaceAll('___', '...')],
      ),
    );
  }
  for (final s in sentences) {
    if (s.trim().isEmpty || !seen.add(s)) continue;
    final owner = knowledgePoints
        .where((k) => k.pattern.contains(s) || s.contains(k.pattern))
        .firstOrNull;
    sentenceCards.add(
      SentenceCard(
        pattern: s,
        usage: owner == null ? '本单元目标句型。' : '本单元知识点：${owner.name}。',
        examples: [s],
      ),
    );
  }
  return LearnContent(
    vocab: [for (final w in words) _vocabCard(w, sentences)],
    sentences: sentenceCards,
    grammar: [
      for (final k in knowledgePoints)
        GrammarNote(
          id: 'g-${k.id}',
          point: k.name,
          explanation: '${k.name}：用 ${k.pattern} 来说。',
          patterns: [k.pattern],
        ),
    ],
    errorBank: _errorBank(knowledgePoints),
  );
}

VocabCard _vocabCard(Word w, List<String> sentences) {
  final slug = wordSlug(w.en);
  final lower = w.en.toLowerCase();
  final example = sentences
      .where((s) => s.toLowerCase().contains(lower))
      .firstOrNull;
  return VocabCard(
    en: w.en,
    zh: w.zh,
    example: example ?? w.en,
    imageAsset: 'assets/art/pep/words/$slug.svg',
    audioAsset: 'assets/audio/$slug.wav',
    slowAudioAsset: 'assets/audio/slow/$slug.wav',
  );
}

/// 错因库：按本单元知识点生成六种错误类型的预写讲解（决定 0017，不用 AI）。
ErrorExplanationBank _errorBank(List<KnowledgePoint> points) {
  final names = points.map((k) => k.name).join('、');
  final patterns = points.map((k) => k.pattern).join(' ');
  final topic = names.isEmpty ? '本单元内容' : names;
  final usage = patterns.isEmpty ? '回到本课的讲解卡，对照例句。' : patterns;
  ErrorExplanation e(ErrorKind kind, String rule, String why) =>
      ErrorExplanation(
        kind: kind,
        rule: rule,
        correctUsage: usage,
        whyWrong: why,
      );
  return ErrorExplanationBank({
    ErrorKind.spelling: e(
      ErrorKind.spelling,
      '单词的字母要一个一个对准：$topic。',
      '你拼的单词少了或错了字母，再对照一遍字母。',
    ),
    ErrorKind.wordChoice: e(
      ErrorKind.wordChoice,
      '选词要看题目的场合与意思：$topic。',
      '你选的词和题目的意思对不上，先看清题目再选。',
    ),
    ErrorKind.grammar: e(
      ErrorKind.grammar,
      '句子要按本单元的结构来说：$topic。',
      '句子里词的顺序或形式不对，对照句型重新排一遍。',
    ),
    ErrorKind.meaning: e(
      ErrorKind.meaning,
      '先弄清词和句子的意思，再选答案：$topic。',
      '你选的意思和这个词的作用不一致，再想一想它在什么时候说。',
    ),
    ErrorKind.listening: e(
      ErrorKind.listening,
      '听音时抓住关键词，必要时点重听：$topic。',
      '你听到的词和选的不是同一个，再听一遍，留意开头和结尾的音。',
    ),
    ErrorKind.other: e(
      ErrorKind.other,
      '先读题，再找题目里的关键词：$topic。',
      '这道题的答案和题目要求不一致，回到题目把关键词再找一遍。',
    ),
  });
}

/// 按关卡阶段选错误类型：认词关错在选词，句型与运用关错在句子结构。
ErrorKind errorKindForStage(Stage stage) {
  switch (stage) {
    case Stage.word:
      return ErrorKind.wordChoice;
    case Stage.sentence:
    case Stage.use:
      return ErrorKind.grammar;
    default:
      return ErrorKind.other;
  }
}
