import 'knowledge_points.dart';

/// 单元验收解锁门槛（features §3「解锁条件」）：单元内所有知识点达到 2★，才能挑战单元验收。
///
/// [mastered] 与 knowledge_status.dart 的口径一致，形如 `<知识点id>#2`。
/// 单元没有知识点时视为未解锁，避免空单元直接放行。
bool acceptanceUnlocked({
  required List<KnowledgePoint> unitPoints,
  required Set<String> mastered,
}) {
  if (unitPoints.isEmpty) return false;
  return unitPoints.every((p) => mastered.contains('${p.id}#2'));
}

/// 尚未达到 2★ 的知识点，按单元内顺序返回，供界面提示学生还差哪些知识点。
List<KnowledgePoint> pointsBelowTwoStars({
  required List<KnowledgePoint> unitPoints,
  required Set<String> mastered,
}) {
  return [
    for (final p in unitPoints)
      if (!mastered.contains('${p.id}#2')) p,
  ];
}
