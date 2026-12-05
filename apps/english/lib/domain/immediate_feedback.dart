/// 即时反馈（WBS 15.1，英语-64）。
///
/// 依据 docs/product/english-game-design.md §9.1：
/// 答错时反馈直接指向知识点，不说「再想想」；答对时给出语境解释。
/// 本类只组织文字，不产生分数，不改动判分。
library;

import 'error_explanation.dart';
import 'knowledge_points.dart';

/// 一次作答后的即时反馈。
class ImmediateFeedback {
  const ImmediateFeedback({
    required this.correct,
    required this.headline,
    this.detail,
    this.errorExplanation,
  });

  final bool correct;

  /// 第一句：答错指向知识点；答对给语境解释。
  final String headline;

  /// 补充说明（答错时为题目自带讲解，可能为空）。
  final String? detail;

  /// 答错时的预写错因卡，取不到时为 null。
  final ErrorExplanation? errorExplanation;
}

/// 生成即时反馈。
/// [explanation] 为题目自带的语境解释；[knowledgePoint] 为本题所属知识点；
/// [bank] 与 [errorKind] 用于答错时附带预写错因卡。
ImmediateFeedback buildImmediateFeedback({
  required bool correct,
  required String explanation,
  KnowledgePoint? knowledgePoint,
  ErrorExplanationBank? bank,
  ErrorKind errorKind = ErrorKind.other,
}) {
  final text = explanation.trim();
  if (correct) {
    return ImmediateFeedback(
      correct: true,
      headline: text.isEmpty ? '答对了！' : '答对了！$text',
    );
  }
  final head = knowledgePoint == null
      ? '这道题考的知识点需要再看一下。'
      : '这里考的是「${knowledgePoint.name}」：${knowledgePoint.pattern}';
  return ImmediateFeedback(
    correct: false,
    headline: head,
    detail: text.isEmpty ? null : text,
    errorExplanation: bank?.lookup(errorKind),
  );
}
