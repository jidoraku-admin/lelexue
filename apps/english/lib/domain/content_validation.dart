/// 内容整体校验（WBS 1.4，英语-04）：结构完整、编号唯一、知识点映射。
///
/// 对一整批 [ContentEntry] 做跨条目校验，逐条字段校验复用 1.2 的 [validateEntry]。
/// 覆盖率报告与未达标不发布属 1.8，不在此处。
library;

import 'content_entry.dart';

class ContentIssue {
  const ContentIssue(this.kind, this.id, this.field, this.message);
  final EntryKind kind;

  /// 条目编号；无 id 的类型（词汇、句型、例句）为空串。
  final String id;
  final String field;
  final String message;
  @override
  String toString() =>
      '${kind.name}${id.isEmpty ? '' : ' $id'} $field: $message';
}

/// 引用关系：类型 -> (字段 -> 被引用的类型)。
const Map<EntryKind, Map<String, EntryKind>> kReferences = {
  EntryKind.book: {'stageId': EntryKind.stage},
  EntryKind.unit: {'bookId': EntryKind.book},
  EntryKind.knowledgePoint: {'unitId': EntryKind.unit},
  EntryKind.word: {'unitId': EntryKind.unit},
  EntryKind.sentence: {
    'unitId': EntryKind.unit,
    'knowledgePointId': EntryKind.knowledgePoint,
  },
  EntryKind.template: {'knowledgePointId': EntryKind.knowledgePoint},
};

/// 整批校验；空列表表示通过。
List<ContentIssue> validateContent(List<ContentEntry> entries) {
  final issues = <ContentIssue>[];

  // 1. 结构完整：逐条字段。
  for (final e in entries) {
    for (final err in validateEntry(e)) {
      issues.add(
        ContentIssue(e.kind, e.fields['id'] ?? '', err.field, err.message),
      );
    }
  }

  // 2. 编号唯一。
  for (final id in duplicateIds(entries)) {
    final kinds = entries
        .where((e) => e.fields['id'] == id)
        .map((e) => e.kind)
        .toSet();
    for (final k in kinds) {
      issues.add(ContentIssue(k, id, 'id', '编号重复'));
    }
  }

  // 3. 引用映射：被引用的条目必须存在于本批。
  final ids = <EntryKind, Set<String>>{};
  for (final e in entries) {
    final id = e.fields['id'];
    if (id != null && id.isNotEmpty) {
      ids.putIfAbsent(e.kind, () => <String>{}).add(id);
    }
  }
  for (final e in entries) {
    final refs = kReferences[e.kind];
    if (refs == null) continue;
    refs.forEach((field, target) {
      final v = (e.fields[field] ?? '').trim();
      if (v.isEmpty) return; // 缺失已在第 1 步报告
      if (!(ids[target]?.contains(v) ?? false)) {
        issues.add(
          ContentIssue(
            e.kind,
            e.fields['id'] ?? '',
            field,
            '引用的${target.name} $v 不存在',
          ),
        );
      }
    });
  }

  // 4. 知识点覆盖：每个知识点至少被一条句型或题型模板映射。
  final mapped = <String>{
    for (final e in entries)
      if (e.kind == EntryKind.sentence || e.kind == EntryKind.template)
        if ((e.fields['knowledgePointId'] ?? '').isNotEmpty)
          e.fields['knowledgePointId']!,
  };
  for (final id in ids[EntryKind.knowledgePoint] ?? const <String>{}) {
    if (!mapped.contains(id)) {
      issues.add(
        ContentIssue(EntryKind.knowledgePoint, id, 'id', '未被任何句型或题型模板映射'),
      );
    }
  }
  return issues;
}
