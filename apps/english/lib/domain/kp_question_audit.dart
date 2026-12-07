import 'dart:convert';

/// 每知识点练习题量审计（WBS 3.3，EN-T-017）：
/// 题库（assets/data/question_bank/unitN_*.json）中，每个知识点关联的题目不少于 [minPerKnowledgePoint] 题。
const int minPerKnowledgePoint = 20;

class KpQuestionReport {
  const KpQuestionReport({required this.counts, required this.shortfalls});

  /// 知识点编码 -> 题量（含 0 题的知识点）。
  final Map<String, int> counts;

  /// 题量不足的知识点 -> 还差几题。
  final Map<String, int> shortfalls;

  bool get isComplete => shortfalls.isEmpty;

  @override
  String toString() => isComplete
      ? '全部知识点题量达标'
      : '题量不足：${shortfalls.entries.map((e) => '${e.key} 差 ${e.value} 题').join('；')}';
}

class KpQuestionAudit {
  const KpQuestionAudit({this.minimum = minPerKnowledgePoint});

  final int minimum;

  /// [bankSources] 为若干题库文件内容；[knowledgePointIds] 为应审计的知识点。
  /// 同一题 id 重复出现只计一次；不属于 [knowledgePointIds] 的编码忽略。
  KpQuestionReport run(
    Iterable<String> bankSources,
    Iterable<String> knowledgePointIds,
  ) {
    final seen = <String, Set<String>>{
      for (final k in knowledgePointIds) k: <String>{},
    };
    for (final source in bankSources) {
      final root = jsonDecode(source) as Map<String, dynamic>;
      for (final raw in (root['questions'] as List? ?? const [])) {
        if (raw is! Map<String, dynamic>) continue;
        final id = raw['id'];
        final kps = raw['knowledgePoints'];
        if (id is! String || kps is! List) continue;
        for (final k in kps) {
          seen[k]?.add(id);
        }
      }
    }
    final counts = {for (final e in seen.entries) e.key: e.value.length};
    final shortfalls = {
      for (final e in counts.entries)
        if (e.value < minimum) e.key: minimum - e.value,
    };
    return KpQuestionReport(counts: counts, shortfalls: shortfalls);
  }
}
