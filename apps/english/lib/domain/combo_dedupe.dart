/// 组合去重（WBS 10.3，英语-50）。
///
/// 依据 docs/product/english-features.md：同一学生连续两次练习不出现完全相同的
/// 题目组合。组合以题目 id 的集合表示（与顺序无关）。
library;

/// 把题目 id 列表规整为与顺序、重复无关的组合键。
String comboKey(Iterable<String> questionIds) {
  final ids = questionIds.toSet().toList()..sort();
  return ids.join('|');
}

/// 候选组合是否与上一次练习的组合完全相同。
bool isSameCombo(Iterable<String> candidate, Iterable<String>? previous) {
  if (previous == null) return false;
  return comboKey(candidate) == comboKey(previous);
}

/// 从候选组合中选出第一个与上一次不同的；全部相同时返回 null，由调用方换题再试。
List<String>? pickNonRepeating(
  Iterable<List<String>> candidates,
  Iterable<String>? previous,
) {
  for (final c in candidates) {
    if (!isSameCombo(c, previous)) return c;
  }
  return null;
}

/// 记录每个学生上一次的练习组合。
class ComboHistory {
  final Map<String, String> _last = {};

  /// 该组合是否可用于 [studentId] 的下一次练习。
  bool allowed(String studentId, Iterable<String> candidate) =>
      _last[studentId] != comboKey(candidate);

  /// 练习开始后记录。
  void record(String studentId, Iterable<String> combo) {
    _last[studentId] = comboKey(combo);
  }
}
