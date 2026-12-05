/// 错题回做补测（WBS 11.3，英语-54）：从错题本里挑一批题做补测。
///
/// 依据 docs/product/english-features.md §4：错题本题目回做正确后自动移出（见 [WrongBook]）；
/// 进入强化队列的知识点每天优先出现。纯逻辑，不读写存储。
library;

import 'spaced_review.dart';

/// 一次补测默认最多题数。
const int wrongRetestDefaultLimit = 5;

/// 挑选补测题。
///
/// - [questionKnowledgePoints]：题目编号 → 知识点编号；缺失的题排在同组末尾。
/// - [strengthenIds]：处于强化队列的知识点，其错题优先。
/// - 同优先级保持错题本加入顺序；返回不超过 [limit] 题。
List<String> pickWrongRetest({
  required WrongBook book,
  Map<String, String> questionKnowledgePoints = const {},
  Set<String> strengthenIds = const {},
  int limit = wrongRetestDefaultLimit,
}) {
  if (limit <= 0) return const [];
  final strong = <String>[];
  final rest = <String>[];
  for (final id in book.questionIds) {
    final kp = questionKnowledgePoints[id];
    (kp != null && strengthenIds.contains(kp) ? strong : rest).add(id);
  }
  return [...strong, ...rest].take(limit).toList();
}
