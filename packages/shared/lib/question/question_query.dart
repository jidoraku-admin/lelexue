/// 题库查询（S-34，question-bank.md 第 4 节）：QB.search、QB.pickForSession。
/// 对已载入的某学科题目（契约 v1 JSON）做过滤与规则出题；不读取学习记录，不接收 userId。
/// 学生端只可见 published 题目；pickForSession 只返回候选引用 (subject, id, version)。
library question_query;

/// search 的过滤条件。字段为 null 表示不限。
class QuestionFilter {
  const QuestionFilter({
    this.stage,
    this.grade,
    this.volume,
    this.unit,
    this.knowledgePoint,
    this.itemType,
    this.level,
    this.status = 'published',
  });

  final String? stage;
  final int? grade;
  final int? volume;
  final String? unit;
  final String? knowledgePoint;
  final String? itemType;
  final int? level;

  /// 默认只查 published；审核端可显式传其他状态，或传 null 不限状态。
  final String? status;

  bool matches(Map<String, dynamic> q) {
    if (status != null && q['status'] != status) return false;
    if (stage != null && q['stage'] != stage) return false;
    if (grade != null && q['grade'] != grade) return false;
    if (volume != null && q['volume'] != volume) return false;
    if (unit != null && q['unit'] != unit) return false;
    if (itemType != null && q['itemType'] != itemType) return false;
    if (level != null && q['level'] != level) return false;
    if (knowledgePoint != null) {
      final kps = q['knowledgePoints'];
      if (kps is! List || !kps.contains(knowledgePoint)) return false;
    }
    return true;
  }
}

/// 一页结果。
class QuestionPage {
  const QuestionPage(this.items, this.total, this.page, this.pageSize);
  final List<Map<String, dynamic>> items;
  final int total;
  final int page;
  final int pageSize;
  bool get hasMore => (page + 1) * pageSize < total;
}

/// 候选引用。学习记录引用 (subject, id, version)。
class ItemRef {
  const ItemRef(this.subject, this.id, this.version);
  final String subject;
  final String id;
  final int version;

  @override
  bool operator ==(Object other) =>
      other is ItemRef &&
      other.subject == subject &&
      other.id == id &&
      other.version == version;

  @override
  int get hashCode => Object.hash(subject, id, version);

  @override
  String toString() => '$subject/$id@v$version';
}

/// 出题规则：学段、单元、知识点、难度区间、层级、题型、数量。
class PickRule {
  const PickRule({
    this.stage,
    this.grade,
    this.unit,
    this.knowledgePoints,
    this.minDifficulty = 1,
    this.maxDifficulty = 5,
    this.level,
    this.itemType,
    this.count = 10,
    this.seed = 0,
  });

  final String? stage;
  final int? grade;
  final String? unit;

  /// 命中其中任一知识点即可；null 表示不限。
  final List<String>? knowledgePoints;
  final int minDifficulty;
  final int maxDifficulty;
  final int? level;
  final String? itemType;
  final int count;

  /// 固定种子，保证同一规则结果可复现（便于测试与回放）。
  final int seed;
}

/// 在 [items]（同一学科）中按 [filter] 查询，按 id 稳定排序后分页。page 从 0 起。
QuestionPage searchQuestions(
  List<Map<String, dynamic>> items,
  QuestionFilter filter, {
  int page = 0,
  int pageSize = 20,
}) {
  if (page < 0) throw ArgumentError.value(page, 'page', '须 >= 0');
  if (pageSize < 1) throw ArgumentError.value(pageSize, 'pageSize', '须 >= 1');
  final hit = items.where(filter.matches).toList()
    ..sort((a, b) => '${a['id']}'.compareTo('${b['id']}'));
  final start = page * pageSize;
  final slice = start >= hit.length
      ? <Map<String, dynamic>>[]
      : hit.sublist(
          start, start + pageSize > hit.length ? hit.length : start + pageSize);
  return QuestionPage(slice, hit.length, page, pageSize);
}

/// 按规则出题：只取 published，过滤后用固定种子的确定性洗牌，取前 count 个。
/// 不足 count 时返回全部命中项（由学科服务决定如何补足）。
List<ItemRef> pickForSession(
    List<Map<String, dynamic>> items, PickRule rule) {
  if (rule.count < 0) throw ArgumentError.value(rule.count, 'count');
  final kps = rule.knowledgePoints;
  final hit = items.where((q) {
    if (q['status'] != 'published') return false;
    if (rule.stage != null && q['stage'] != rule.stage) return false;
    if (rule.grade != null && q['grade'] != rule.grade) return false;
    if (rule.unit != null && q['unit'] != rule.unit) return false;
    if (rule.itemType != null && q['itemType'] != rule.itemType) return false;
    if (rule.level != null && q['level'] != rule.level) return false;
    final d = q['difficulty'];
    if (d is! int || d < rule.minDifficulty || d > rule.maxDifficulty) {
      return false;
    }
    if (kps != null) {
      final own = q['knowledgePoints'];
      if (own is! List || !own.any(kps.contains)) return false;
    }
    return true;
  }).toList()
    ..sort((a, b) => '${a['id']}'.compareTo('${b['id']}'));

  // 线性同余洗牌，不依赖 dart:math 的实现差异。
  var s = rule.seed & 0x7fffffff;
  int next(int n) {
    s = (s * 1103515245 + 12345) & 0x7fffffff;
    return s % n;
  }

  for (var i = hit.length - 1; i > 0; i--) {
    final j = next(i + 1);
    final t = hit[i];
    hit[i] = hit[j];
    hit[j] = t;
  }
  return hit
      .take(rule.count)
      .map((q) => ItemRef(
          '${q['subject']}', '${q['id']}', (q['version'] as int?) ?? 1))
      .toList();
}
