/// 讲解卡内容按单元取用（WBS 25.1，EN-T-208）。
///
/// 目前只有 Unit 1 写好了词汇卡、句型卡、语法小讲解与错因库；其他单元返回 null，界面不显示入口。
library;

import 'error_explanation.dart';
import 'error_explanation_content.dart';
import 'grammar_note.dart';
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

/// 取单元的讲解内容；没有时返回 null。
LearnContent? learnContentForUnit(String unitCode) {
  if (unitCode.replaceAll(' ', '').toLowerCase() != 'unit1') return null;
  return LearnContent(
    vocab: unit1VocabCards,
    sentences: unit1SentenceCards,
    grammar: unit1GrammarNotes,
    errorBank: unit1ErrorExplanationBank,
  );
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
